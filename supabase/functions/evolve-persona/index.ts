// supabase/functions/evolve-persona/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * evolve-persona - 宠物记忆进化（定时批量任务）
 *
 * 触发方式:
 *   - pg_cron 每天 04:00 UTC 自动执行（POST，空 body）
 *   - 手动调试：GET /evolve-persona          → 执行批量进化
 *               POST /evolve-persona {"pet_id":"..."} → 指定单个宠物进化
 *
 * 批量逻辑:
 *   1. 查找过去 24h 内有未总结 chat_logs 且条数 >= MIN_MESSAGES 的宠物
 *   2. 最多处理 BATCH_LIMIT 只宠物（防止超时）
 *   3. 对每只宠物：调用 LLM 分析记忆 → 更新 evolved_summary / knowledge_base → 标记已总结
 */

const DASHSCOPE_API_KEY = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_BASE_URL = "https://dashscope.aliyuncs.com/compatible-mode/v1";

const MIN_MESSAGES = 10;   // 未总结消息满 10 句才触发
const BATCH_LIMIT  = 20;   // 单次最多处理 20 只宠物

// ==================== LLM 调用 ====================

async function callLLM(
  messages: Array<{ role: string; content: string }>
): Promise<string> {
  const response = await fetch(`${DASHSCOPE_BASE_URL}/chat/completions`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${DASHSCOPE_API_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: "qwen-turbo",
      messages,
      max_tokens: 2000,
      temperature: 0.3,
    }),
  });

  if (!response.ok) {
    throw new Error(`LLM API failed: ${await response.text()}`);
  }

  const data = await response.json();
  return data.choices[0].message.content;
}

// ==================== Prompt ====================

const EVOLVE_SYSTEM_PROMPT = `你是一个宠物记忆管理专家。你的任务是分析宠物与主人的聊天记录，完成两项工作：

## 工作一：提取事实 → 更新「知识库」

从对话中提取关于**主人**和**环境**的客观事实，例如：
- 主人的基本信息（名字、性别、职业、年龄等）
- 主人的喜好（喜欢吃什么、喜欢做什么）
- 家庭成员（有没有其他宠物、家人情况）
- 生活习惯（作息时间、常去的地方）
- 重要事件（生日、纪念日、特殊经历）

规则：
- 只提取**确定的事实**，不要猜测
- 用简洁的条目格式
- 新事实要与旧知识库合并，去重
- 如果新旧信息矛盾，保留新的

## 工作二：分析性格变化 → 更新「性格总结」

根据互动方式分析宠物性格应该如何"进化"：

| 互动模式 | 性格变化 |
|---------|---------|
| 主人经常夸奖 | 变得更自信、更爱撒娇 |
| 主人经常批评 | 变得胆小、委屈 |
| 主人很忙碌 | 变得更独立、偶尔抱怨 |
| 主人很黏宠物 | 变得黏人、依赖 |
| 主人带出去玩 | 变得更活泼、爱冒险 |
| 主人分享心事 | 变得更体贴、会安慰人 |

规则：
- 性格变化要**渐进**，不要剧烈改变
- 保留原有的基础性格特点
- 添加新的性格倾向
- 如果没有明显变化，保持原样

## 输出格式

必须输出以下 JSON 格式：
\`\`\`json
{
  "evolved_summary": "更新后的性格总结（保留原有特点+新增变化）",
  "knowledge_base": "更新后的知识库（条目格式，每行一条）",
  "changes_summary": "本次更新的内容摘要，如果没有变化则填'无明显变化'"
}
\`\`\``;

function buildEvolvePrompt(
  pet: { name: string; evolved_summary?: string; knowledge_base?: string },
  chatLogs: Array<{ role: string; content: string }>
): string {
  const conversationText = chatLogs
    .map((log) => `[${log.role === "user" ? "主人" : pet.name}]: ${log.content}`)
    .join("\n");

  return `## 宠物信息
- 名字：${pet.name}

## 当前的「性格总结」
${pet.evolved_summary || "（暂无，这是第一次分析）"}

## 当前的「知识库」
${pet.knowledge_base || "（暂无，这是第一次分析）"}

## 最新的聊天记录（${chatLogs.length} 条）
${conversationText}

---

请分析以上聊天记录，按照要求输出更新后的「性格总结」和「知识库」。`;
}

// ==================== 解析 AI 输出 ====================

interface EvolveResult {
  evolved_summary: string;
  knowledge_base: string;
  changes_summary: string;
}

function parseEvolveResult(response: string): EvolveResult | null {
  try {
    let jsonStr = response;
    if (response.includes("```")) {
      const match = response.match(/```(?:json)?\s*([\s\S]*?)```/);
      if (match) jsonStr = match[1].trim();
    }

    const result = JSON.parse(jsonStr);
    if (!result.evolved_summary || !result.knowledge_base) {
      console.error("[evolve-persona] Missing required fields in LLM output");
      return null;
    }

    return {
      evolved_summary: result.evolved_summary,
      knowledge_base: result.knowledge_base,
      changes_summary: result.changes_summary || "已更新",
    };
  } catch (error) {
    console.error("[evolve-persona] Failed to parse LLM output:", error);
    return null;
  }
}

// ==================== 单个宠物进化 ====================

async function evolveSinglePet(
  supabase: any,
  pet: any
): Promise<{ status: "success" | "skipped" | "failed"; changes?: string; error?: string }> {
  // 获取该宠物所有未总结的记录（不限时间，全部消化）
  const { data: unsummarizedLogs, error: logsError } = await supabase
    .from("chat_logs")
    .select("id, role, content, created_at")
    .eq("pet_id", pet.id)
    .eq("is_summarized", false)
    .order("created_at", { ascending: true });

  if (logsError) {
    return { status: "failed", error: logsError.message };
  }

  if (!unsummarizedLogs || unsummarizedLogs.length < MIN_MESSAGES) {
    return { status: "skipped", changes: `未总结消息 ${unsummarizedLogs?.length || 0} 条，不足 ${MIN_MESSAGES} 条` };
  }

  console.log(`[evolve-persona] Processing ${pet.name}: ${unsummarizedLogs.length} unsummarized messages`);

  // 调用 LLM
  const userPrompt = buildEvolvePrompt(pet, unsummarizedLogs);
  const response = await callLLM([
    { role: "system", content: EVOLVE_SYSTEM_PROMPT },
    { role: "user", content: userPrompt },
  ]);

  const evolveResult = parseEvolveResult(response);
  if (!evolveResult) {
    return { status: "failed", error: "LLM 输出格式解析失败" };
  }

  // 更新 pets 表
  const { error: updateError } = await supabase
    .from("pets")
    .update({
      evolved_summary: evolveResult.evolved_summary,
      knowledge_base: evolveResult.knowledge_base,
    })
    .eq("id", pet.id);

  if (updateError) {
    return { status: "failed", error: updateError.message };
  }

  // 标记已总结
  const logIds = unsummarizedLogs.map((log: any) => log.id);
  await supabase
    .from("chat_logs")
    .update({ is_summarized: true })
    .in("id", logIds);

  console.log(`[evolve-persona] ${pet.name} evolved: ${evolveResult.changes_summary}`);
  return { status: "success", changes: evolveResult.changes_summary };
}

// ==================== 批量查询：过去 24h 内未总结消息 >= MIN_MESSAGES 的宠物 ====================

async function findEligiblePets(supabase: any): Promise<any[]> {
  const since = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();

  // 查找过去 24h 内有未总结记录的所有 pet_id
  const { data: recentLogs } = await supabase
    .from("chat_logs")
    .select("pet_id")
    .eq("is_summarized", false)
    .gte("created_at", since);

  if (!recentLogs || recentLogs.length === 0) return [];

  // 按 pet_id 分组计数
  const petCounts: Record<string, number> = {};
  for (const log of recentLogs) {
    petCounts[log.pet_id] = (petCounts[log.pet_id] || 0) + 1;
  }

  // 筛选 >= MIN_MESSAGES，取前 BATCH_LIMIT 只
  const eligiblePetIds = Object.entries(petCounts)
    .filter(([_, count]) => count >= MIN_MESSAGES)
    .slice(0, BATCH_LIMIT)
    .map(([id]) => id);

  if (eligiblePetIds.length === 0) return [];

  // 拉取宠物记录
  const { data: pets } = await supabase
    .from("pets")
    .select("*")
    .in("id", eligiblePetIds);

  return pets || [];
}

// ==================== 主入口 ====================

Deno.serve(async (req: Request) => {
  // CORS
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // 解析 body（GET 无 body）
    let body: Record<string, any> = {};
    if (req.method === "POST") {
      body = await req.json().catch(() => ({}));
    }

    let petsToProcess: any[] = [];

    if (body.pet_id) {
      // ===== 手动调试模式：指定单个宠物 =====
      console.log(`[evolve-persona] Manual trigger for pet: ${body.pet_id}`);
      const { data: pet } = await supabase
        .from("pets")
        .select("*")
        .eq("id", body.pet_id)
        .single();
      if (pet) petsToProcess = [pet];
    } else {
      // ===== 批量模式（Cron / GET 手动触发） =====
      console.log("[evolve-persona] Batch mode: scanning last 24h...");
      petsToProcess = await findEligiblePets(supabase);
      console.log(`[evolve-persona] Found ${petsToProcess.length} eligible pets`);
    }

    // 逐只处理
    const results: Array<{
      pet_id: string;
      pet_name: string;
      status: string;
      changes?: string;
      error?: string;
    }> = [];

    for (const pet of petsToProcess) {
      const result = await evolveSinglePet(supabase, pet);
      results.push({ pet_id: pet.id, pet_name: pet.name, ...result });
    }

    // 汇总
    const successCount = results.filter((r) => r.status === "success").length;
    const skippedCount = results.filter((r) => r.status === "skipped").length;
    const failedCount  = results.filter((r) => r.status === "failed").length;

    return new Response(
      JSON.stringify({
        success: true,
        mode: body.pet_id ? "single" : "batch",
        summary: { total: results.length, success: successCount, skipped: skippedCount, failed: failedCount },
        results,
      }),
      { headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } }
    );
  } catch (error) {
    console.error("[evolve-persona] Error:", error);
    return new Response(
      JSON.stringify({ error: error instanceof Error ? error.message : "未知错误" }),
      { status: 500, headers: { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" } }
    );
  }
});
