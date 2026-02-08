// supabase/functions/analyze-pet-personality/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * analyze-pet-personality — 宠物性格分析
 *
 * 功能：从宠物照片分析生成 MBTI 风格的性格档案
 *
 * 请求格式：
 * POST {
 *   pet_id: string,
 *   image_base64: string,  // data:image/jpeg;base64,/9j/4AAQ...
 *   pet_name: string,
 *   species?: string       // 可选，"猫", "狗" 等
 * }
 *
 * 响应格式：
 * {
 *   personality: string,         // "ENFP - 活泼的探险家"
 *   speaking_style: {
 *     tone: string,              // "活泼可爱"
 *     self_reference: string,    // "本喵"
 *     catchphrase: string        // "喵呜~"
 *   },
 *   traits: {
 *     attack: number,            // 1-5
 *     foodie: number,            // 1-5
 *     energy: number,            // 1-5
 *     clingy: number,            // 1-5
 *     smart: number              // 1-5
 *   },
 *   vibe_description: string,    // AI 评语
 *   success: true
 * }
 *
 * ⚠️ 需要环境变量：DASHSCOPE_API_KEY, SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
 */

const DASHSCOPE_API_KEY = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_VISION_URL = "https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation";

// ==================== System Prompt 构建 ====================

function buildPrompt(petName: string, species: string): string {
  return `你是一位专业的宠物心理分析师。请根据这张照片，分析这只名叫 ${petName} 的${species}的性格特质。

分析维度：
1. MBTI 性格类型（如 ENFP、ISTJ 等）+ 一句话描述
2. 说话风格：语气、自称、口头禅
3. 性格特质评分（1-5 星）：
   - 攻击力（是否凶猛/护主）
   - 贪吃度（对食物的执着）
   - 活力值（精力是否旺盛）
   - 粘人度（对主人的依赖）
   - 智商（理解力/机敏度）
4. 整体评语（50 字以内）

请严格按照以下 JSON 格式输出，不要有其他内容：

\`\`\`json
{
  "personality": "ENFP - 活泼的探险家",
  "speaking_style": {
    "tone": "活泼可爱",
    "self_reference": "本喵",
    "catchphrase": "喵呜~"
  },
  "traits": {
    "attack": 3,
    "foodie": 4,
    "energy": 5,
    "clingy": 4,
    "smart": 4
  },
  "vibe_description": "精力充沛、好奇心强，总是能发现新鲜事物。虽然偶尔调皮，但内心温柔善良。"
}
\`\`\`

现在请分析照片中的宠物：`;
}

// ==================== 调用 DashScope Vision API ====================

async function analyzePersonality(
  imageBase64: string,
  petName: string,
  species: string
): Promise<any> {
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
        max_tokens: 800,
        temperature: 0.7,
      },
    }),
  });

  if (!response.ok) {
    const errorText = await response.text();
    throw new Error(`DashScope API 调用失败: ${response.status} - ${errorText}`);
  }

  const data = await response.json();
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

  // 确保是字符串并提取 JSON（处理可能的 markdown 代码块）
  let jsonText = String(content).trim();
  if (jsonText.includes("```json")) {
    jsonText = jsonText.replace(/```json\n?/g, "").replace(/```\n?/g, "");
  } else if (jsonText.includes("```")) {
    jsonText = jsonText.replace(/```\n?/g, "");
  }

  try {
    return JSON.parse(jsonText);
  } catch (e) {
    console.error("JSON 解析失败，原始内容:", content);
    throw new Error("AI 返回格式错误");
  }
}

// ==================== 更新数据库 ====================

async function updatePetProfile(petId: string, analysisResult: any) {
  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";

  if (!supabaseUrl || !supabaseKey) {
    console.warn("Supabase 未配置，跳过数据库更新");
    return;
  }

  const supabase = createClient(supabaseUrl, supabaseKey);

  const { error } = await supabase
    .from("pets")
    .update({
      static_profile: {
        speaking_style: analysisResult.speaking_style,
        traits: analysisResult.traits,
        personality_type: analysisResult.personality,
      },
    })
    .eq("id", petId);

  if (error) {
    console.error("数据库更新失败:", error);
    throw new Error(`数据库更新失败: ${error.message}`);
  }

  console.log(`✅ 宠物 ${petId} 性格档案已更新`);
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
    if (!image_base64 || !pet_name) {
      return new Response(
        JSON.stringify({
          success: false,
          error: "缺少必要参数: image_base64 和 pet_name",
        }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // 调用视觉分析
    const result = await analyzePersonality(
      image_base64,
      pet_name,
      species || "宠物"
    );

    // 更新数据库（如果提供了 pet_id）
    if (pet_id) {
      try {
        await updatePetProfile(pet_id, result);
      } catch (dbError) {
        console.error("数据库更新失败（非致命）:", dbError);
        // 继续返回结果，不因数据库错误而失败
      }
    }

    // 返回结果
    return new Response(
      JSON.stringify({
        personality: result.personality,
        speaking_style: result.speaking_style,
        traits: result.traits,
        vibe_description: result.vibe_description,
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
    console.error("性格分析失败:", error);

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
