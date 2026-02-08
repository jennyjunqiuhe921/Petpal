// lib/services/vision_service.dart
//
// 宠物视觉分析服务 — 调用 Supabase Edge Functions
//
// 功能：
// 1. 读心术 - analyze-pet-mind
// 2. 性格分析 - analyze-pet-personality

import 'dart:convert';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

// ---------------------------------------------------------------------------
// 模型定义
// ---------------------------------------------------------------------------

/// 性格分析结果
class PersonalityResult {
  final String personality;
  final SpeakingStyle speakingStyle;
  final PersonalityTraits traits;
  final String vibeDescription;

  PersonalityResult({
    required this.personality,
    required this.speakingStyle,
    required this.traits,
    required this.vibeDescription,
  });

  factory PersonalityResult.fromJson(Map<String, dynamic> json) {
    return PersonalityResult(
      personality: json['personality'] as String,
      speakingStyle: SpeakingStyle.fromJson(json['speaking_style'] as Map<String, dynamic>),
      traits: PersonalityTraits.fromJson(json['traits'] as Map<String, dynamic>),
      vibeDescription: json['vibe_description'] as String,
    );
  }
}

/// 说话风格
class SpeakingStyle {
  final String tone;
  final String selfReference;
  final String catchphrase;

  SpeakingStyle({
    required this.tone,
    required this.selfReference,
    required this.catchphrase,
  });

  factory SpeakingStyle.fromJson(Map<String, dynamic> json) {
    return SpeakingStyle(
      tone: json['tone'] as String,
      selfReference: json['self_reference'] as String,
      catchphrase: json['catchphrase'] as String,
    );
  }
}

/// 性格特质（1-5 星）
class PersonalityTraits {
  final int attack;   // 攻击力
  final int foodie;   // 贪吃度
  final int energy;   // 活力值
  final int clingy;   // 粘人度
  final int smart;    // 智商

  PersonalityTraits({
    required this.attack,
    required this.foodie,
    required this.energy,
    required this.clingy,
    required this.smart,
  });

  factory PersonalityTraits.fromJson(Map<String, dynamic> json) {
    return PersonalityTraits(
      attack: json['attack'] as int,
      foodie: json['foodie'] as int,
      energy: json['energy'] as int,
      clingy: json['clingy'] as int,
      smart: json['smart'] as int,
    );
  }
}

// ---------------------------------------------------------------------------
// 服务类
// ---------------------------------------------------------------------------

class VisionService {
  static final _supabase = Supabase.instance.client;

  // -----------------------------------------------------------------------
  // 读心术 - 分析宠物内心想法
  // -----------------------------------------------------------------------

  /// 读心术 - 从照片生成宠物的内心独白
  ///
  /// [petId]      宠物 ID（可选）
  /// [imageFile]  宠物照片
  /// [petName]    宠物名字
  /// [species]    物种（"猫"、"狗"、"鸟"等）
  ///
  /// 返回宠物的内心想法文本
  static Future<String> analyzeMind({
    String? petId,
    required File imageFile,
    required String petName,
    required String species,
  }) async {
    // 图片 → base64 data URI
    final bytes = await imageFile.readAsBytes();
    final mime = _detectMime(imageFile.path);
    final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';

    // 调用 Edge Function
    final res = await _supabase.functions.invoke(
      'analyze-pet-mind',
      body: {
        if (petId != null) 'pet_id': petId,
        'image_base64': dataUri,
        'pet_name': petName,
        'species': species,
      },
    );

    // 解析响应
    final data = res.data as Map<String, dynamic>;

    if (data['success'] != true) {
      throw Exception(data['error'] ?? '读心术分析失败');
    }

    return data['thought'] as String;
  }

  // -----------------------------------------------------------------------
  // 性格分析
  // -----------------------------------------------------------------------

  /// 性格分析 - 从照片生成 MBTI 风格的性格档案
  ///
  /// [petId]      宠物 ID（会自动更新到数据库）
  /// [imageFile]  宠物照片
  /// [petName]    宠物名字
  /// [species]    物种（可选）
  ///
  /// 返回性格分析结果
  static Future<PersonalityResult> analyzePersonality({
    required String petId,
    required File imageFile,
    required String petName,
    String? species,
  }) async {
    // 图片 → base64 data URI
    final bytes = await imageFile.readAsBytes();
    final mime = _detectMime(imageFile.path);
    final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';

    // 调用 Edge Function
    final res = await _supabase.functions.invoke(
      'analyze-pet-personality',
      body: {
        'pet_id': petId,
        'image_base64': dataUri,
        'pet_name': petName,
        if (species != null) 'species': species,
      },
    );

    // 解析响应
    final data = res.data as Map<String, dynamic>;

    if (data['success'] != true) {
      throw Exception(data['error'] ?? '性格分析失败');
    }

    return PersonalityResult.fromJson(data);
  }

  // -----------------------------------------------------------------------
  // Helpers
  // -----------------------------------------------------------------------

  /// 根据文件后缀推断 MIME type
  static String _detectMime(String path) {
    final ext = path.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'jpg' => 'image/jpeg',
      'jpeg' => 'image/jpeg',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }
}
