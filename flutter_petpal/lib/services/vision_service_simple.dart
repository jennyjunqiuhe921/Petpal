// lib/services/vision_service.dart
//
// 宠物视觉分析服务 - 简化版
// 调用 Supabase Edge Functions

import 'dart:convert';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class VisionService {
  static final _supabase = Supabase.instance.client;

  /// 读心术 - 分析宠物内心想法
  ///
  /// [imageUrl] 图片的 base64 data URI (格式: "data:image/jpeg;base64,...")
  ///            或者传入 File 对象会自动转换
  /// [petContext] 宠物上下文信息，格式: "宠物名字:Momo,物种:猫"
  ///
  /// 返回宠物的内心独白，失败返回 null
  static Future<String?> analyzePetMind({
    required dynamic imageUrl, // 可以是 String (data URI) 或 File
    String petContext = '',
  }) async {
    try {
      print('📤 调用读心术 Edge Function...');

      // 处理图片输入
      String imageBase64;
      if (imageUrl is File) {
        // 如果是 File，转换为 base64
        final bytes = await imageUrl.readAsBytes();
        final base64String = base64Encode(bytes);
        imageBase64 = 'data:image/jpeg;base64,$base64String';
      } else if (imageUrl is String) {
        imageBase64 = imageUrl;
      } else {
        throw Exception('imageUrl 必须是 String 或 File 类型');
      }

      // 解析上下文
      final context = _parseContext(petContext);

      // 调用 Edge Function
      final response = await _supabase.functions.invoke(
        'analyze-pet-mind',
        body: {
          'image_base64': imageBase64,
          'pet_name': context['petName'] ?? '宠物',
          'species': context['species'] ?? '宠物',
          if (context['petId'] != null) 'pet_id': context['petId'],
        },
      );

      // 解析响应
      final data = response.data as Map<String, dynamic>?;

      if (data == null) {
        print('❌ 读心术响应为空');
        return null;
      }

      if (data['success'] != true) {
        print('❌ 读心术失败: ${data['error']}');
        return null;
      }

      final result = data['thought'] as String?;
      print('✅ 读心术成功: ${result?.substring(0, 30)}...');

      return result;

    } catch (e, stackTrace) {
      print('❌ 读心术调用异常: $e');
      print('堆栈: $stackTrace');
      return null;
    }
  }

  /// 性格分析 - 生成宠物性格档案
  ///
  /// [imageUrl] 图片的 base64 data URI 或 File 对象
  /// [petContext] 宠物上下文信息
  ///
  /// 返回性格分析结果（JSON 字符串），失败返回 null
  static Future<String?> analyzePetPersonality({
    required dynamic imageUrl,
    String petContext = '',
  }) async {
    try {
      print('📤 调用性格分析 Edge Function...');

      // 处理图片输入
      String imageBase64;
      if (imageUrl is File) {
        final bytes = await imageUrl.readAsBytes();
        final base64String = base64Encode(bytes);
        imageBase64 = 'data:image/jpeg;base64,$base64String';
      } else if (imageUrl is String) {
        imageBase64 = imageUrl;
      } else {
        throw Exception('imageUrl 必须是 String 或 File 类型');
      }

      // 解析上下文
      final context = _parseContext(petContext);

      // 调用 Edge Function
      final response = await _supabase.functions.invoke(
        'analyze-pet-personality',
        body: {
          'image_base64': imageBase64,
          'pet_name': context['petName'] ?? '宠物',
          'pet_id': context['petId'] ?? 'unknown',
          if (context['species'] != null) 'species': context['species'],
        },
      );

      // 解析响应
      final data = response.data as Map<String, dynamic>?;

      if (data == null) {
        print('❌ 性格分析响应为空');
        return null;
      }

      if (data['success'] != true) {
        print('❌ 性格分析失败: ${data['error']}');
        return null;
      }

      // 返回完整的性格分析结果（JSON 格式）
      final result = jsonEncode({
        'personality': data['personality'],
        'speaking_style': data['speaking_style'],
        'traits': data['traits'],
        'vibe_description': data['vibe_description'],
      });

      print('✅ 性格分析成功: ${data['personality']}');

      return result;

    } catch (e, stackTrace) {
      print('❌ 性格分析调用异常: $e');
      print('堆栈: $stackTrace');
      return null;
    }
  }

  /// 解析上下文字符串
  /// 格式: "宠物名字:Momo,物种:猫,宠物ID:uuid"
  static Map<String, String?> _parseContext(String context) {
    final result = <String, String?>{};

    if (context.isEmpty) return result;

    final parts = context.split(',');
    for (final part in parts) {
      final kv = part.split(':');
      if (kv.length == 2) {
        final key = kv[0].trim();
        final value = kv[1].trim();

        if (key == '宠物名字' || key == 'petName') {
          result['petName'] = value;
        } else if (key == '物种' || key == 'species') {
          result['species'] = value;
        } else if (key == '宠物ID' || key == 'petId') {
          result['petId'] = value;
        }
      }
    }

    return result;
  }
}
