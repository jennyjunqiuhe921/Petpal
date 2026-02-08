// supabase/functions/generate-pet-art/index.ts

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

/**
 * generate-pet-art — 宠物艺术照生成 + 转存 + 入库
 *
 * POST { image_base64, style_type, user_id? }
 *   → 上传原图 → 调用 DashScope 图生图 → 轮询 → 下载生成图 → 转存 Storage → 入库 → 返回永久链接
 *
 * POST { task_id }
 *   → 查询已有任务；若已完成且未转存，自动执行转存+入库（幂等）
 *
 * GET  ?task_id={id}  → 同 POST { task_id }（curl 调试用）
 * GET  （无参数）      → 返回可用风格列表
 *
 * Storage 文件结构:
 *   pet_art_works/originals/{recordId}.{ext}  — 用户上传的原图
 *   pet_art_works/results/{recordId}.{ext}    — AI 生成的结果图
 *
 * DB 流程:
 *   提交时 → INSERT status=pending（带 task_id 关联）
 *   完成时 → UPDATE status=completed, result_image_url=永久链接
 *   失败时 → UPDATE status=failed
 *
 * ⚠️  DASHSCOPE_API_KEY 需开通百炼图像生成服务权限
 * ⚠️  需要 pet_art_works bucket 和 generated_photos 表已创建
 */

const DASHSCOPE_API_KEY  = Deno.env.get("DASHSCOPE_API_KEY") || "";
const DASHSCOPE_BASE_URL = "https://dashscope.aliyuncs.com/api/v1";
const STORAGE_BUCKET     = "pet_art_works";

// ==================== Style → Prompt Map ====================

interface StyleConfig {
  displayName:    string;
  prompt:         string;
  negativePrompt: string;
}

const STYLE_MAP: Record<string, StyleConfig> = {
  pixar: {
    displayName:    "Pixar 3D",
    prompt:         "3D Pixar animation style, cute fluffy character, Disney warm lighting, highly detailed textures, vibrant colors, soft shadows, smooth rendering, cinematic composition",
    negativePrompt: "ugly, deformed, low quality, blurry, watermark, text overlay, harsh lighting, flat shading",
  },
  sketch: {
    displayName:    "铅笔素描",
    prompt:         "pencil sketch drawing, hand-drawn, fine detailed line work, black and white only, crosshatching shading, charcoal texture, realistic proportions, paper texture visible",
    negativePrompt: "color, colorful, photograph, digital painting, flat shading, blurry, smooth gradient",
  },
  cyberpunk: {
    displayName:    "赛博朋克",
    prompt:         "cyberpunk 2077 aesthetic, neon glow, dark futuristic atmosphere, glowing cyan magenta edges, holographic, sci-fi, high contrast, rain-soaked reflections, moody cinematic",
    negativePrompt: "natural daylight, cute pastel, cheerful, nature, cartoon, soft warm",
  },
  watercolor: {
    displayName:    "水彩画",
    prompt:         "watercolor painting, soft flowing colors, transparent layered washes, wet brush strokes, dreamy ethereal atmosphere, light airy composition, pastel tones, hand-painted",
    negativePrompt: "sharp hard edges, digital art, photograph, oil paint, dark heavy shadows, harsh contrast",
  },
  vintage: {
    displayName:    "复古照片",
    prompt:         "vintage photograph, sepia warm tone, aged paper texture, 1950s retro film grain, nostalgic faded color, classic portrait lighting, worn edges vignette, antique feel",
    negativePrompt: "modern, vibrant saturated, digital, clean crisp, neon, sharp detail, high-tech",
  },
  anime: {
    displayName:    "动漫风",
    prompt:         "Japanese anime illustration, cel-shaded coloring, big expressive eyes, vibrant saturated colors, soft gradient lighting, Studio Ghibli mood, character design poster, detailed background",
    negativePrompt: "realistic photograph, 3D render, dark grim, ugly distorted, western comic, harsh shadow",
  },
  oil_painting: {
    displayName:    "油画",
    prompt:         "oil painting on canvas, rich impasto brush strokes, classical European art style, dramatic chiaroscuro lighting, canvas texture, renaissance masterpiece, deep saturated colors, baroque",
    negativePrompt: "digital art, flat color, photograph, cartoon, watercolor, smooth gradient, anime",
  },
  cartoon: {
    displayName:    "漫画风",
    prompt:         "cartoon illustration, bold clean outlines, bright cheerful saturated colors, exaggerated playful features, comic book style, simple fun design, friendly character",
    negativePrompt: "realistic, photograph, dark moody, detailed texture, 3D render, anime, horror",
  },
};

// ==================== Supabase Client ====================

function supabaseClient() {
  return createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );
}

// ==================== Base64 / 图片工具 ====================

/** 解析 base64 data URI → { mime, bytes } */
function parseDataUri(dataUri: string): { mime: string; bytes: Uint8Array } {
  let raw: string;
  let mime = "image/jpeg";

  if (dataUri.startsWith("data:")) {
    const commaIdx = dataUri.indexOf(",");
    const header   = dataUri.substring(0, commaIdx);
    raw            = dataUri.substring(commaIdx + 1);
    mime           = header.match(/data:([^;]+)/)?.[1] || mime;
  } else {
    raw = dataUri;
  }

  const binary = atob(raw);
  const bytes  = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return { mime, bytes };
}

/** MIME → 文件后缀 */
function mimeToExt(mime: string): string {
  if (mime.includes("png"))  return "png";
  if (mime.includes("webp")) return "webp";
  if (mime.includes("gif"))  return "gif";
  return "jpg";
}

/** UUID 格式校验 */
function isValidUUID(str: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(str);
}

// ==================== Storage 操作 ====================

/** 上传图片到 pet_art_works bucket，返回 Public URL */
async function uploadToStorage(
  supabase:    ReturnType<typeof supabaseClient>,
  bytes:       Uint8Array,
  contentType: string,
  storagePath: string
): Promise<string> {
  const blob = new Blob([bytes], { type: contentType });

  const { error } = await supabase.storage
    .from(STORAGE_BUCKET)
    .upload(storagePath, blob, { upsert: true });

  if (error) throw new Error(`Storage 上传失败 [${storagePath}]: ${error.message}`);

  const { data } = supabase.storage.from(STORAGE_BUCKET).getPublicUrl(storagePath);
  return data.publicUrl;
}

/** 从 URL 下载图片 → { bytes, contentType } */
async function fetchImage(url: string): Promise<{ bytes: Uint8Array; contentType: string }> {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`下载图片失败 (${res.status}): ${url}`);
  return {
    bytes:       new Uint8Array(await res.arrayBuffer()),
    contentType: res.headers.get("content-type") || "image/png",
  };
}

// ==================== DashScope 图生图 API ====================

/** 提交图生图任务 → task_id */
async function submitTask(
  imageDataUri:   string,
  prompt:         string,
  negativePrompt: string
): Promise<string> {
  const res = await fetch(
    `${DASHSCOPE_BASE_URL}/services/aigc/image2image/image-synthesis`,
    {
      method: "POST",
      headers: {
        Authorization:       `Bearer ${DASHSCOPE_API_KEY}`,
        "Content-Type":      "application/json",
        "X-DashScope-Async": "enable",
      },
      body: JSON.stringify({
        model: "wan2.5-i2i-preview",
        input: { prompt, images: [imageDataUri] },
        parameters: {
          n:               1,
          size:            "1024*1024",
          negative_prompt: negativePrompt,
          prompt_extend:   true,
        },
      }),
    }
  );

  if (!res.ok) throw new Error(`DashScope 提交失败 (${res.status}): ${await res.text()}`);

  const data   = await res.json();
  const taskId = data.output?.task_id;
  if (!taskId) throw new Error(`未获取到 task_id: ${JSON.stringify(data)}`);
  return taskId as string;
}

/** 查询单次任务状态 */
async function queryTask(taskId: string): Promise<{
  status:   string;    // PENDING | RUNNING | SUCCEEDED | FAILED
  imageUrl?: string;
  error?:   string;
}> {
  const res = await fetch(`${DASHSCOPE_BASE_URL}/tasks/${taskId}`, {
    headers: { Authorization: `Bearer ${DASHSCOPE_API_KEY}` },
  });

  if (!res.ok) throw new Error(`查询任务失败 (${res.status}): ${await res.text()}`);

  const data   = await res.json();
  const status = data.output?.task_status || "PENDING";

  if (status === "SUCCEEDED") return { status, imageUrl: data.output?.results?.[0]?.url };
  if (status === "FAILED")    return { status, error: data.output?.task_error || "生成失败" };
  return { status };
}

/** 轮询直到完成或超时（默认 110s） */
async function pollUntilDone(
  taskId:    string,
  timeoutMs: number = 110_000
): Promise<{ imageUrl?: string; timedOut?: boolean; error?: string }> {
  const deadline = Date.now() + timeoutMs;

  while (Date.now() < deadline) {
    await new Promise((r) => setTimeout(r, 5000));
    const result = await queryTask(taskId);

    if (result.status === "SUCCEEDED") return { imageUrl: result.imageUrl };
    if (result.status === "FAILED")    return { error: result.error };
  }

  return { timedOut: true };
}

// ==================== 转存流程 ====================

/**
 * 下载 DashScope 临时图片 → 上传到 Storage → 更新 DB 记录
 * @returns 永久公开 URL
 */
async function transferResult(
  supabase: ReturnType<typeof supabaseClient>,
  dashUrl:  string,  // DashScope 临时图片 URL
  recordId: string   // generated_photos.id（同时用作 Storage 文件名）
): Promise<string> {
  // 下载临时图片
  const { bytes, contentType } = await fetchImage(dashUrl);
  const ext = mimeToExt(contentType);

  // 上传到 Storage
  const storagePath  = `results/${recordId}.${ext}`;
  const permanentUrl = await uploadToStorage(supabase, bytes, contentType, storagePath);

  // 更新 DB
  await supabase
    .from("generated_photos")
    .update({
      result_image_url: permanentUrl,
      status:           "completed",
      updated_at:       new Date().toISOString(),
    })
    .eq("id", recordId);

  return permanentUrl;
}

/**
 * 查询任务状态；若 SUCCEEDED 且未转存过，自动执行转存（幂等安全）
 * 用于 GET/POST 轮询路径
 */
async function queryAndTransferIfReady(
  supabase: ReturnType<typeof supabaseClient>,
  taskId:   string
): Promise<{ status: string; imageUrl?: string; error?: string }> {
  const result = await queryTask(taskId);

  if (result.status !== "SUCCEEDED") return result;

  // SUCCEEDED — 查看 DB 是否已转存
  const { data: record } = await supabase
    .from("generated_photos")
    .select("id, result_image_url, status")
    .eq("task_id", taskId)
    .maybeSingle();

  // 已转存完成 → 直接返回缓存的永久 URL
  if (record?.status === "completed" && record?.result_image_url) {
    return { status: "SUCCEEDED", imageUrl: record.result_image_url };
  }

  // 有 pending 记录 → 执行转存
  if (record?.id) {
    try {
      const permanentUrl = await transferResult(supabase, result.imageUrl!, record.id);
      return { status: "SUCCEEDED", imageUrl: permanentUrl };
    } catch (e) {
      console.error("[generate-pet-art] ⚠️ Transfer failed, returning temp URL:", e);
      return { status: "SUCCEEDED", imageUrl: result.imageUrl }; // fallback: 临时 URL
    }
  }

  // 无 DB 记录（极端情况）→ 返回临时 URL
  return result;
}

// ==================== Response 工具 ====================

const CORS         = { "Access-Control-Allow-Origin": "*" };
const JSON_HEADERS = { "Content-Type": "application/json", ...CORS };

function jsonRes(body: object, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: JSON_HEADERS });
}

// ==================== 主入口 ====================

Deno.serve(async (req: Request) => {
  // CORS preflight
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        ...CORS,
        "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
        "Access-Control-Allow-Headers":
          "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  const url = new URL(req.url);

  try {
    // ===================================================================
    // GET
    // ===================================================================
    if (req.method === "GET") {
      const taskId = url.searchParams.get("task_id");

      // 无参数 → 返回风格列表
      if (!taskId) {
        const styles = Object.entries(STYLE_MAP).map(([key, cfg]) => ({
          style_type:   key,
          display_name: cfg.displayName,
        }));
        return jsonRes({ available_styles: styles });
      }

      // 有 task_id → 查询 + 自动转存
      const supabase = supabaseClient();
      const result   = await queryAndTransferIfReady(supabase, taskId);

      if (result.status === "SUCCEEDED") {
        return jsonRes({ success: true, status: "SUCCEEDED", image_url: result.imageUrl, task_id: taskId });
      }
      if (result.status === "FAILED") {
        return jsonRes({ success: false, status: "FAILED", error: result.error, task_id: taskId }, 500);
      }
      return jsonRes({ success: false, status: result.status, task_id: taskId, message: "正在生成中…" });
    }

    // ===================================================================
    // POST
    // ===================================================================
    if (req.method !== "POST") {
      return jsonRes({ error: "仅支持 GET / POST" }, 405);
    }

    const body = await req.json();

    // -----------------------------------------------------------------
    // POST { task_id } — 轮询 + 自动转存
    // -----------------------------------------------------------------
    if (body.task_id && !body.image_base64) {
      console.log(`[generate-pet-art] Polling task: ${body.task_id}`);
      const supabase = supabaseClient();
      const result   = await queryAndTransferIfReady(supabase, body.task_id);

      if (result.status === "SUCCEEDED") {
        return jsonRes({ success: true, status: "SUCCEEDED", image_url: result.imageUrl, task_id: body.task_id });
      }
      if (result.status === "FAILED") {
        // 标记 DB 为失败
        await supabase
          .from("generated_photos")
          .update({ status: "failed", updated_at: new Date().toISOString() })
          .eq("task_id", body.task_id);
        return jsonRes({ success: false, status: "FAILED", error: result.error, task_id: body.task_id }, 500);
      }
      return jsonRes({ success: false, status: result.status, task_id: body.task_id, message: "正在生成中…" });
    }

    // -----------------------------------------------------------------
    // POST { image_base64, style_type, user_id? } — 完整生成流程
    // -----------------------------------------------------------------
    const { image_base64, style_type, user_id } = body as {
      image_base64?: string;
      style_type?:   string;
      user_id?:      string;
    };

    // 参数校验
    if (!image_base64) {
      return jsonRes({ error: "缺少必要参数 image_base64" }, 400);
    }

    const styleCfg = style_type ? STYLE_MAP[style_type] : undefined;
    if (!styleCfg) {
      const available = Object.keys(STYLE_MAP);
      return jsonRes(
        {
          error: `无效的 style_type "${style_type}"。可用风格: ${available.join(", ")}`,
          available_styles: available,
        },
        400
      );
    }

    const supabase = supabaseClient();
    const recordId = crypto.randomUUID(); // DB 主键 + Storage 文件名基础

    // ── Step 1: 上传原图到 Storage ──────────────────────────────────
    let originalImageUrl: string | null = null;
    try {
      const { mime, bytes } = parseDataUri(image_base64);
      const origPath        = `originals/${recordId}.${mimeToExt(mime)}`;
      originalImageUrl      = await uploadToStorage(supabase, bytes, mime, origPath);
      console.log(`[generate-pet-art] ✅ Original uploaded: ${origPath}`);
    } catch (e) {
      // 非致命 — 原图上传失败不阻塞生成流程
      console.error("[generate-pet-art] ⚠️ Original upload failed:", e);
    }

    // ── Step 2: 提交到 DashScope ────────────────────────────────────
    const imageDataUri = image_base64.startsWith("data:")
      ? image_base64
      : `data:image/jpeg;base64,${image_base64}`;

    const finalPrompt =
      `${styleCfg.prompt}, ` +
      `a cute pet as the main subject, ` +
      `preserve the original pet's identity and appearance, ` +
      `high quality detailed output`;

    console.log(`[generate-pet-art] Submitting to DashScope: style=${style_type}`);
    const taskId = await submitTask(imageDataUri, finalPrompt, styleCfg.negativePrompt);
    console.log(`[generate-pet-art] task_id=${taskId}`);

    // ── Step 3: 插入 pending 记录 ────────────────────────────────────
    const sanitizedUserId = (user_id && isValidUUID(user_id)) ? user_id : null;

    const baseRecord = {
      id:                 recordId,
      task_id:            taskId,
      original_image_url: originalImageUrl,
      style_type:         style_type,
      status:             "pending",
    };

    let { error: insertError } = await supabase
      .from("generated_photos")
      .insert({ ...baseRecord, user_id: sanitizedUserId });

    // FK 约束失败（user_id 不存在于 auth.users）→ 无 user_id 重试
    if (insertError && sanitizedUserId) {
      console.warn("[generate-pet-art] ⚠️ user_id FK violation, retrying without user_id");
      ({ error: insertError } = await supabase
        .from("generated_photos")
        .insert({ ...baseRecord, user_id: null }));
    }

    if (insertError) {
      console.error("[generate-pet-art] ⚠️ DB insert failed:", insertError.message);
      // 非致命 — 继续生成流程，只是不会入库
    }

    // ── Step 4: 内部轮询（最多 110s）─────────────────────────────────
    console.log(`[generate-pet-art] Polling...`);
    const poll = await pollUntilDone(taskId);

    // ── Step 5a: 失败 ───────────────────────────────────────────────
    if (poll.error) {
      await supabase
        .from("generated_photos")
        .update({ status: "failed", updated_at: new Date().toISOString() })
        .eq("id", recordId);
      return jsonRes({ success: false, status: "FAILED", error: poll.error, task_id: taskId }, 500);
    }

    // ── Step 5b: 超时 → 返回 task_id，客户端继续轮询 ─────────────────
    if (poll.timedOut) {
      console.log(`[generate-pet-art] ⏳ Timeout → task_id=${taskId} for client poll`);
      return jsonRes({
        success: false,
        status:  "pending",
        task_id: taskId,
        message: "图片仍在生成中，请使用 task_id 继续轮询",
      });
    }

    // ── Step 5c: 成功 → 转存生成图片到 Storage ──────────────────────
    let finalImageUrl: string;
    try {
      finalImageUrl = await transferResult(supabase, poll.imageUrl!, recordId);
      console.log(`[generate-pet-art] ✅ Result saved: ${finalImageUrl}`);
    } catch (transferErr) {
      // 转存失败 → fallback 返回 DashScope 临时 URL（有效 24h）
      console.error("[generate-pet-art] ⚠️ Transfer failed, returning temp URL:", transferErr);
      finalImageUrl = poll.imageUrl!;
    }

    return jsonRes({ success: true, status: "SUCCEEDED", image_url: finalImageUrl, task_id: taskId });

  } catch (error) {
    console.error("[generate-pet-art] Error:", error);
    return jsonRes(
      { error: error instanceof Error ? error.message : "未知错误" },
      500
    );
  }
});
