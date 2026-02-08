// supabase/functions/analyze-pet-mind/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * analyze-pet-mind — 宠物读心术
 *
 * 功能：通过视觉分析生成宠物的"内心独白"
 *
 * 请求格式：
 * POST {
 *   pet_id: string,
 *   image_base64: string,  // data:image/jpeg;base64,/9j/4AAQ...
 *   pet_name: string,
 *   species: string        // "猫", "狗", "鸟" 等
 * }
 *
 * 响应格式：
 * {
 *   thought: string,       // 宠物的内心独白
 *   success: true
 * }
 *
 * ⚠️ 需要环境变量：DASHSCOPE_API_KEY
 */

const DASHSCOPE_API_KEY = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_VISION_URL = "https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation";

// ==================== System Prompt 构建 ====================

function buildPrompt(petName: string, species: string): string {
  const speciesDefaults: Record<string, { pronoun: string; vibe: string }> = {
    "猫": { pronoun: "本喵", vibe: "傲娇高冷，偶尔撒娇" },
    "狗": { pronoun: "本汪", vibe: "热情忠诚，活泼憨憨" },
    "鸟": { pronoun: "本鸟", vibe: "活泼欢快，叽叽喳喳" },
    "鱼": { pronoun: "本鱼", vibe: "悠闲淡定，若有所思" },
    "兔子": { pronoun: "本兔", vibe: "温顺可爱，有点胆小" },
  };

  const config = speciesDefaults[species] || { pronoun: "本宠", vibe: "友好亲切" };

  return `你现在是一只名叫 ${petName} 的${species}。

看着这张照片中的自己，请用第一人称说出你的内心想法。

要求：
1. 使用"${config.pronoun}"自称
2. 性格特点：${config.vibe}
3. 内容要幽默风趣、拟人化，充满宠物的小心思
4. 字数控制在 30-60 字
5. 可以包含对主人的小吐槽、对食物的渴望、或对周围环境的观察
6. 直接输出内心独白，不要有多余的解释

示例风格：
- "喵呜~这个角度拍得本喵像胖橘，铲屎官是不是偷偷给本喵加了滤镜？"
- "汪！本汪明明已经很乖了，为什么主人还不给零食？本汪的演技都快用完了！"

现在请说出你的内心想法：`;
}

// ==================== 调用 DashScope Vision API ====================

async function analyzeImage(
  imageBase64: string,
  petName: string,
  species: string
): Promise<string> {
  const prompt = buildPrompt(petName, species);

  const response = await fetch(DASHSCOPE_VISION_URL, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${DASHSCOPE_API_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: "qwen-vl-plus",
      input: {
        messages: [
          {
            role: "user",
            content: [
              { image: imageBase64 },
              { text: prompt },
            ],
          },
        ],
      },
      parameters: {
        max_tokens: 200,
        temperature: 0.8,
      },
    }),
  });

  if (!response.ok) {
    const errorText = await response.text();
    throw new Error(`DashScope API 调用失败: ${response.status} - ${errorText}`);
  }

  const data = await response.json();

  // DashScope 返回格式：{ output: { choices: [{ message: { content: "..." } }] } }
  let content = data.output?.choices?.[0]?.message?.content;

  if (!content) {
    throw new Error("AI 未返回有效内容");
  }

  // 处理可能的数组格式（DashScope 有时返回数组）
  if (Array.isArray(content)) {
    content = content.map((item: any) =>
      typeof item === "string" ? item : item.text || ""
    ).join("");
  }

  // 确保是字符串
  const thought = String(content).trim();

  if (!thought) {
    throw new Error("AI 返回内容为空");
  }

  return thought;
}

// ==================== SHA-256 Hash ====================

async function sha256(data: string): Promise<string> {
  const encoder = new TextEncoder();
  const hashBuffer = await crypto.subtle.digest("SHA-256", encoder.encode(data));
  const hashArray = Array.from(new Uint8Array(hashBuffer));
  return hashArray.map((b) => b.toString(16).padStart(2, "0")).join("");
}

// ==================== 主函数 ====================

Deno.serve(async (req) => {
  // CORS 处理
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    // 验证 API Key
    if (!DASHSCOPE_API_KEY) {
      return new Response(
        JSON.stringify({
          success: false,
          error: "服务器配置错误：DASHSCOPE_API_KEY 未设置",
        }),
        {
          status: 500,
          headers: { "Content-Type": "application/json" },
        }
      );
    }

    // 解析请求
    const { pet_id, image_base64, pet_name, species } = await req.json();

    // 参数验证
    if (!image_base64) {
      return new Response(
        JSON.stringify({ success: false, error: "缺少参数: image_base64" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    if (!pet_name) {
      return new Response(
        JSON.stringify({ success: false, error: "缺少参数: pet_name" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // ========== 缓存查询 ==========
    const imageHash = await sha256(image_base64);
    let cached = false;
    let thought = "";

    if (pet_id) {
      const supabase = createClient(
        Deno.env.get("SUPABASE_URL")!,
        Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
      );

      const { data: cacheHit } = await supabase
        .from("mind_reader_cache")
        .select("thought")
        .eq("pet_id", pet_id)
        .eq("image_hash", imageHash)
        .single();

      if (cacheHit) {
        thought = cacheHit.thought;
        cached = true;
        console.log(`[analyze-pet-mind] 缓存命中 pet=${pet_id}`);
      } else {
        // 未命中，调 AI
        thought = await analyzeImage(image_base64, pet_name, species || "宠物");

        // 写入缓存
        await supabase.from("mind_reader_cache").upsert({
          pet_id,
          image_hash: imageHash,
          thought,
        }, { onConflict: "pet_id,image_hash" });

        console.log(`[analyze-pet-mind] 缓存写入 pet=${pet_id}`);
      }
    } else {
      // 无 pet_id，直接调 AI，不缓存
      thought = await analyzeImage(image_base64, pet_name, species || "宠物");
    }

    // 返回结果
    return new Response(
      JSON.stringify({
        thought,
        cached,
        success: true,
      }),
      {
        status: 200,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  } catch (error) {
    console.error("读心术分析失败:", error);

    return new Response(
      JSON.stringify({
        success: false,
        error: error instanceof Error ? error.message : "分析失败",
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
