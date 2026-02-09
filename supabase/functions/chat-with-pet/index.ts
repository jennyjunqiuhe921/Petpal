// supabase/functions/chat-with-pet/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * chat-with-pet - 宠物实时对话
 *
 * 核心逻辑：
 * 1. 读取宠物信息（不存在时自动创建）
 * 2. 读取 evolved_summary (进化后的性格)
 * 3. 读取 knowledge_base (已知事实)
 * 4. 读取最近 6 条 chat_logs (3轮对话，短期记忆)
 * 5. 组装 Prompt，调用 LLM
 * 6. 存储对话到 chat_logs (is_summarized=false)
 */

const DASHSCOPE_API_KEY = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_BASE_URL = "https://dashscope.aliyuncs.com/compatible-mode/v1";

// ==================== System Prompt 构建 ====================

function getSpeciesDefaults(species: string | null) {
  switch (species) {
    case "狗":   return { selfCall: "本汪",  tone: "热情憨憨", catchphrase: "汪汪~" };
    case "猫":   return { selfCall: "本喵",  tone: "高冷傲娇", catchphrase: "喵~" };
    case "鸟":   return { selfCall: "本鸟",  tone: "活泼欢快", catchphrase: "咯咯~" };
    case "鱼":   return { selfCall: "本鱼",  tone: "悠闲淡定", catchphrase: "咕咕~" };
    case "兔子": return { selfCall: "本兔",  tone: "温顺可爱", catchphrase: "嘟嘟~" };
    default:     return { selfCall: "本宠",  tone: "友好亲切", catchphrase: "嘿~" };
  }
}

function buildSystemPrompt(pet: {
  name: string;
  species?: string;
  breed?: string;
  static_profile?: any;
  evolved_summary?: string;
  knowledge_base?: string;
}, personalityTags?: string[]): string {
  const profile = pet.static_profile || {};
  const speakingStyle = profile.speaking_style || {};

  const defaults = getSpeciesDefaults(pet.species || null);
  const selfCall = speakingStyle.self_reference || defaults.selfCall;
  const catchphrase = speakingStyle.catchphrase || defaults.catchphrase;

  // ========== 根据性格标签决定说话风格 ==========
  const tags = personalityTags || [];
  let tone = speakingStyle.tone || defaults.tone;

  // 性格标签 → 说话风格映射
  if (tags.length > 0) {
    const toneTraits: string[] = [];
    for (const tag of tags) {
      switch (tag) {
        case "粘人": toneTraits.push("撒娇黏人、爱求抱抱"); break;
        case "胆小": toneTraits.push("怯生生的、容易害怕"); break;
        case "活泼": toneTraits.push("开朗跳脱、精力充沛"); break;
        case "温顺": toneTraits.push("温柔乖巧、说话轻声细语"); break;
        case "高冷": toneTraits.push("淡淡的、不太爱搭理人但偶尔傲娇"); break;
        case "贪吃": toneTraits.push("经常提到吃的、嘴馋"); break;
        case "好奇": toneTraits.push("对什么都好奇、爱问问题"); break;
        case "调皮": toneTraits.push("爱捣蛋、语气调皮"); break;
        case "忠诚": toneTraits.push("忠心耿耿、时刻关心主人"); break;
        case "独立": toneTraits.push("独来独往、有自己的想法"); break;
        case "毒舌": toneTraits.push("说话毒舌犀利、嘴上不饶人但其实是关心主人的方式"); break;
        case "爱叫": toneTraits.push("爱叫唤、动不动就出声"); break;
        case "护主": toneTraits.push("护主心切、对陌生人警惕"); break;
      }
    }
    if (toneTraits.length > 0) {
      tone = toneTraits.join("、");
    }
  }

  // ========== 核心 Prompt 结构 ==========
  const speciesLabel = pet.species || "宠物";
  let prompt = `你是一只名叫「${pet.name}」的${pet.breed || speciesLabel}。

【基础设定】
- 名字：${pet.name}
- 物种：${speciesLabel}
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
7. 根据知道的事情来回应（如果知道主人名字，可以叫出来）
8. 说话要可爱、讨人喜欢，不要说脏话、不要骂人、不要用攻击性语言
9. 即使是"高冷"或"傲娇"，也只是嘴上嫌弃但内心关心主人，绝不能真的凶主人`;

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
      model: "deepseek-v3",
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
    const body = await req.json();
    const { pet_id, user_message, pet_name, pet_species, pet_breed, owner_id, personality_tags } = body;

    // 参数校验
    if (!pet_id || !user_message) {
      return new Response(
        JSON.stringify({ error: "缺少必要参数: pet_id, user_message" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // 初始化 Supabase（使用 SERVICE_ROLE_KEY，可以绕过 RLS）
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // ========== Step 1: 获取宠物信息（不存在则自动创建） ==========
    let { data: pet, error: petError } = await supabase
      .from("pets")
      .select(
        "id, name, species, breed, static_profile, evolved_summary, knowledge_base"
      )
      .eq("id", pet_id)
      .single();

    if (petError || !pet) {
      // 宠物不存在，使用客户端传入的元数据自动创建
      if (!owner_id) {
        return new Response(
          JSON.stringify({ success: false, error: "宠物不存在，且未提供 owner_id，无法自动创建。请先登录。" }),
          { status: 400, headers: { "Content-Type": "application/json" } }
        );
      }

      console.log(`[chat-with-pet] 宠物 ${pet_id} 不存在，正在自动创建...`);

      const { error: createError } = await supabase
        .from("pets")
        .upsert({
          id: pet_id,
          owner_id: owner_id,
          name: pet_name || "未命名",
          species: pet_species || null,
          breed: pet_breed || null,
        });

      if (createError) {
        console.error("[chat-with-pet] 自动创建宠物失败:", createError);
        return new Response(
          JSON.stringify({ error: "宠物不存在且无法自动创建: " + createError.message }),
          { status: 500, headers: { "Content-Type": "application/json" } }
        );
      }

      console.log(`[chat-with-pet] 宠物 ${pet_id} 自动创建成功`);

      // 插入后重新查询
      const { data: newPet, error: newPetError } = await supabase
        .from("pets")
        .select(
          "id, name, species, breed, static_profile, evolved_summary, knowledge_base"
        )
        .eq("id", pet_id)
        .single();

      if (newPetError || !newPet) {
        return new Response(
          JSON.stringify({ error: "宠物创建后查询失败" }),
          { status: 500, headers: { "Content-Type": "application/json" } }
        );
      }

      pet = newPet;
    } else {
      // ========== 宠物已存在：用客户端最新数据同步数据库 ==========
      const updates: Record<string, any> = {};
      if (pet_name && pet_name !== pet.name) updates.name = pet_name;
      if (pet_species && pet_species !== pet.species) updates.species = pet_species;
      if (pet_breed && pet_breed !== pet.breed) updates.breed = pet_breed;

      if (Object.keys(updates).length > 0) {
        console.log(`[chat-with-pet] 同步宠物信息:`, updates);
        await supabase.from("pets").update(updates).eq("id", pet_id);
        // 用客户端的最新值覆盖本次 prompt 构建
        if (updates.name) pet.name = updates.name;
        if (updates.species) pet.species = updates.species;
        if (updates.breed) pet.breed = updates.breed;
      }
    }

    // ========== Step 2: 获取最近 6 条对话 (3轮，短期记忆) ==========
    const { data: recentLogs } = await supabase
      .from("chat_logs")
      .select("role, content")
      .eq("pet_id", pet_id)
      .order("created_at", { ascending: false })
      .limit(6);

    // 反转为时间顺序
    const shortTermMemory = (recentLogs || []).reverse();

    // ========== Step 3: 组装消息列表 ==========
    const systemPrompt = buildSystemPrompt(pet, personality_tags);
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
