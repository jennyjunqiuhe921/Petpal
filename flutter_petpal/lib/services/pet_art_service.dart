// lib/services/pet_art_service.dart
//
// 宠物艺术照生成服务 — 调用 generate-pet-art Edge Function
//
// 用法示例:
//   final result = await PetArtService.generateAndWait(
//     imageFile: selectedImageFile,
//     style:     ArtStyle.pixar,
//   );
//   if (result.isCompleted) {
//     // result.imageUrl 即为生成的图片地址（有效 24h）
//   }

import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

// ---------------------------------------------------------------------------
// 风格枚举
// ---------------------------------------------------------------------------

/// 支持的艺术风格，与 Edge Function 中的 STYLE_MAP key 一一对应
enum ArtStyle {
  pixar('pixar', 'Pixar 3D', '🎬'),
  sketch('sketch', '铅笔素描', '✏️'),
  cyberpunk('cyberpunk', '赛博朋克', '🤖'),
  watercolor('watercolor', '水彩画', '🎨'),
  vintage('vintage', '复古照片', '📷'),
  anime('anime', '动漫风', '🌸'),
  oilPainting('oil_painting', '油画', '🖼️'),
  cartoon('cartoon', '漫画风', '💬');

  /// Edge Function 接收的 style_type 字符串
  final String value;
  /// UI 展示名称
  final String displayName;
  /// 装饰用图标
  final String emoji;

  const ArtStyle(this.value, this.displayName, this.emoji);
}

// ---------------------------------------------------------------------------
// 响应模型
// ---------------------------------------------------------------------------

/// 艺术照生成结果
class PetArtResult {
  final bool success;
  final String? imageUrl; // 生成图片永久链接（Storage Public URL）
  final String? taskId;   // DashScope 任务 ID
  final String? status;   // SUCCEEDED | PENDING | RUNNING | FAILED | TIMEOUT
  final String? error;    // 错误信息

  const PetArtResult({
    required this.success,
    this.imageUrl,
    this.taskId,
    this.status,
    this.error,
  });

  bool get isCompleted => status == 'SUCCEEDED';
  bool get isPending   => status == 'PENDING' || status == 'RUNNING' || status == 'pending';
  bool get isFailed    => status == 'FAILED' || status == 'TIMEOUT';
}

// ---------------------------------------------------------------------------
// 服务类
// ---------------------------------------------------------------------------

class PetArtService {
  static const _functionName = 'generate-pet-art';

  // -----------------------------------------------------------------------
  // 核心入口：提交 + 自动等待完成
  // -----------------------------------------------------------------------

  /// 上传宠物图片并生成指定风格的艺术照，自动处理异步轮询
  ///
  /// [imageFile]  原图文件（建议在调用前压缩至 < 500 KB，以免超过 Edge Function 请求体限制）
  /// [style]      目标艺术风格
  ///
  /// 抛出异常时 caller 需自行处理（如网络超时、服务端错误）
  static Future<PetArtResult> generateAndWait({
    required File imageFile,
    required ArtStyle style,
  }) async {
    // 图片 → base64 data URI
    final bytes   = await imageFile.readAsBytes();
    final mime    = _detectMime(imageFile.path);
    final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';

    // POST { image_base64, style_type, user_id } → Edge Function 内部轮询 ~110s
    final userId = Supabase.instance.client.auth.currentSession?.user.id;

    final res = await Supabase.instance.client.functions.invoke(
      _functionName,
      body: {
        'image_base64': dataUri,
        'style_type':   style.value,
        'user_id':      userId, // 用于 generated_photos 表关联
      },
    );

    final result = _parse(res.data as Map<String, dynamic>);

    // 情况 A: Edge Function 内部轮询已完成
    if (result.isCompleted || result.isFailed) return result;

    // 情况 B: 110s 内未完成，Edge Function 返回了 task_id → 客户端继续轮询
    if (result.taskId != null && result.isPending) {
      return await _clientPoll(result.taskId!);
    }

    return result;
  }

  // -----------------------------------------------------------------------
  // 客户端轮询
  // -----------------------------------------------------------------------

  /// 轮询单次状态（POST { task_id }）
  static Future<PetArtResult> pollTask({required String taskId}) async {
    final res = await Supabase.instance.client.functions.invoke(
      _functionName,
      body: { 'task_id': taskId },
    );
    return _parse(res.data as Map<String, dynamic>);
  }

  /// 轮询直到完成或超时
  static Future<PetArtResult> _clientPoll(
    String taskId, {
    Duration timeout  = const Duration(minutes: 3),
    Duration interval = const Duration(seconds: 5),
  }) async {
    final deadline = DateTime.now().add(timeout);

    while (DateTime.now().isBefore(deadline)) {
      await Future.delayed(interval);
      final result = await pollTask(taskId: taskId);
      if (!result.isPending) return result;
    }

    return PetArtResult(
      success: false,
      taskId:  taskId,
      status:  'TIMEOUT',
      error:   '图片生成超时（3分钟），请重新尝试',
    );
  }

  // -----------------------------------------------------------------------
  // Helpers
  // -----------------------------------------------------------------------

  static PetArtResult _parse(Map<String, dynamic> data) {
    return PetArtResult(
      success:  data['success'] == true,
      imageUrl: data['image_url'] as String?,
      taskId:   data['task_id']   as String?,
      status:   data['status']    as String?,
      error:    data['error']     as String?,
    );
  }

  /// 根据文件后缀推断 MIME type
  static String _detectMime(String path) {
    final ext = path.split('.').last.toLowerCase();
    return switch (ext) {
      'png'        => 'image/png',
      'jpg', 'jpeg' => 'image/jpeg',
      'gif'        => 'image/gif',
      'webp'       => 'image/webp',
      _            => 'image/jpeg',
    };
  }
}
