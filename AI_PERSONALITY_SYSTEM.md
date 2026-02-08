# AI 性格系统 - 完整实现文档

## 概述

这是一个两步式 AI 性格系统，让宠物拥有独特的"灵魂"，并能用自己的性格与主人对话。

### 系统流程

```
第一步：灵魂注入 (Soul Injection)
  上传照片 → AI 视觉分析 → 生成性格档案 → 保存到数据库

第二步：深度对话 (Deep Conversation)
  读取性格档案 → 动态构建 System Prompt → 角色扮演对话
```

---

## 数据库配置

### 1. 执行 SQL 迁移

运行以下 SQL 脚本添加必要字段：

```sql
-- 位置: database_migrations/add_ai_personality_fields.sql

ALTER TABLE pets
ADD COLUMN IF NOT EXISTS ai_personality_summary TEXT,
ADD COLUMN IF NOT EXISTS ai_speaking_style TEXT,
ADD COLUMN IF NOT EXISTS ai_catchphrase TEXT;
```

### 2. 字段说明

| 字段名 | 类型 | 说明 | 示例 |
|--------|------|------|------|
| `ai_personality_summary` | TEXT | MBTI 性格类型 | "ENFP" |
| `ai_speaking_style` | TEXT | 说话风格描述 | "热情活泼，喜欢用可爱的语气说话" |
| `ai_catchphrase` | TEXT | 口头禅 | "喵呜~主人最棒啦！" |

---

## 核心文件

### 1. 性格分析服务
**文件**: `Petpal/Services/PetPersonalityService.swift`

**功能**:
- 调用 Qwen-VL-Max 视觉模型分析宠物照片
- 提取性格特质（MBTI、说话风格、口头禅、性格评分）
- 保存分析结果到 Supabase

**关键方法**:
```swift
static func analyzePetPersonality(
    image: UIImage,
    petId: String,
    petName: String,
    accessToken: String
) async throws -> PersonalityAnalysisResult
```

**返回结果**:
```swift
struct PersonalityAnalysisResult {
    let personality: String         // MBTI 类型
    let speakingStyle: String       // 说话风格
    let catchphrase: String         // 口头禅
    let vibeDescription: String     // 氛围描述
    let traits: PersonalityTraits   // 性格特质评分
}

struct PersonalityTraits {
    let attack: Int   // 攻击力 (1-5)
    let foodie: Int   // 贪吃度 (1-5)
    let energy: Int   // 活力值 (1-5)
    let clingy: Int   // 粘人度 (1-5)
    let smart: Int    // 智商 (1-5)
}
```

---

### 2. 性格诊断报告页面
**文件**: `Petpal/Views/PersonalityReportView.swift`

**功能**:
- 炫酷的性格诊断报告 UI
- 显示 MBTI 类型、性格特质星级评分
- 展示说话风格、口头禅、AI 评语
- 提供"保存档案"和"重测"按钮

**预览效果**:
```
┌────────────────────────────┐
│      ✨ 性格档案           │
│                            │
│      性格类型              │
│        ENFP                │
│                            │
│      性格特质              │
│  🔥 攻击力   ⭐⭐☆☆☆     │
│  🍴 贪吃度   ⭐⭐⭐⭐⭐   │
│  ⚡ 活力值   ⭐⭐⭐⭐☆   │
│  ❤️ 粘人度   ⭐⭐⭐⭐⭐   │
│  🧠 智商     ⭐⭐⭐⭐☆   │
│                            │
│      说话风格              │
│  热情活泼，喜欢用可爱的   │
│  语气说话                  │
│                            │
│      口头禅                │
│  「喵呜~主人最棒啦！」    │
│                            │
│      AI 评语               │
│  Momo 是一只充满活力的... │
│                            │
│  [ ✓ 准确！保存档案 ]     │
│  [ ↻ 不准，重测 ]         │
└────────────────────────────┘
```

---

### 3. 灵魂注入入口页面
**文件**: `Petpal/Views/SoulInjectionView.swift`

**功能**:
- 上传宠物照片
- 触发 AI 分析
- 显示分析进度
- 跳转到诊断报告页面
- 查看已保存的性格档案

**使用方式**:
```swift
NavigationLink {
    SoulInjectionView(pet: selectedPet)
} label: {
    Text("灵魂注入")
}
```

---

### 4. AI 对话服务升级
**文件**: `Petpal/Services/AIService.swift`

**新增方法**:
```swift
func chatWithPet(
    messages: [AIMessage],
    petName: String,
    personality: String?,
    speakingStyle: String?,
    catchphrase: String?,
    onReceive: @escaping (String) -> Void
) async throws -> String
```

**功能**:
- 根据宠物性格档案动态构建 System Prompt
- 让 AI 完全沉浸在宠物角色中
- 保持性格特征一致性

**动态 Prompt 示例**:
```
你现在要扮演一只宠物，名字叫 Momo。

性格类型：ENFP
说话风格：热情活泼，喜欢用可爱的语气说话
口头禅：「喵呜~主人最棒啦！」（请在对话中自然地使用）

重要规则：
1. 你要完全沉浸在宠物的角色中，用第一人称（"我"）说话
2. 保持这个角色的性格特征，说话方式要符合设定
3. 适当使用 emoji 表达情绪（如 😺🐶❤️）
4. 回复要简短自然，像真实的宠物在表达
5. 如果主人问健康问题，要温柔地提醒主人去看医生

现在，开始扮演 Momo 吧！
```

---

## 使用流程

### Step 1: 灵魂注入 (首次使用)

1. 进入 `SoulInjectionView`
2. 点击"选择照片"上传宠物照片
3. 点击"开始分析性格"
4. 等待 AI 分析（调用 Qwen-VL-Max）
5. 查看性格诊断报告
6. 点击"准确！保存档案"保存到数据库

### Step 2: 深度对话

在聊天页面使用更新后的 `chatWithPet` 方法：

```swift
// 示例代码
let response = try await AIService.shared.chatWithPet(
    messages: chatMessages,
    petName: pet.name,
    personality: pet.aiPersonalitySummary,
    speakingStyle: pet.aiSpeakingStyle,
    catchphrase: pet.aiCatchphrase,
    onReceive: { partialResponse in
        // 更新 UI
    }
)
```

---

## API 配置

### Alibaba Cloud DashScope

**API Key**: `sk-2148461d8ce04aae857eda573c371aab`
**视觉模型**: `qwen-vl-max`
**端点**: `https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation`

### Supabase

**Project URL**: `https://rdimpabyudcqemefldgv.supabase.co`
**Anon Key**: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`

---

## 技术亮点

### 1. 跨平台兼容性
使用条件编译确保代码在 iOS 和 macOS 上都能正常工作：
```swift
#if os(iOS)
static func analyzePetPersonality(image: UIImage, ...) { ... }
#endif
```

### 2. 错误处理
完善的错误类型定义：
```swift
enum PersonalityError: LocalizedError {
    case imageConversionFailed
    case invalidResponse
    case apiError(String)
    case jsonParsingFailed
    case databaseUpdateFailed
}
```

### 3. JSON 提取
智能提取 AI 返回的 JSON（支持 Markdown 代码块）：
```swift
private static func extractJSON(from text: String) -> String {
    // 查找 ```json ... ``` 或 { ... }
}
```

### 4. 数据持久化
分析结果自动保存到 Supabase：
```swift
try await savePersonalityToDatabase(
    petId: petId,
    personality: result.personality,
    speakingStyle: result.speakingStyle,
    catchphrase: result.catchphrase,
    accessToken: accessToken
)
```

---

## 下一步优化建议

### 1. 添加更多性格维度
- 社交倾向（Extroversion vs Introversion）
- 情绪稳定性（Emotional Stability）
- 冒险精神（Openness to Experience）

### 2. 记忆系统集成
结合 `memories` 表和 `evolved_summary` 字段：
- 聊天记录分析 → 性格演化
- 定期更新 `evolved_summary`
- 让性格"成长"

### 3. 多模态交互
- 支持语音输入
- 根据语调调整 AI 回复的情绪
- 生成宠物"叫声"音效

### 4. 性格匹配
- 分析主人和宠物的性格契合度
- 推荐相处技巧
- 生成性格兼容性报告

---

## 故障排查

### 问题 1: UIImage not found
**原因**: macOS 不支持 UIImage
**解决**: 已添加 `#if os(iOS)` 条件编译

### 问题 2: Supabase token expired
**原因**: MCP 连接超时
**解决**: 手动执行 SQL 脚本 `database_migrations/add_ai_personality_fields.sql`

### 问题 3: JSON 解析失败
**原因**: AI 返回包含 Markdown 格式
**解决**: 使用 `extractJSON()` 方法智能提取

### 问题 4: 分析结果不准确
**解决**: 点击"不准，重测"重新上传照片

---

## 文件清单

```
Petpal/
├── Services/
│   ├── PetPersonalityService.swift      # 性格分析服务
│   ├── AIService.swift                   # AI 对话服务（已升级）
│   └── ClaudeVisionService.swift         # 视觉服务（已有）
│
├── Views/
│   ├── SoulInjectionView.swift          # 灵魂注入入口页面
│   ├── PersonalityReportView.swift      # 性格诊断报告
│   └── Common/
│       └── SharedComponents.swift       # 共享组件
│
├── Models/
│   └── Pet.swift                         # 宠物模型（已更新）
│
└── database_migrations/
    └── add_ai_personality_fields.sql    # SQL 迁移脚本
```

---

## 总结

你现在拥有了一个完整的 AI 性格系统：

✅ **Step 1: 灵魂注入** - 照片分析 → 性格档案生成
✅ **Step 2: 深度对话** - 动态 Prompt → 角色扮演聊天
✅ **炫酷 UI** - 性格诊断报告页面
✅ **数据持久化** - Supabase 集成
✅ **跨平台兼容** - iOS 优先，macOS 兼容

开始使用 `SoulInjectionView` 为你的宠物注入灵魂吧！🎉
