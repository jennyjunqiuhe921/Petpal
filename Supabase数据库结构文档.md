# Petpal Supabase 数据库结构文档

## 项目信息

| 项目 | 值 |
|------|-----|
| 项目名称 | Pet tuotuo |
| 项目 ID | `rdimpabyudcqemefldgv` |
| 区域 | us-west-2 |
| 数据库版本 | PostgreSQL 17.6.1.063 |
| 状态 | ACTIVE_HEALTHY |

---

## 数据表概览

共 **13 张表**，全部启用了 RLS（行级安全策略）。

| 表名 | 描述 | 数据量 |
|------|------|--------|
| profiles | 用户资料 | 0 |
| pets | 宠物信息 | 0 |
| activities | 活动记录 | 0 |
| weight_logs | 体重记录 | 0 |
| vaccinations | 疫苗记录 | 0 |
| medical_records | 医疗记录 | 0 |
| reminders | 提醒事项 | 0 |
| service_providers | 服务提供商 | **5** |
| orders | 订单 | 0 |
| memories | AI 记忆 | 0 |
| memory_summaries | 记忆摘要 | 0 |
| chat_messages | 聊天消息 | 0 |
| chat_logs | 聊天日志 | 0 |

---

## 表结构详情

### 1. profiles（用户资料）

关联 `auth.users` 表。

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键，关联 auth.users.id |
| username | text | 用户名 |
| avatar_url | text | 头像 URL（可空） |
| created_at | timestamptz | 创建时间，默认 now() |

---

### 2. pets（宠物信息）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键，自动生成 |
| owner_id | uuid | 主人 ID，关联 auth.users.id |
| name | text | 宠物名称 |
| avatar_url | text | 头像 URL（可空） |
| species | text | 物种（可空） |
| breed | text | 品种（可空） |
| static_profile | jsonb | 静态资料（可空） |
| evolved_summary | text | 演化摘要（可空） |
| knowledge_base | text | 知识库（可空） |
| created_at | timestamptz | 创建时间 |

---

### 3. activities（活动记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| pet_id | uuid | 宠物 ID |
| activity_type | text | 活动类型 |
| start_time | timestamptz | 开始时间 |
| end_time | timestamptz | 结束时间（可空） |
| note | text | 备注（可空） |
| data | jsonb | 扩展数据（可空） |
| created_at | timestamptz | 创建时间 |

---

### 4. weight_logs（体重记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| pet_id | uuid | 宠物 ID |
| weight | float8 | 体重 |
| recorded_at | date | 记录日期，默认当天 |
| created_at | timestamptz | 创建时间 |

---

### 5. vaccinations（疫苗记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| pet_id | uuid | 宠物 ID |
| name | text | 疫苗名称 |
| date_administered | date | 接种日期 |
| next_due_date | date | 下次接种日期（可空） |
| vet_clinic | text | 诊所名称（可空） |
| created_at | timestamptz | 创建时间 |

---

### 6. medical_records（医疗记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| pet_id | uuid | 宠物 ID |
| symptom | text | 症状（可空） |
| diagnosis | text | 诊断（可空） |
| treatment | text | 治疗方案（可空） |
| visit_date | date | 就诊日期 |
| created_at | timestamptz | 创建时间 |

---

### 7. reminders（提醒事项）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| pet_id | uuid | 宠物 ID |
| title | text | 提醒标题 |
| due_time | timestamptz | 到期时间 |
| is_completed | boolean | 是否完成，默认 false |
| recurring_rule | text | 重复规则（可空） |
| created_at | timestamptz | 创建时间 |

---

### 8. service_providers（服务提供商）

已有 **5 条** 测试数据。

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| name | text | 服务商名称 |
| avatar_url | text | 头像 URL（可空） |
| service_type | text | 服务类型：walking / feeding / grooming / boarding |
| price | numeric | 价格 |
| rating | numeric | 评分，默认 5.0 |
| tags | text[] | 标签数组 |
| latitude | float8 | 纬度 |
| longitude | float8 | 经度 |
| description | text | 描述（可空） |
| experience | text | 经验（可空） |
| is_active | boolean | 是否激活，默认 true |
| created_at | timestamptz | 创建时间 |
| updated_at | timestamptz | 更新时间 |

---

### 9. orders（订单）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| user_id | uuid | 用户 ID，关联 auth.users.id |
| provider_id | uuid | 服务商 ID，关联 service_providers.id |
| pet_id | uuid | 宠物 ID（可空） |
| service_type | text | 服务类型：walking / feeding / grooming / boarding |
| status | text | 状态：pending / accepted / in_progress / completed / cancelled |
| price | numeric | 价格 |
| start_time | timestamptz | 开始时间（可空） |
| end_time | timestamptz | 结束时间（可空） |
| notes | text | 备注（可空） |
| created_at | timestamptz | 创建时间 |
| updated_at | timestamptz | 更新时间 |

---

### 10. memories（AI 记忆系统）

支持向量嵌入，用于 AI 长期记忆。

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| user_id | uuid | 用户 ID，关联 auth.users.id |
| pet_id | uuid | 宠物 ID（可空） |
| content | text | 记忆内容 |
| memory_type | text | 类型：fact / preference / event / summary |
| embedding | vector | 向量嵌入（可空） |
| importance | float8 | 重要性 0~1，默认 0.5 |
| access_count | int4 | 访问次数，默认 0 |
| created_at | timestamptz | 创建时间 |
| last_accessed_at | timestamptz | 最后访问时间 |
| metadata | jsonb | 元数据 |

---

### 11. memory_summaries（记忆摘要）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| user_id | uuid | 用户 ID，关联 auth.users.id |
| pet_id | uuid | 宠物 ID（可空） |
| summary | text | 摘要内容 |
| period_start | timestamptz | 周期开始时间 |
| period_end | timestamptz | 周期结束时间 |
| memory_count | int4 | 记忆条数 |
| embedding | vector | 向量嵌入（可空） |
| created_at | timestamptz | 创建时间 |

---

### 12. chat_messages（聊天消息）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| user_id | uuid | 用户 ID，关联 auth.users.id |
| pet_id | uuid | 宠物 ID（可空） |
| role | text | 角色：user / assistant / system |
| content | text | 消息内容 |
| processed | boolean | 是否已处理，默认 false |
| created_at | timestamptz | 创建时间 |

---

### 13. chat_logs（聊天日志）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | uuid | 主键 |
| pet_id | uuid | 宠物 ID，关联 pets.id |
| role | text | 角色 |
| content | text | 内容 |
| is_summarized | boolean | 是否已摘要，默认 false |
| created_at | timestamptz | 创建时间 |

---

## 迁移记录

| 版本 | 名称 | 说明 |
|------|------|------|
| 20260109061741 | create_petpal_core_tables | 创建核心表 |
| 20260109061822 | create_rls_policies | 创建 RLS 策略 |
| 20260109061934 | optimize_rls_policies_performance | 优化 RLS 性能 |
| 20260202023635 | create_service_providers_table | 创建服务商表 |
| 20260202023640 | create_orders_table | 创建订单表 |
| 20260202025620 | add_rating_to_service_providers | 服务商添加评分字段 |
| 20260203035231 | create_memories_system | 创建 AI 记忆系统 |
| 20260203035733 | fix_function_search_path | 修复函数搜索路径 |

---

## 表关系图

```
auth.users (Supabase 内置)
    │
    ├── profiles (1:1)
    │
    ├── pets (1:N)
    │   ├── activities
    │   ├── weight_logs
    │   ├── vaccinations
    │   ├── medical_records
    │   ├── reminders
    │   └── chat_logs
    │
    ├── orders (1:N)
    │   └── service_providers (N:1)
    │
    ├── memories (1:N)
    │
    ├── memory_summaries (1:N)
    │
    └── chat_messages (1:N)
```

---

## 功能模块对应

| 功能模块 | 相关表 |
|----------|--------|
| 用户系统 | profiles |
| 宠物管理 | pets |
| 健康记录 | weight_logs, vaccinations, medical_records |
| 活动追踪 | activities |
| 提醒功能 | reminders |
| 上门服务 | service_providers, orders |
| AI 聊天 | chat_messages, chat_logs |
| AI 记忆 | memories, memory_summaries |

---

*文档生成时间: 2026-02-04*
