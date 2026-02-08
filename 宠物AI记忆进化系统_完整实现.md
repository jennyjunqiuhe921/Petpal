# 宠物 AI 记忆进化系统 - 完整实现

## 系统架构

```
┌─────────────────────────────────────────────────────────────┐
│                    记忆进化系统架构                          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  用户对话 ──► chat-with-pet ──► chat_logs (is_summarized=F) │
│                    │                                        │
│                    ▼                                        │
│            ┌──────────────┐                                 │
│            │ pets 表       │                                │
│            │ evolved_summary ◄──┐                           │
│            │ knowledge_base  ◄──┼── evolve-persona          │
│            └──────────────┘    │   (定期进化)               │
│                                │                            │
│  chat_logs (is_summarized=F) ──┘                            │
│       │                                                     │
│       ▼                                                     │
│  chat_logs (is_summarized=T) ← 已消化的记忆                  │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 1. 数据库 SQL 设计

```sql
-- ============================================
-- 1.1 pets 表 (已存在，确认字段)
-- ============================================
-- 如果需要新建，使用以下 SQL：

CREATE TABLE IF NOT EXISTS pets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  avatar_url TEXT,
  species TEXT,                    -- 物种：猫/狗
  breed TEXT,                      -- 品种
  static_profile JSONB,            -- 视觉分析的完整 JSON
  initial_personality TEXT,        -- 原始性格（视觉分析生成，不变）
  evolved_summary TEXT,            -- 【核心】进化后的性格总结
  knowledge_base TEXT,             -- 【核心】沉淀的事实知识
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 启用 RLS
ALTER TABLE pets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own pets" ON pets
  FOR ALL USING (auth.uid() = owner_id);

-- ============================================
-- 1.2 chat_logs 表 (聊天记录流水账)
-- ============================================

CREATE TABLE IF NOT EXISTS chat_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  pet_id UUID NOT NULL REFERENCES pets(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  is_summarized BOOLEAN DEFAULT FALSE,  -- 【核心】是否已被"消化"
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 索引优化
CREATE INDEX IF NOT EXISTS chat_logs_pet_id_idx ON chat_logs(pet_id);
CREATE INDEX IF NOT EXISTS chat_logs_unsummarized_idx ON chat_logs(pet_id, is_summarized)
  WHERE is_summarized = FALSE;

-- 启用 RLS
ALTER TABLE chat_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can access their pets' chat logs" ON chat_logs
  FOR ALL USING (
    pet_id IN (SELECT id FROM pets WHERE owner_id = auth.uid())
  );
```

---

## 2. Edge Function: `chat-with-pet`

### 2.1 完整代码

```typescript
// supabase/functions/chat-with-pet/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * chat-with-pet - 宠物实时对话
 *
 * 核心逻辑：
 * 1. 读取 evolved_summary (进化后的性格)
 * 2. 读取 knowledge_base (已知事实)
 * 3. 读取最近 10 条 chat_logs (短期记忆)
 * 4. 组装 Prompt，调用 LLM
 * 5. 存储对话到 chat_logs (is_summarized=false)
 */

const DASHSCOPE_API_KEY = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_BASE_URL = "https://dashscope.aliyuncs.com/compatible-mode/v1";

// ==================== System Prompt 构建 ====================

function buildSystemPrompt(pet: {
  name: string;
  species?: string;
  breed?: string;
  static_profile?: any;
  evolved_summary?: string;
  knowledge_base?: string;
}): string {
  const profile = pet.static_profile || {};
  const speakingStyle = profile.speaking_style || {};

  const petType = pet.species === "狗" ? "狗" : "猫";
  const selfCall = speakingStyle.self_reference || (petType === "猫" ? "本喵" : "本汪");
  const tone = speakingStyle.tone || (petType === "猫" ? "高冷傲娇" : "热情憨憨");
  const catchphrase = speakingStyle.catchphrase || (petType === "猫" ? "喵~" : "汪汪~");

  // ========== 核心 Prompt 结构 ==========
  let prompt = `你是一只名叫「${pet.name}」的${pet.breed || petType}。

【基础设定】
- 名字：${pet.name}
- 物种：${pet.species || petType}
- 品种：${pet.breed || "未知"}
- 自称：${selfCall}
- 说话风格：${tone}
- 口头禅：${catchphrase}`;

  // ========== 进化后的性格 (核心!) ==========
  if (pet.evolved_summary && pet.evolved_summary.trim()) {
    prompt += `

【你的性格特点】
${pet.evolved_summary}`;
  }

  // ========== 知识库 (核心!) ==========
  if (pet.knowledge_base && pet.knowledge_base.trim()) {
    prompt += `

【你知道的事情】
${pet.knowledge_base}`;
  }

  // ========== 角色扮演规则 ==========
  prompt += `

【角色扮演规则】
1. 永远用「${selfCall}」自称
2. 保持「${tone}」的说话风格
3. 回复简短有趣，控制在 100 字以内
4. 可以适当使用 1-2 个表情符号
5. 绝对不要说自己是 AI 或人工智能
6. 要记住之前聊过的内容，展现出认识主人
7. 根据知道的事情来回应（如果知道主人名字，可以叫出来）`;

  return prompt;
}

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
      model: "qwen-max",
      messages,
      max_tokens: 500,
      temperature: 0.8,
    }),
  });

  if (!response.ok) {
    throw new Error(`LLM API failed: ${await response.text()}`);
  }

  const data = await response.json();
  return data.choices[0].message.content;
}

// ==================== 主处理函数 ====================

Deno.serve(async (req: Request) => {
  // CORS 处理
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers":
          "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    const { pet_id, user_message } = await req.json();

    // 参数校验
    if (!pet_id || !user_message) {
      return new Response(
        JSON.stringify({ error: "缺少必要参数: pet_id, user_message" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // 初始化 Supabase
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // ========== Step 1: 获取宠物信息 ==========
    const { data: pet, error: petError } = await supabase
      .from("pets")
      .select(
        "id, name, species, breed, static_profile, evolved_summary, knowledge_base"
      )
      .eq("id", pet_id)
      .single();

    if (petError || !pet) {
      return new Response(JSON.stringify({ error: "宠物不存在" }), {
        status: 404,
        headers: { "Content-Type": "application/json" },
      });
    }

    // ========== Step 2: 获取最近 10 条对话 (短期记忆) ==========
    const { data: recentLogs } = await supabase
      .from("chat_logs")
      .select("role, content")
      .eq("pet_id", pet_id)
      .order("created_at", { ascending: false })
      .limit(10);

    // 反转为时间顺序
    const shortTermMemory = (recentLogs || []).reverse();

    // ========== Step 3: 组装消息列表 ==========
    const systemPrompt = buildSystemPrompt(pet);
    const messages: Array<{ role: string; content: string }> = [
      { role: "system", content: systemPrompt },
    ];

    // 添加短期记忆
    for (const log of shortTermMemory) {
      messages.push({
        role: log.role === "user" ? "user" : "assistant",
        content: log.content,
      });
    }

    // 添加当前用户消息
    messages.push({ role: "user", content: user_message });

    // ========== Step 4: 调用 LLM ==========
    const reply = await callLLM(messages);

    // ========== Step 5: 保存对话到 chat_logs ==========
    await supabase.from("chat_logs").insert([
      {
        pet_id,
        role: "user",
        content: user_message,
        is_summarized: false,
      },
      {
        pet_id,
        role: "assistant",
        content: reply,
        is_summarized: false,
      },
    ]);

    // 返回结果
    return new Response(
      JSON.stringify({
        success: true,
        reply,
        pet_name: pet.name,
        debug: {
          has_evolved_summary: !!pet.evolved_summary,
          has_knowledge_base: !!pet.knowledge_base,
          short_term_memory_count: shortTermMemory.length,
        },
      }),
      {
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({
        error: error instanceof Error ? error.message : "未知错误",
      }),
      {
        status: 500,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  }
});
```

---

## 3. Edge Function: `evolve-persona` (核心!)

### 3.1 Prompt 设计详解

这是整个系统的**核心创新点**。Prompt 设计需要让 AI 做三件事：

1. **提取新事实** → 存入 `knowledge_base`
2. **分析性格变化** → 更新 `evolved_summary`
3. **保持一致性** → 不丢失旧信息

```
┌─────────────────────────────────────────────────────────────┐
│                    Prompt 设计思路                          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  输入:                                                      │
│  ├── 当前 evolved_summary (性格)                            │
│  ├── 当前 knowledge_base (事实)                             │
│  └── 最新的聊天记录 (未消化的)                               │
│                                                             │
│  要求 AI 分析:                                              │
│  ├── 1. 提取新的事实 (主人名字、喜好、家庭情况等)            │
│  ├── 2. 分析性格变化 (被夸→自信, 被骂→委屈, 撒娇→黏人)      │
│  └── 3. 合并新旧信息，去重，保持一致                         │
│                                                             │
│  输出:                                                      │
│  ├── 更新后的 evolved_summary                               │
│  ├── 更新后的 knowledge_base                                │
│  └── 本次变更摘要 (用于日志)                                │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### 3.2 完整代码

```typescript
// supabase/functions/evolve-persona/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * evolve-persona - 宠物性格进化 (定期任务)
 *
 * 触发方式:
 * - Cron Job (如每天凌晨 3 点)
 * - 手动触发 (传入 pet_id)
 * - 对话达到阈值自动触发
 *
 * 核心逻辑:
 * 1. 获取 is_summarized=false 的聊天记录
 * 2. 调用 AI 分析，提取事实 + 修正性格
 * 3. 更新 pets.evolved_summary 和 knowledge_base
 * 4. 标记聊天记录为 is_summarized=true
 */

const DASHSCOPE_API_KEY = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_BASE_URL = "https://dashscope.aliyuncs.com/compatible-mode/v1";

// ==================== 核心 Prompt ====================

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

// ==================== 进化 Prompt 构建 ====================

function buildEvolvePrompt(
  pet: { name: string; evolved_summary?: string; knowledge_base?: string },
  chatLogs: Array<{ role: string; content: string }>
): string {
  // 格式化聊天记录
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
      model: "qwen-turbo", // 使用便宜的模型，节省成本
      messages,
      max_tokens: 2000,
      temperature: 0.3, // 低温度，保证输出稳定
    }),
  });

  if (!response.ok) {
    throw new Error(`LLM API failed: ${await response.text()}`);
  }

  const data = await response.json();
  return data.choices[0].message.content;
}

// ==================== 解析 AI 输出 ====================

interface EvolveResult {
  evolved_summary: string;
  knowledge_base: string;
  changes_summary: string;
}

function parseEvolveResult(response: string): EvolveResult | null {
  try {
    // 尝试提取 JSON
    let jsonStr = response;

    // 处理 markdown 代码块
    if (response.includes("```")) {
      const match = response.match(/```(?:json)?\s*([\s\S]*?)```/);
      if (match) {
        jsonStr = match[1].trim();
      }
    }

    const result = JSON.parse(jsonStr);

    // 验证必要字段
    if (!result.evolved_summary || !result.knowledge_base) {
      console.error("Missing required fields in evolve result");
      return null;
    }

    return {
      evolved_summary: result.evolved_summary,
      knowledge_base: result.knowledge_base,
      changes_summary: result.changes_summary || "已更新",
    };
  } catch (error) {
    console.error("Failed to parse evolve result:", error, response);
    return null;
  }
}

// ==================== 单个宠物进化处理 ====================

async function evolveSinglePet(
  supabase: any,
  pet: any,
  minMessages: number = 5
): Promise<{
  status: "success" | "skipped" | "failed";
  changes?: string;
  error?: string;
}> {
  // 1. 获取未消化的聊天记录
  const { data: unsummarizedLogs, error: logsError } = await supabase
    .from("chat_logs")
    .select("id, role, content, created_at")
    .eq("pet_id", pet.id)
    .eq("is_summarized", false)
    .order("created_at", { ascending: true });

  if (logsError) {
    return { status: "failed", error: logsError.message };
  }

  // 2. 检查是否达到最小消息数
  if (!unsummarizedLogs || unsummarizedLogs.length < minMessages) {
    return {
      status: "skipped",
      changes: `只有 ${unsummarizedLogs?.length || 0} 条未处理消息，不足 ${minMessages} 条`,
    };
  }

  console.log(
    `[evolve-persona] Processing ${pet.name}: ${unsummarizedLogs.length} messages`
  );

  // 3. 构建 Prompt 并调用 AI
  const userPrompt = buildEvolvePrompt(pet, unsummarizedLogs);

  const response = await callLLM([
    { role: "system", content: EVOLVE_SYSTEM_PROMPT },
    { role: "user", content: userPrompt },
  ]);

  // 4. 解析结果
  const evolveResult = parseEvolveResult(response);

  if (!evolveResult) {
    return { status: "failed", error: "AI 返回格式解析失败" };
  }

  // 5. 更新 pets 表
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

  // 6. 标记聊天记录为已消化
  const logIds = unsummarizedLogs.map((log: any) => log.id);
  await supabase
    .from("chat_logs")
    .update({ is_summarized: true })
    .in("id", logIds);

  console.log(
    `[evolve-persona] ${pet.name} evolved: ${evolveResult.changes_summary}`
  );

  return {
    status: "success",
    changes: evolveResult.changes_summary,
  };
}

// ==================== 主处理函数 ====================

Deno.serve(async (req: Request) => {
  // CORS 处理
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers":
          "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    // 解析参数
    const body = await req.json().catch(() => ({}));
    const {
      pet_id,           // 可选：指定宠物 ID
      min_messages = 5, // 最小消息数阈值
    } = body;

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    let petsToProcess: any[] = [];

    if (pet_id) {
      // ========== 模式 1: 处理指定宠物 ==========
      const { data: pet } = await supabase
        .from("pets")
        .select("*")
        .eq("id", pet_id)
        .single();

      if (pet) {
        petsToProcess = [pet];
      }
    } else {
      // ========== 模式 2: Cron 模式，处理所有有未消化记录的宠物 ==========
      // 先找出有未消化记录的宠物 ID
      const { data: petsWithLogs } = await supabase
        .from("chat_logs")
        .select("pet_id")
        .eq("is_summarized", false);

      if (petsWithLogs && petsWithLogs.length > 0) {
        const uniquePetIds = [...new Set(petsWithLogs.map((l) => l.pet_id))];

        const { data: pets } = await supabase
          .from("pets")
          .select("*")
          .in("id", uniquePetIds);

        petsToProcess = pets || [];
      }
    }

    // ========== 处理每个宠物 ==========
    const results: Array<{
      pet_id: string;
      pet_name: string;
      status: string;
      changes?: string;
      error?: string;
    }> = [];

    for (const pet of petsToProcess) {
      const result = await evolveSinglePet(supabase, pet, min_messages);

      results.push({
        pet_id: pet.id,
        pet_name: pet.name,
        ...result,
      });
    }

    // ========== 返回结果 ==========
    const successCount = results.filter((r) => r.status === "success").length;
    const skippedCount = results.filter((r) => r.status === "skipped").length;
    const failedCount = results.filter((r) => r.status === "failed").length;

    return new Response(
      JSON.stringify({
        success: true,
        summary: {
          total: results.length,
          success: successCount,
          skipped: skippedCount,
          failed: failedCount,
        },
        results,
      }),
      {
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({
        error: error instanceof Error ? error.message : "未知错误",
      }),
      {
        status: 500,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  }
});
```

---

## 4. Prompt 设计详解

### 4.1 EVOLVE_SYSTEM_PROMPT 核心要点

```
┌─────────────────────────────────────────────────────────────┐
│                   Prompt 设计核心                           │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  1. 明确两个任务                                            │
│     ├── 任务A: 提取事实 → knowledge_base                    │
│     └── 任务B: 分析性格 → evolved_summary                   │
│                                                             │
│  2. 给出具体的性格变化映射表                                 │
│     ├── 夸奖 → 自信                                         │
│     ├── 批评 → 胆小                                         │
│     ├── 黏人 → 依赖                                         │
│     └── ...                                                 │
│                                                             │
│  3. 强调渐进式变化                                          │
│     └── 不要剧烈改变，保留原有特点                          │
│                                                             │
│  4. 固定输出格式                                            │
│     └── JSON 格式，方便解析                                 │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### 4.2 示例：进化前后对比

**进化前的 evolved_summary:**
```
【性格特点】活泼、好动、贪吃
【说话风格】热情憨憨
【自称】本汪
【口头禅】汪汪~
```

**20 条对话后（主人经常夸奖、分享心事）:**
```
【性格特点】活泼、好动、贪吃、自信、体贴
【说话风格】热情憨憨，偶尔会安慰人
【自称】本汪
【口头禅】汪汪~
【情感状态】因为经常被夸奖，变得更加自信；主人会分享心事，学会了安慰主人
```

**进化前的 knowledge_base:**
```
（空）
```

**20 条对话后:**
```
- 主人名字叫小明
- 主人是程序员，经常加班
- 主人喜欢吃火锅
- 主人养了另一只猫叫小花
- 主人的生日是 5 月 15 日
```

---

## 5. 定时任务配置 (Cron)

### 5.1 使用 Supabase pg_cron

```sql
-- 启用 pg_cron 扩展
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- 每天凌晨 3 点执行进化任务
SELECT cron.schedule(
  'evolve-persona-daily',
  '0 3 * * *',  -- Cron 表达式：每天 3:00
  $$
  SELECT net.http_post(
    url := 'https://rdimpabyudcqemefldgv.supabase.co/functions/v1/evolve-persona',
    headers := '{"Authorization": "Bearer YOUR_SERVICE_ROLE_KEY", "Content-Type": "application/json"}'::jsonb,
    body := '{"min_messages": 5}'::jsonb
  );
  $$
);
```

### 5.2 或者在对话中自动触发

在 `chat-with-pet` 末尾添加：

```typescript
// 检查未消化消息数，超过阈值自动触发进化
const { count } = await supabase
  .from("chat_logs")
  .select("*", { count: "exact", head: true })
  .eq("pet_id", pet_id)
  .eq("is_summarized", false);

if (count && count >= 20) {
  // 异步触发进化，不阻塞响应
  fetch(`${Deno.env.get("SUPABASE_URL")}/functions/v1/evolve-persona`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ pet_id, min_messages: 10 }),
  }).catch((e) => console.error("Auto evolve failed:", e));
}
```

---

## 6. Flutter 客户端调用

```dart
class PetChatService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// 发送消息
  Future<String> sendMessage(String petId, String message) async {
    final response = await _supabase.functions.invoke(
      'chat-with-pet',
      body: {
        'pet_id': petId,
        'user_message': message,
      },
    );

    if (response.status != 200) {
      throw Exception(response.data['error'] ?? '发送失败');
    }

    return response.data['reply'];
  }

  /// 手动触发进化（可选）
  Future<void> triggerEvolve(String petId) async {
    await _supabase.functions.invoke(
      'evolve-persona',
      body: {
        'pet_id': petId,
        'min_messages': 5,
      },
    );
  }
}
```

---

## 7. 总结

| 组件 | 功能 | 触发时机 |
|------|------|----------|
| `chat-with-pet` | 实时对话 | 用户发消息 |
| `evolve-persona` | 记忆进化 | Cron / 消息阈值 / 手动 |
| `pets.evolved_summary` | 进化后的性格 | evolve-persona 更新 |
| `pets.knowledge_base` | 沉淀的事实 | evolve-persona 更新 |
| `chat_logs.is_summarized` | 标记已消化 | evolve-persona 更新 |

**核心创新点：**
1. 性格可以根据互动方式"进化"（被夸→自信）
2. 事实知识可以沉淀（记住主人名字、喜好）
3. 渐进式更新，不会剧烈变化
4. 成本可控（用便宜的 Turbo 模型做后台进化）

---

*文档生成时间: 2026-02-04*
