/// 记忆数据模型
class Memory {
  final String id;
  final String userId;
  final String? petId;
  final String content;
  final MemoryType type;
  final double importance;
  final double? similarity; // 搜索时返回的相似度
  final DateTime createdAt;
  final DateTime? lastAccessedAt;
  final Map<String, dynamic>? metadata;

  Memory({
    required this.id,
    required this.userId,
    this.petId,
    required this.content,
    this.type = MemoryType.fact,
    this.importance = 0.5,
    this.similarity,
    required this.createdAt,
    this.lastAccessedAt,
    this.metadata,
  });

  factory Memory.fromJson(Map<String, dynamic> json) {
    return Memory(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      petId: json['pet_id'] as String?,
      content: json['content'] as String,
      type: MemoryType.fromString(json['memory_type'] as String? ?? 'fact'),
      importance: (json['importance'] as num?)?.toDouble() ?? 0.5,
      similarity: (json['similarity'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
      lastAccessedAt: json['last_accessed_at'] != null
          ? DateTime.parse(json['last_accessed_at'] as String)
          : null,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'pet_id': petId,
        'content': content,
        'memory_type': type.value,
        'importance': importance,
        'created_at': createdAt.toIso8601String(),
        'metadata': metadata,
      };

  @override
  String toString() => 'Memory(content: $content, importance: $importance)';
}

/// 记忆类型枚举
enum MemoryType {
  fact('fact', '事实'),        // 客观事实: "用户养了一只金毛叫大黄"
  preference('preference', '偏好'), // 用户偏好: "用户喜欢中餐"
  event('event', '事件'),      // 历史事件: "上周带大黄去打了疫苗"
  summary('summary', '摘要');  // 对话摘要

  final String value;
  final String label;

  const MemoryType(this.value, this.label);

  static MemoryType fromString(String value) {
    return MemoryType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => MemoryType.fact,
    );
  }
}

/// 记忆摘要
class MemorySummary {
  final String id;
  final String userId;
  final String? petId;
  final String summary;
  final DateTime periodStart;
  final DateTime periodEnd;
  final int memoryCount;
  final DateTime createdAt;

  MemorySummary({
    required this.id,
    required this.userId,
    this.petId,
    required this.summary,
    required this.periodStart,
    required this.periodEnd,
    this.memoryCount = 0,
    required this.createdAt,
  });

  factory MemorySummary.fromJson(Map<String, dynamic> json) {
    return MemorySummary(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      petId: json['pet_id'] as String?,
      summary: json['summary'] as String,
      periodStart: DateTime.parse(json['period_start'] as String),
      periodEnd: DateTime.parse(json['period_end'] as String),
      memoryCount: json['memory_count'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

/// 聊天消息
class ChatMessage {
  final String? id;
  final String userId;
  final String? petId;
  final String role; // 'user', 'assistant', 'system'
  final String content;
  final bool processed;
  final DateTime createdAt;

  ChatMessage({
    this.id,
    required this.userId,
    this.petId,
    required this.role,
    required this.content,
    this.processed = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'pet_id': petId,
        'role': role,
        'content': content,
        'processed': processed,
      };
}
