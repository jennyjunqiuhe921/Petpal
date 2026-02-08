# Petpal AI 记忆系统 - Edge Functions 文档

## 系统概述

基于 **Mem0** + **Long-Memory-Character-Chat** + **RSum** 三大开源项目的核心逻辑，为 Petpal 实现了完整的 AI 长期记忆系统。

### 架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                     Petpal AI 记忆系统                           │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Flutter App                                                     │
│      │                                                           │
│      ▼                                                           │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                   Edge Functions                         │    │
│  ├─────────────────────────────────────────────────────────┤    │
│  │                                                          │    │
│  │  pet-chat ◄────────── 主聊天入口                         │    │
│  │      │                                                   │    │
│  │      ├──► pet-memory-search (检索相关记忆)               │    │
│  │      │                                                   │    │
│  │      └──► pet-memory-add (后台提取记忆)                  │    │
│  │                                                          │    │
│  │  pet-memory-summarize ◄─── 定期/手动触发递归摘要         │    │
│  │                                                          │    │
│  │  analyze-pet-visual ◄─── 宠物图片分析 (已有)             │    │
│  │                                                          │    │
│  └─────────────────────────────────────────────────────────┘    │
│      │                                                           │
│      ▼                                                           │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                   Supabase Database                      │    │
│  ├─────────────────────────────────────────────────────────┤    │
│  │  pets.static_profile    → 静态人格画像 (JSON)            │    │
│  │  pets.evolved_summary   → 中期记忆/演化档案              │    │
│  │  memories + embedding   → 长期语义记忆 (pgvector)        │    │
│  │  memory_summaries       → 递归摘要存储                   │    │
│  │  chat_logs              → 对话历史                       │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## API 端点

**Base URL**: `https://rdimpabyudcqemefldgv.supabase.co/functions/v1`

### 1. pet-chat（主聊天接口）

带长期记忆的宠物拟人化对话，集成三层记忆架构。

**Endpoint**: `POST /pet-chat`

**Request**:
```json
{
  "user_id": "uuid",
  "pet_id": "uuid",
  "message": "你今天想吃什么？",
  "chat_history": [
    {"role": "user", "content": "你好"},
    {"role": "assistant", "content": "汪汪~主人好！"}
  ]
}
```

**Response**:
```json
{
  "success": true,
  "reply": "本汪今天想吃鸡肉罐头！上次吃的那个超好吃的~ 🐕",
  "pet_name": "豆豆",
  "memories_used": 2
}
```

**核心逻辑**（来自 Long-Memory-Character-Chat）:
```
1. 加载宠物 static_profile → 构建人格 Prompt
2. 加载 evolved_summary → 中期记忆上下文
3. 向量检索 memories → 相关长期记忆
4. 组装完整 Prompt = System + 记忆上下文 + 短期对话 + 用户消息
5. 调用 LLM 生成回复
6. 保存对话到 chat_logs
7. 后台异步调用 pet-memory-add 提取新记忆
```

---

### 2. pet-memory-add（记忆提取与管理）

从对话中自动提取事实，智能决策 ADD/UPDATE/DELETE。

**Endpoint**: `POST /pet-memory-add`

**Request**:
```json
{
  "user_id": "uuid",
  "pet_id": "uuid",
  "pet_name": "豆豆",
  "messages": [
    {"role": "user", "content": "豆豆最近不爱吃狗粮了，只吃鸡肉"},
    {"role": "assistant", "content": "本汪确实觉得鸡肉更好吃~"}
  ]
}
```

**Response**:
```json
{
  "success": true,
  "message": "Processed 1 facts",
  "actions": [
    {
      "fact": "豆豆最近不爱吃狗粮，只喜欢吃鸡肉",
      "action": "ADD",
      "id": "uuid"
    }
  ]
}
```

**核心逻辑**（来自 Mem0）:
```
1. 事实提取 (Fact Extraction)
   - 使用 LLM 从对话中提取关键事实
   - 分类：偏好/习惯/健康/事件/关系/性格
   - 评估重要性 0-1

2. 相似度检索 (Similarity Search)
   - 生成事实的向量嵌入
   - pgvector 检索 Top-K 相似记忆

3. 决策引擎 (Decision Engine)
   - ADD: 全新信息
   - UPDATE: 补充现有记忆
   - DELETE: 矛盾信息，删除旧记忆
   - NONE: 重复，不操作

4. 执行操作 (Execute Action)
   - 写入/更新/删除 memories 表
   - UPDATE 时强化重要性 (*1.1)
```

**Prompt 设计**（参考 Mem0 FACT_RETRIEVAL_PROMPT）:
```
你是一个宠物信息整理专家，专门从对话中提取关于宠物和主人的关键信息。

请从以下对话中提取重要事实，分类如下：
1. **偏好** - 宠物喜欢/讨厌的食物、玩具、活动等
2. **习惯** - 日常作息、行为模式
3. **健康** - 健康状况、过敏、用药
4. **事件** - 重要日期、经历、里程碑
5. **关系** - 与家人、其他宠物的关系
6. **性格** - 性格特点的新发现

规则：
- 只提取用户消息中的事实，忽略 AI 回复内容
- 每条事实独立、简洁、可存储
- 用第三人称描述宠物
```

---

### 3. pet-memory-search（语义记忆检索）

向量相似度检索 + 画像组装。

**Endpoint**: `POST /pet-memory-search`

**Request**:
```json
{
  "user_id": "uuid",
  "pet_id": "uuid",
  "query": "豆豆喜欢吃什么",
  "top_k": 5,
  "include_profile": true
}
```

**Response**:
```json
{
  "success": true,
  "context": {
    "static_profile": {...},
    "evolved_summary": "...",
    "relevant_memories": [
      {"id": "uuid", "content": "豆豆喜欢吃鸡肉罐头", "similarity": 0.92}
    ],
    "memory_count": 3
  },
  "context_text": "【宠物档案】\n性格特点：活泼、粘人...\n\n【相关记忆】\n1. 豆豆喜欢吃鸡肉罐头 (相关度: 92%)"
}
```

---

### 4. pet-memory-summarize（递归摘要）

实现 RSum 算法，将长对话压缩为结构化档案。

**Endpoint**: `POST /pet-memory-summarize`

**Request**:
```json
{
  "user_id": "uuid",
  "pet_id": "uuid",
  "pet_name": "豆豆",
  "messages": [...],  // 可选，不传则从 chat_logs 读取
  "mode": "incremental"  // incremental | full
}
```

**Response**:
```json
{
  "success": true,
  "message": "Summarized 50 messages",
  "new_summary": "- 喜欢吃鸡肉罐头\n- 每天早上 7 点要出门散步...",
  "evolved_summary": "【性格特点】\n- 活泼好动...\n\n【喜好偏好】\n- 最爱鸡肉罐头..."
}
```

**核心逻辑**（来自 RSum 论文）:
```
递归摘要算法:

function recursiveSummarize(messages, chunkSize=10):
    if len(messages) <= chunkSize:
        return summarize(messages)

    // 1. 分块
    chunks = split(messages, chunkSize)

    // 2. 并行摘要每块
    summaries = parallel_map(chunks, summarize)

    // 3. 合并摘要
    return mergeSummaries(summaries)

增量更新:
    existing_summary + new_summary → LLM 合并 → updated_summary
```

---

## 数据库函数

### match_memories（向量检索）

```sql
-- 调用示例
SELECT * FROM match_memories(
  query_embedding := '[0.1, 0.2, ...]'::text,
  match_threshold := 0.7,
  match_count := 5,
  p_user_id := 'uuid',
  p_pet_id := 'uuid'
);
```

### decay_memories（记忆衰减）

```sql
-- 定期调用，衰减低频记忆
SELECT decay_memories(
  decay_factor := 0.99,      -- 每次衰减为原来的 99%
  min_importance := 0.1      -- 低于此阈值的记忆被删除
);
```

---

## Flutter 集成示例

### 1. 聊天接口调用

```dart
class PetChatService {
  final SupabaseClient _supabase;

  Future<String> chat(String petId, String message, List<ChatMessage> history) async {
    final response = await _supabase.functions.invoke(
      'pet-chat',
      body: {
        'user_id': _supabase.auth.currentUser!.id,
        'pet_id': petId,
        'message': message,
        'chat_history': history.map((m) => {
          'role': m.isUser ? 'user' : 'assistant',
          'content': m.content,
        }).toList(),
      },
    );

    if (response.status != 200) {
      throw Exception(response.data['error']);
    }

    return response.data['reply'];
  }
}
```

### 2. 定期摘要调用

```dart
// 建议在用户退出聊天时调用
Future<void> summarizeMemories(String petId) async {
  await _supabase.functions.invoke(
    'pet-memory-summarize',
    body: {
      'user_id': _supabase.auth.currentUser!.id,
      'pet_id': petId,
      'mode': 'incremental',
    },
  );
}
```

---

## 三层记忆架构说明

| 层级 | 存储位置 | 内容 | 更新频率 |
|------|----------|------|----------|
| **短期** | chat_history 参数 | 最近 10 轮对话原文 | 每轮对话 |
| **中期** | pets.evolved_summary | 结构化宠物档案 | 每次摘要 |
| **长期** | memories + embedding | 独立事实 + 向量 | 实时提取 |

### 记忆流转

```
用户对话 ──► chat_logs (原文存储)
              │
              ├──► pet-memory-add (实时提取事实 → memories)
              │
              └──► pet-memory-summarize (定期摘要 → evolved_summary)
                       │
                       └──► memory_summaries (摘要归档)
```

---

## 核心算法来源

| 算法 | 来源项目 | 用途 |
|------|----------|------|
| 事实提取 + ADD/UPDATE/DELETE 决策 | [Mem0](https://github.com/mem0ai/mem0) | pet-memory-add |
| 三层记忆 + 语义检索 | [Long-Memory-Character-Chat](https://github.com/Caellwyn/long-memory-character-chat) | pet-chat |
| 递归摘要 (RSum) | [arXiv:2308.15022](https://arxiv.org/abs/2308.15022) | pet-memory-summarize |
| 重要性评分 + 衰减 | [AI-Memory](https://github.com/mongodb-partners/ai-memory) | decay_memories |

---

## 部署的 Edge Functions

| 函数名 | 状态 | 用途 |
|--------|------|------|
| `analyze-pet-visual` | ✅ ACTIVE | 宠物图片分析 |
| `pet-memory-add` | ✅ ACTIVE | 记忆提取与管理 |
| `pet-memory-search` | ✅ ACTIVE | 语义记忆检索 |
| `pet-memory-summarize` | ✅ ACTIVE | 递归摘要 |
| `pet-chat` | ✅ ACTIVE | 主聊天接口 |

---

*文档生成时间: 2026-02-04*
