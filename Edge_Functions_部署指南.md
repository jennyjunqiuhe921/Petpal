# Edge Functions 部署指南

**创建日期**: 2026-02-06
**用途**: 部署读心术和性格分析 Edge Functions

---

## 📋 功能清单

### ✅ 已创建的 Edge Functions

| Function | 功能 | 文件路径 | 状态 |
|----------|------|---------|------|
| `analyze-pet-mind` | 读心术 | `supabase/functions/analyze-pet-mind/index.ts` | 📝 待部署 |
| `analyze-pet-personality` | 性格分析 | `supabase/functions/analyze-pet-personality/index.ts` | 📝 待部署 |
| `chat-with-pet` | 宠物聊天 | `supabase/functions/chat-with-pet/index.ts` | ✅ 已部署 |
| `evolve-persona` | 记忆进化 | `supabase/functions/evolve-persona/index.ts` | ✅ 已部署 |
| `generate-pet-art` | 艺术照生成 | `supabase/functions/generate-pet-art/index.ts` | ✅ 已部署 |

### ✅ 已创建的 Flutter 文件

| 文件 | 功能 | 状态 |
|------|------|------|
| `lib/services/vision_service.dart` | 视觉分析服务 | ✅ 已创建 |
| `lib/screens/mind_reader_page.dart` | 读心术页面 | ✅ 已创建 |
| `lib/screens/personality_analysis_page.dart` | 性格分析页面 | ✅ 已创建 |

---

## 🚀 部署步骤

### 步骤 1: 配置 Supabase 环境变量 ⚠️ **必须先完成**

新的 Edge Functions 需要 `DASHSCOPE_API_KEY` 环境变量才能工作。

#### 方法 A: 通过 Supabase Dashboard（推荐）

1. 访问 Supabase Dashboard：
   ```
   https://supabase.com/dashboard/project/rdimpabyudcqemefldgv
   ```

2. 导航到：**Settings** → **Edge Functions** → **Secrets**
   （或者 **Project Settings** → **Edge Functions** → **Manage secrets**）

3. 点击 **Add Secret** 或 **New Secret**

4. 配置：
   ```
   Name:  DASHSCOPE_API_KEY
   Value: sk-2148461d8ce04aae857eda573c371aab
   ```

5. 点击 **Save** 保存

#### 方法 B: 通过 Supabase CLI

```bash
# 登录 Supabase（如果还没登录）
supabase login

# 设置环境变量
supabase secrets set DASHSCOPE_API_KEY=sk-2148461d8ce04aae857eda573c371aab --project-ref rdimpabyudcqemefldgv

# 验证设置
supabase secrets list --project-ref rdimpabyudcqemefldgv
```

#### 验证环境变量

配置完成后，在 Dashboard 的 Secrets 页面应该能看到：
- ✅ `DASHSCOPE_API_KEY` (已设置)
- ✅ `SUPABASE_URL` (自动配置)
- ✅ `SUPABASE_SERVICE_ROLE_KEY` (自动配置)

---

### 步骤 2: 部署 Edge Functions

#### 方法 A: 使用 Supabase CLI（推荐）

```bash
# 进入项目根目录
cd /Users/quq/Desktop/Petpal

# 部署读心术 Edge Function
supabase functions deploy analyze-pet-mind --project-ref rdimpabyudcqemefldgv

# 部署性格分析 Edge Function
supabase functions deploy analyze-pet-personality --project-ref rdimpabyudcqemefldgv
```

#### 方法 B: 批量部署所有 Edge Functions

```bash
# 部署所有 Edge Functions
supabase functions deploy --project-ref rdimpabyudcqemefldgv
```

#### 部署成功标志

看到以下输出说明部署成功：
```
Deploying function analyze-pet-mind...
Function deployed successfully!
Function URL: https://rdimpabyudcqemefldgv.supabase.co/functions/v1/analyze-pet-mind
```

---

### 步骤 3: 测试 Edge Functions

#### 测试读心术 API

```bash
# 准备测试图片（base64 编码）
IMAGE_BASE64="data:image/jpeg;base64,/9j/4AAQ..." # 你的实际图片 base64

# 调用 Edge Function
curl -X POST \
  'https://rdimpabyudcqemefldgv.supabase.co/functions/v1/analyze-pet-mind' \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "pet_name": "Momo",
    "species": "猫",
    "image_base64": "'$IMAGE_BASE64'"
  }'
```

**预期响应**:
```json
{
  "thought": "喵呜~这个角度拍得本喵像胖橘...",
  "success": true
}
```

#### 测试性格分析 API

```bash
curl -X POST \
  'https://rdimpabyudcqemefldgv.supabase.co/functions/v1/analyze-pet-personality' \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "pet_id": "uuid-here",
    "pet_name": "Momo",
    "species": "猫",
    "image_base64": "'$IMAGE_BASE64'"
  }'
```

**预期响应**:
```json
{
  "personality": "ENFP - 活泼的探险家",
  "speaking_style": {
    "tone": "活泼可爱",
    "self_reference": "本喵",
    "catchphrase": "喵呜~"
  },
  "traits": {
    "attack": 3,
    "foodie": 4,
    "energy": 5,
    "clingy": 4,
    "smart": 4
  },
  "vibe_description": "精力充沛...",
  "success": true
}
```

---

### 步骤 4: Flutter 集成测试

#### 安装依赖（如果需要）

```bash
cd flutter_petpal
flutter pub get
```

#### 使用示例

##### 读心术

```dart
import 'package:flutter/material.dart';
import 'screens/mind_reader_page.dart';

// 导航到读心术页面
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => MindReaderPage(
      petId: 'your-pet-uuid',
      petName: 'Momo',
      species: '猫',
    ),
  ),
);
```

##### 性格分析

```dart
import 'package:flutter/material.dart';
import 'screens/personality_analysis_page.dart';

// 导航到性格分析页面
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => PersonalityAnalysisPage(
      petId: 'your-pet-uuid',
      petName: 'Momo',
      species: '猫',
    ),
  ),
);
```

##### 直接调用 Service（不使用 UI）

```dart
import 'package:flutter/foundation.dart';
import 'services/vision_service.dart';
import 'dart:io';

// 读心术
try {
  final thought = await VisionService.analyzeMind(
    petId: 'uuid',
    imageFile: File('/path/to/image.jpg'),
    petName: 'Momo',
    species: '猫',
  );
  print('宠物内心想法: $thought');
} catch (e) {
  print('读心术失败: $e');
}

// 性格分析
try {
  final result = await VisionService.analyzePersonality(
    petId: 'uuid',
    imageFile: File('/path/to/image.jpg'),
    petName: 'Momo',
    species: '猫',
  );
  print('性格类型: ${result.personality}');
  print('口头禅: ${result.speakingStyle.catchphrase}');
} catch (e) {
  print('性格分析失败: $e');
}
```

---

## 🔍 故障排查

### 问题 1: "DASHSCOPE_API_KEY 未设置" 错误

**症状**:
```json
{
  "success": false,
  "error": "服务器配置错误：DASHSCOPE_API_KEY 未设置"
}
```

**解决方案**:
1. 检查 Supabase Dashboard → Edge Functions → Secrets
2. 确认 `DASHSCOPE_API_KEY` 已设置
3. 重新部署 Edge Function（环境变量更新后需要重新部署）

---

### 问题 2: "DashScope API 调用失败" 错误

**症状**:
```json
{
  "success": false,
  "error": "DashScope API 调用失败: 401 - ..."
}
```

**解决方案**:
1. 验证 API Key 是否有效：
   ```bash
   curl -X POST 'https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation' \
     -H "Authorization: Bearer sk-2148461d8ce04aae857eda573c371aab" \
     -H "Content-Type: application/json" \
     -d '{"model":"qwen-vl-max","input":{"messages":[{"role":"user","content":[{"text":"测试"}]}]}}'
   ```

2. 检查 DashScope 控制台是否有权限问题或欠费

---

### 问题 3: Flutter 编译错误 "image_picker not found"

**症状**:
```
Error: Method not found: 'ImagePicker'.
```

**解决方案**:
```bash
cd flutter_petpal
flutter pub add image_picker
flutter pub get
```

---

### 问题 4: 图片过大导致超时

**症状**:
```json
{
  "success": false,
  "error": "Request timeout"
}
```

**解决方案**:

在 Flutter 代码中使用 `ImagePicker` 时添加图片压缩：
```dart
final result = await picker.pickImage(
  source: ImageSource.gallery,
  maxWidth: 1024,    // 限制宽度
  maxHeight: 1024,   // 限制高度
  imageQuality: 85,  // 压缩质量
);
```

---

## 📊 监控和日志

### 查看 Edge Function 日志

#### 方法 A: Supabase Dashboard

1. 访问：https://supabase.com/dashboard/project/rdimpabyudcqemefldgv
2. 导航到：**Edge Functions** → 选择函数 → **Logs**
3. 可以看到实时日志和错误信息

#### 方法 B: Supabase CLI

```bash
# 查看实时日志
supabase functions logs analyze-pet-mind --project-ref rdimpabyudcqemefldgv

# 查看性格分析日志
supabase functions logs analyze-pet-personality --project-ref rdimpabyudcqemefldgv
```

### 常见日志示例

**成功调用**:
```
✅ 宠物 uuid 性格档案已更新
```

**DashScope API 错误**:
```
DashScope API 调用失败: 401 - Invalid API Key
```

**参数错误**:
```
缺少参数: image_base64
```

---

## 🔄 更新 Edge Functions

如果修改了 Edge Function 代码，需要重新部署：

```bash
# 重新部署单个函数
supabase functions deploy analyze-pet-mind --project-ref rdimpabyudcqemefldgv

# 或批量重新部署
supabase functions deploy --project-ref rdimpabyudcqemefldgv
```

---

## ✅ 部署完成检查清单

部署完成后，确认以下项目：

### 环境变量
- [ ] Supabase Dashboard 中已配置 `DASHSCOPE_API_KEY`
- [ ] 环境变量值正确（可通过 secrets list 验证）

### Edge Functions
- [ ] `analyze-pet-mind` 部署成功
- [ ] `analyze-pet-personality` 部署成功
- [ ] 通过 curl 测试返回正常响应

### Flutter 代码
- [ ] `vision_service.dart` 已创建
- [ ] `mind_reader_page.dart` 已创建
- [ ] `personality_analysis_page.dart` 已创建
- [ ] `flutter pub get` 运行成功
- [ ] 在 Flutter App 中能正常调用

### iOS 集成（可选）
- [ ] 可以考虑在 iOS PetHomeView 等页面调用新的 Edge Functions
- [ ] 替换原来禁用的功能

---

## 🎯 下一步

部署完成后，你可以：

1. **在 Flutter App 中集成**：
   - 在主页面添加"读心术"和"性格分析"入口
   - 导航到对应的页面

2. **在 iOS App 中恢复功能**（可选）：
   - 修改 `MindReaderView.swift`，调用新的 Edge Function
   - 修改 `SoulInjectionView.swift`，调用新的 Edge Function

3. **测试用户体验**：
   - 拍照测试读心术功能
   - 上传照片测试性格分析
   - 验证结果是否符合预期

4. **性能优化**（如果需要）：
   - 添加图片缓存
   - 实现结果缓存（避免重复分析同一张照片）
   - 添加加载动画和进度提示

---

## 📞 支持

如果遇到问题：
1. 查看本文档的"故障排查"章节
2. 查看 Supabase Edge Function 日志
3. 查看 DashScope 控制台的使用情况和错误信息

---

**部署愉快！🚀**
