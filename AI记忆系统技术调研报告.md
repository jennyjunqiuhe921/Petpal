# AI 长期记忆系统技术调研报告

## 调研目标

为 Petpal 的 AI 角色扮演系统（宠物人格化对话）寻找技术参考，重点关注：
1. 用户画像存储方式（JSON vs Vector DB）
2. 记忆总结机制
3. 适合 Flutter + Supabase 架构的轻量级实现

---

## 一、行业主流方案对比

### 存储架构对比

| 项目 | 存储方式 | 适用场景 |
|------|----------|----------|
| [Mem0](https://github.com/mem0ai/mem0) | **Vector + Graph 双存储** | 生产级多代理系统 |
| [Long-Memory-Character-Chat](https://github.com/Caellwyn/long-memory-character-chat) | **Vector DB + JSON Scratchpad** | 角色扮演聊天 |
| [AI-Memory (MongoDB)](https://github.com/mongodb-partners/ai-memory) | **MongoDB Atlas + Vector Search** | 企业级记忆服务 |
| [SimpleMem](https://github.com/aiming-lab/SimpleMem) | **压缩记忆单元** | 高效长期记忆 |
| [MemOS](https://github.com/MemTensor/MemOS) | **Memory OS 架构** | 跨任务技能复用 |

### 核心结论

> **主流方案采用「Vector DB + 结构化数据」混合存储**
> - Vector DB：语义检索、相似度匹配
> - JSON/关系型：用户画像、元数据、审计日志

---

## 二、存储方案详解

### 2.1 Vector DB 存储（语义记忆）

**用途**：存储对话/事实的向量嵌入，支持语义相似度检索

```sql
-- Supabase pgvector 示例（你已有的 memories 表）
CREATE TABLE memories (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id),
    pet_id UUID,
    content TEXT,                    -- 原始内容
    embedding VECTOR(1536),          -- 向量嵌入
    importance FLOAT DEFAULT 0.5,    -- 重要性评分
    memory_type TEXT,                -- fact/preference/event/summary
    access_count INT DEFAULT 0,
    created_at TIMESTAMPTZ,
    last_accessed_at TIMESTAMPTZ
);

-- 相似度检索
SELECT * FROM memories
WHERE user_id = $1
ORDER BY embedding <=> $query_embedding
LIMIT 5;
```

**优势**：
- 语义匹配（"喜欢吃鸡肉" ≈ "爱吃肉类零食"）
- 无需精确关键词

### 2.2 JSON 存储（结构化画像）

**用途**：存储宠物静态资料、性格标签、偏好配置

```json
// pets.static_profile 字段示例
{
  "personality": {
    "traits": ["傲娇", "黏人", "贪吃"],
    "energy_level": "high",
    "sociability": "selective"
  },
  "preferences": {
    "favorite_food": "鸡肉罐头",
    "favorite_toy": "逗猫棒",
    "sleep_spot": "主人枕头旁"
  },
  "speaking_style": {
    "self_reference": "本喵",
    "tone": "傲娇",
    "emoji_frequency": "moderate"
  }
}
```

**优势**：
- 结构清晰，易于更新单个字段
- 直接注入 Prompt，无需检索

### 2.3 混合方案（推荐）

```
┌─────────────────────────────────────────────────────────┐
│                    AI 记忆系统架构                        │
├─────────────────────────────────────────────────────────┤
│                                                         │
│   ┌─────────────┐         ┌─────────────────────┐      │
│   │   pets      │         │     memories        │      │
│   │ (JSON画像)   │         │   (Vector记忆)       │      │
│   ├─────────────┤         ├─────────────────────┤      │
│   │ static_     │         │ content + embedding │      │
│   │ profile     │◄───────►│ importance          │      │
│   │ (性格/偏好)  │  关联    │ memory_type         │      │
│   └─────────────┘         └─────────────────────┘      │
│         │                           │                   │
│         ▼                           ▼                   │
│   ┌─────────────────────────────────────────────┐      │
│   │              Prompt 组装                     │      │
│   │  = 静态画像 + Top-K 相关记忆 + 当前对话        │      │
│   └─────────────────────────────────────────────┘      │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## 三、记忆总结机制

### 3.1 递归摘要法（RSum）

> 论文：[Recursively Summarizing Enables Long-Term Dialogue Memory](https://arxiv.org/abs/2308.15022)

**核心思想**：对话 → 小段摘要 → 递归合并 → 全局记忆

```
对话轮次 1-10  ──摘要──►  Memory_1
对话轮次 11-20 ──摘要──►  Memory_2
                           │
Memory_1 + Memory_2  ──合并──►  Memory_Global
```

**实现伪代码**：

```python
def recursive_summarize(messages, window_size=10):
    """递归摘要算法"""
    if len(messages) <= window_size:
        return summarize_chunk(messages)

    # 分块摘要
    chunks = split_into_chunks(messages, window_size)
    summaries = [summarize_chunk(chunk) for chunk in chunks]

    # 递归合并
    return recursive_summarize(summaries, window_size)

def summarize_chunk(messages):
    """使用 LLM 生成摘要"""
    prompt = f"""
    请总结以下对话中的关键信息：
    - 用户提到的偏好和习惯
    - 重要的事件和日期
    - 情感状态变化

    对话内容：
    {messages}

    输出格式：简洁的要点列表
    """
    return llm.generate(prompt)
```

### 3.2 重要性评分 + 衰减机制

> 参考：[AI-Memory Service](https://github.com/mongodb-partners/ai-memory)

```python
class MemoryManager:
    DECAY_FACTOR = 0.99        # 每天衰减
    REINFORCE_FACTOR = 1.1     # 重复提及时强化
    SIMILARITY_THRESHOLD = 0.85 # 相似度阈值

    def add_memory(self, content, embedding):
        # 1. 检索相似记忆
        similar = self.search_similar(embedding, threshold=0.7)

        if similar and similar.score > self.SIMILARITY_THRESHOLD:
            # 2a. 高度相似 → 强化现有记忆
            similar.importance *= self.REINFORCE_FACTOR
            similar.access_count += 1
        else:
            # 2b. 新记忆 → LLM 评估重要性
            importance = self.assess_importance(content)
            self.store(content, embedding, importance)

    def decay_memories(self):
        """定期衰减所有记忆"""
        for memory in self.all_memories:
            memory.importance *= self.DECAY_FACTOR

        # 淘汰低重要性记忆
        self.prune(threshold=0.1)
```

### 3.3 三层记忆架构

> 参考：[Long-Memory-Character-Chat](https://github.com/Caellwyn/long-memory-character-chat)

| 层级 | 存储 | 内容 | 生命周期 |
|------|------|------|----------|
| **短期** | 内存 | 最近 N 轮对话原文 | 单次会话 |
| **中期** | JSON Scratchpad | AI 实时笔记 | 滚动更新 |
| **长期** | Vector DB | 摘要快照 | 永久 |

**实现逻辑**：

```
用户消息 ──► 短期记忆（原文）
              │
              ▼
         AI 生成回复
              │
              ▼
         更新中期笔记 ──► 达到阈值 ──► 快照存入长期记忆
              │
              ▼
         语义检索长期记忆 ──► 注入下次 Prompt
```

---

## 四、推荐项目详解

### 推荐 1：Mem0（最成熟）

**GitHub**: [mem0ai/mem0](https://github.com/mem0ai/mem0) ⭐ 25k+

**为什么推荐**：
- 生产级质量，支持 24+ 向量数据库（包括 pgvector）
- 提供 Python SDK 和 TypeScript SDK
- 支持 User/Session/Agent 三级记忆范围

**核心架构**：

```
┌─────────────────────────────────────────┐
│              Mem0 Pipeline              │
├─────────────────────────────────────────┤
│                                         │
│  消息输入 ──► 事实提取 ──► 相似度检索    │
│                              │          │
│                              ▼          │
│                    LLM 决策引擎         │
│                    ┌────┬────┬────┐    │
│                    │ADD │UPD │DEL │    │
│                    └────┴────┴────┘    │
│                              │          │
│              ┌───────────────┼──────┐  │
│              ▼               ▼      ▼  │
│         Vector Store    Graph Store  History │
│                                         │
└─────────────────────────────────────────┘
```

**关键代码逻辑**：

```python
from mem0 import Memory

# 初始化（可配置 Supabase pgvector）
m = Memory.from_config({
    "vector_store": {
        "provider": "pgvector",
        "config": {
            "connection_string": "postgresql://...",
            "embedding_model_dims": 1536
        }
    }
})

# 添加记忆（自动提取、去重、更新）
m.add(
    "我家猫咪叫豆豆，最喜欢吃鸡肉罐头",
    user_id="user_123",
    metadata={"pet_id": "pet_456"}
)

# 检索相关记忆
memories = m.search("豆豆喜欢吃什么", user_id="user_123")
# 返回：[{"memory": "猫咪豆豆最喜欢鸡肉罐头", "score": 0.92}]
```

**适配 Flutter + Supabase**：
- 后端部署 Mem0 Server（Python FastAPI）
- Flutter 通过 REST API 调用
- 或直接使用 Supabase pgvector + 自实现逻辑

---

### 推荐 2：Long-Memory-Character-Chat（最适合角色扮演）

**GitHub**: [Caellwyn/long-memory-character-chat](https://github.com/Caellwyn/long-memory-character-chat)

**为什么推荐**：
- 专为角色扮演聊天设计
- 三层记忆架构清晰
- 代码简洁，易于移植

**核心架构**：

```python
# aiagent.py 核心逻辑

class CharacterAgent:
    def __init__(self, character_profile):
        self.short_term = []           # 最近 10 轮对话
        self.scratchpad = ""           # 中期笔记
        self.vector_db = ChromaDB()    # 长期记忆

    def respond(self, user_message):
        # 1. 语义检索长期记忆
        relevant_memories = self.vector_db.search(
            user_message,
            top_k=3
        )

        # 2. 组装 Prompt
        prompt = f"""
        你是 {self.character_profile['name']}，
        性格：{self.character_profile['personality']}

        [长期记忆]
        {relevant_memories}

        [近期笔记]
        {self.scratchpad}

        [最近对话]
        {self.short_term[-10:]}

        用户说：{user_message}
        请以角色身份回复：
        """

        response = llm.generate(prompt)

        # 3. 更新短期记忆
        self.short_term.append((user_message, response))

        # 4. 更新中期笔记（每 5 轮）
        if len(self.short_term) % 5 == 0:
            self.update_scratchpad()

        return response

    def update_scratchpad(self):
        """更新中期笔记，同时快照到长期记忆"""
        new_notes = llm.generate(f"""
            基于最近对话，更新关于用户的笔记：
            当前笔记：{self.scratchpad}
            新对话：{self.short_term[-5:]}

            输出：更新后的笔记（保留重要信息，删除过时信息）
        """)

        # 快照到向量库
        self.vector_db.add(self.scratchpad)
        self.scratchpad = new_notes
```

**适配 Flutter + Supabase**：
- 将 ChromaDB 替换为 Supabase pgvector
- Scratchpad 存入 `pets.evolved_summary` 字段
- 完美契合你现有的表结构

---

### 推荐 3：AI-Memory（最完整的记忆管理）

**GitHub**: [mongodb-partners/ai-memory](https://github.com/mongodb-partners/ai-memory)

**为什么推荐**：
- 完整的记忆生命周期管理（创建、强化、衰减、淘汰）
- 重要性评分系统
- 清晰的 FastAPI 服务架构

**核心机制**：

```python
# 记忆处理流程

class MemoryService:
    async def process_conversation(self, messages):
        for message in messages:
            # 1. 生成向量嵌入
            embedding = await self.embed(message.content)

            # 2. 检索相似记忆
            similar = await self.search_similar(embedding)

            # 3. 决策：强化/合并/新增
            if similar.score > 0.85:
                # 高度相似 → 强化
                await self.reinforce_memory(similar.id)
            elif similar.score > 0.70:
                # 中度相似 → 合并
                merged = await self.merge_memories(
                    similar.content,
                    message.content
                )
                await self.update_memory(similar.id, merged)
            else:
                # 新记忆 → 评估重要性后存储
                importance = await self.assess_importance(message)
                await self.create_memory(message, embedding, importance)

        # 4. 定期衰减 & 淘汰
        await self.decay_and_prune()

    async def assess_importance(self, message):
        """使用 LLM 评估记忆重要性"""
        prompt = f"""
        评估以下信息的重要性（0-1分）：
        "{message.content}"

        评分标准：
        - 用户明确表达的偏好：0.8-1.0
        - 重要事件/日期：0.7-0.9
        - 一般性陈述：0.3-0.5
        - 闲聊/无实质内容：0.1-0.2

        只输出数字：
        """
        return float(await llm.generate(prompt))
```

**适配 Flutter + Supabase**：
- FastAPI 可直接部署，Flutter 调用 REST API
- MongoDB 逻辑可 1:1 映射到 Supabase
- 重要性评分机制直接复用

---

## 五、Petpal 实现建议

### 推荐架构

```
┌─────────────────────────────────────────────────────────┐
│                    Petpal 记忆系统                       │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  Flutter App                                            │
│      │                                                  │
│      ▼                                                  │
│  Supabase                                               │
│  ├── pets.static_profile (JSON)     ← 静态人格画像      │
│  ├── pets.evolved_summary (TEXT)    ← 演化摘要/中期记忆  │
│  ├── memories (pgvector)            ← 长期语义记忆      │
│  └── chat_logs                      ← 对话历史          │
│      │                                                  │
│      ▼                                                  │
│  Edge Function / 外部 API                               │
│  ├── 记忆提取 (从对话中抽取事实)                         │
│  ├── 重要性评分                                         │
│  ├── 递归摘要                                           │
│  └── 相似度检索                                         │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### 你已有的表结构适配

| 现有表/字段 | 用途 | 对应记忆层级 |
|-------------|------|--------------|
| `pets.static_profile` | 宠物性格、偏好 JSON | 静态画像 |
| `pets.evolved_summary` | 演化摘要 | 中期记忆 |
| `pets.knowledge_base` | 知识库 | 长期事实 |
| `memories.content` | 记忆内容 | 长期记忆 |
| `memories.embedding` | 向量嵌入 | 语义检索 |
| `memories.importance` | 重要性评分 | 记忆优先级 |
| `memory_summaries` | 周期摘要 | 递归摘要存储 |
| `chat_logs` | 对话原文 | 短期记忆 |

### 建议实现步骤

1. **Phase 1**：静态画像 + 简单检索
   - 使用 `static_profile` JSON 存储宠物人格
   - 基于 `memories` 表做 Top-K 向量检索

2. **Phase 2**：添加记忆总结
   - 实现对话摘要，存入 `memory_summaries`
   - 定期更新 `evolved_summary`

3. **Phase 3**：完整记忆管理
   - 添加重要性评分
   - 实现衰减和淘汰机制
   - 相似记忆合并

---

## 六、参考资源

### 开源项目
- [Mem0](https://github.com/mem0ai/mem0) - 生产级记忆层
- [Long-Memory-Character-Chat](https://github.com/Caellwyn/long-memory-character-chat) - 角色扮演记忆
- [AI-Memory](https://github.com/mongodb-partners/ai-memory) - 完整记忆服务
- [SimpleMem](https://github.com/aiming-lab/SimpleMem) - 高效记忆压缩
- [MemOS](https://github.com/MemTensor/MemOS) - 记忆操作系统
- [Awesome-Memory-for-Agents](https://github.com/TsinghuaC3I/Awesome-Memory-for-Agents) - 论文集合

### 论文
- [Recursively Summarizing Enables Long-Term Dialogue Memory](https://arxiv.org/abs/2308.15022)
- [Mem0: Building Production-Ready AI Agents with Scalable Long-Term Memory](https://arxiv.org/abs/2504.19413)

### Supabase 相关
- [Supabase AI & Vectors 文档](https://supabase.com/docs/guides/ai)
- [pgvector 扩展文档](https://supabase.com/docs/guides/database/extensions/pgvector)
- [Dart + Supabase Vector 教程](https://dartling.dev/create-your-own-chatgpt-in-dart-with-supabase-vector-and-openai)

---

*调研完成时间: 2026-02-04*
