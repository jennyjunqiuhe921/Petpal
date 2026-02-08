import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/memory.dart';
import '../config/api_config.dart';

/// AI 记忆服务
///
/// 核心功能:
/// 1. 从对话中提取事实 → 存储为记忆
/// 2. 语义搜索相关记忆
/// 3. 递归摘要压缩长期记忆
class MemoryService {
  static SupabaseClient get _supabase => Supabase.instance.client;

  // ============================================
  // 核心方法 1: 添加记忆
  // ============================================

  /// 从文本提取事实并存储为记忆
  static Future<List<String>> extractAndStoreMemories({
    required String conversation,
    required String petId,
    String? petName,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('用户未登录');

    // 1. 使用 LLM 提取事实
    final facts = await _extractFacts(conversation, petName);
    if (facts.isEmpty) return [];

    // 2. 为每个事实生成 embedding 并存储
    final storedIds = <String>[];
    for (final fact in facts) {
      try {
        final embedding = await _generateEmbedding(fact);

        // 调用数据库函数存储 (带去重)
        final result = await _supabase.rpc('add_memory', params: {
          'p_user_id': userId,
          'p_content': fact,
          'p_embedding': embedding,
          'p_pet_id': petId,
          'p_memory_type': _classifyMemoryType(fact),
          'p_importance': 0.6,
        });

        if (result != null) {
          storedIds.add(result.toString());
        }
      } catch (e) {
        print('存储记忆失败: $fact, 错误: $e');
      }
    }

    return storedIds;
  }

  /// 直接添加单条记忆
  static Future<String?> addMemory({
    required String content,
    String? petId,
    MemoryType type = MemoryType.fact,
    double importance = 0.5,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('用户未登录');

    final embedding = await _generateEmbedding(content);

    final result = await _supabase.rpc('add_memory', params: {
      'p_user_id': userId,
      'p_content': content,
      'p_embedding': embedding,
      'p_pet_id': petId,
      'p_memory_type': type.value,
      'p_importance': importance,
    });

    return result?.toString();
  }

  // ============================================
  // 核心方法 2: 搜索记忆
  // ============================================

  /// 语义搜索相关记忆
  static Future<List<Memory>> searchMemories({
    required String query,
    String? petId,
    int limit = 5,
    double threshold = 0.7,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('用户未登录');

    // 生成查询的 embedding
    final queryEmbedding = await _generateEmbedding(query);

    // 调用语义搜索函数
    final results = await _supabase.rpc('match_memories', params: {
      'query_embedding': queryEmbedding,
      'match_user_id': userId,
      'match_pet_id': petId,
      'match_count': limit,
      'match_threshold': threshold,
    });

    return (results as List)
        .map((json) => Memory.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// 获取最近的记忆 (不需要语义搜索)
  static Future<List<Memory>> getRecentMemories({
    String? petId,
    int limit = 10,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('用户未登录');

    final results = await _supabase.rpc('get_recent_memories', params: {
      'p_user_id': userId,
      'p_pet_id': petId,
      'p_limit': limit,
    });

    return (results as List)
        .map((json) => Memory.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  // ============================================
  // 核心方法 3: 构建上下文 (用于 AI 对话)
  // ============================================

  /// 为 AI 对话构建记忆上下文
  static Future<String> buildContextForChat({
    required String userMessage,
    String? petId,
    String? petName,
  }) async {
    // 1. 语义搜索相关记忆
    final relevantMemories = await searchMemories(
      query: userMessage,
      petId: petId,
      limit: 5,
      threshold: 0.6,
    );

    // 2. 获取最近的重要记忆
    final recentMemories = await getRecentMemories(
      petId: petId,
      limit: 3,
    );

    // 3. 合并去重
    final allMemories = <String, Memory>{};
    for (final m in relevantMemories) {
      allMemories[m.id] = m;
    }
    for (final m in recentMemories) {
      allMemories[m.id] = m;
    }

    if (allMemories.isEmpty) {
      return '';
    }

    // 4. 构建上下文字符串
    final buffer = StringBuffer();
    buffer.writeln('【关于${petName ?? "宠物"}的记忆】');
    for (final memory in allMemories.values) {
      buffer.writeln('- ${memory.content}');
    }

    return buffer.toString();
  }

  // ============================================
  // 核心方法 4: 记忆摘要 (长期记忆压缩)
  // ============================================

  /// 将多条记忆压缩成摘要
  static Future<String?> summarizeMemories({
    required String petId,
    int daysToSummarize = 7,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('用户未登录');

    // 1. 获取指定时间段的记忆
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToSummarize));

    final memories = await _supabase
        .from('memories')
        .select('content, memory_type, importance')
        .eq('user_id', userId)
        .eq('pet_id', petId)
        .gte('created_at', cutoffDate.toIso8601String())
        .order('importance', ascending: false)
        .limit(20);

    if ((memories as List).isEmpty) return null;

    // 2. 使用 LLM 生成摘要
    final memoryTexts = memories.map((m) => m['content']).join('\n- ');
    final summary = await _generateSummary(memoryTexts);

    // 3. 存储摘要
    final summaryEmbedding = await _generateEmbedding(summary);

    await _supabase.from('memory_summaries').insert({
      'user_id': userId,
      'pet_id': petId,
      'summary': summary,
      'period_start': cutoffDate.toIso8601String(),
      'period_end': DateTime.now().toIso8601String(),
      'memory_count': memories.length,
      'embedding': summaryEmbedding,
    });

    // 4. 可选: 降低已摘要记忆的重要性
    await _supabase.rpc('decay_memories', params: {
      'p_user_id': userId,
      'decay_rate': 0.2,
      'min_importance': 0.1,
    });

    return summary;
  }

  // ============================================
  // 私有方法: AI 调用
  // ============================================

  /// 使用 LLM 从对话中提取事实
  static Future<List<String>> _extractFacts(String conversation, String? petName) async {
    final prompt = '''
请从以下对话中提取关于${petName ?? '宠物'}的重要事实。
只提取客观事实、用户偏好、重要事件，忽略闲聊。
每条事实用一行表示，不要编号。
如果没有值得记录的事实，返回空。

对话内容:
$conversation

提取的事实:''';

    final response = await _callLLM(prompt);

    // 解析响应，每行一个事实
    return response
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && line.length > 5)
        .toList();
  }

  /// 生成记忆摘要
  static Future<String> _generateSummary(String memories) async {
    final prompt = '''
请将以下关于宠物的记忆整合成一段简洁的摘要（100字以内）。
保留最重要的信息，使用第三人称。

记忆列表:
- $memories

摘要:''';

    return await _callLLM(prompt);
  }

  /// 分类记忆类型
  static String _classifyMemoryType(String fact) {
    final lowerFact = fact.toLowerCase();
    if (lowerFact.contains('喜欢') || lowerFact.contains('偏好') || lowerFact.contains('爱吃')) {
      return 'preference';
    }
    if (lowerFact.contains('去了') || lowerFact.contains('做了') || lowerFact.contains('发生')) {
      return 'event';
    }
    return 'fact';
  }

  /// 调用阿里云 LLM
  static Future<String> _callLLM(String prompt) async {
    final response = await http.post(
      Uri.parse('$APIConfig.dashscopeBaseUrl/chat/completions'),
      headers: {
        'Authorization': 'Bearer $APIConfig.dashscopeApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': APIConfig.chatModel,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 500,
        'temperature': 0.3,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('LLM 调用失败: ${response.body}');
    }

    final data = jsonDecode(response.body);
    return data['choices'][0]['message']['content'] as String;
  }

  /// 生成文本 Embedding
  static Future<String> _generateEmbedding(String text) async {
    final response = await http.post(
      Uri.parse('$APIConfig.dashscopeBaseUrl/embeddings'),
      headers: {
        'Authorization': 'Bearer $APIConfig.dashscopeApiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': APIConfig.embeddingModel,
        'input': text,
        'dimensions': 1536,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Embedding 生成失败: ${response.body}');
    }

    final data = jsonDecode(response.body);
    final embedding = data['data'][0]['embedding'] as List;

    // 转换为 pgvector 格式: [0.1, 0.2, ...]
    return '[${embedding.join(',')}]';
  }

  // ============================================
  // 辅助方法
  // ============================================

  /// 删除记忆
  static Future<void> deleteMemory(String memoryId) async {
    await _supabase.from('memories').delete().eq('id', memoryId);
  }

  /// 获取记忆统计
  static Future<Map<String, int>> getMemoryStats({String? petId}) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('用户未登录');

    var query = _supabase
        .from('memories')
        .select('memory_type')
        .eq('user_id', userId);

    if (petId != null) {
      query = query.eq('pet_id', petId);
    }

    final results = await query;

    final stats = <String, int>{
      'total': 0,
      'fact': 0,
      'preference': 0,
      'event': 0,
      'summary': 0,
    };

    for (final row in results as List) {
      stats['total'] = stats['total']! + 1;
      final type = row['memory_type'] as String;
      stats[type] = (stats[type] ?? 0) + 1;
    }

    return stats;
  }
}
