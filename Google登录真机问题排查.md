# Google 登录真机问题排查与修复

**问题**: 真机上点击 Google 登录后，显示空白页面，无法继续
**日期**: 2026-02-06

---

## 🔍 问题分析

根据您的描述，真机和模拟器都出现空白页，这说明**不是模拟器限制**，而是 **Google OAuth 配置问题**。

---

## ✅ 排查清单

### 1. 检查 Supabase 的 Google Provider 配置 ⭐ 最可能的问题

**步骤**：
1. 登录 [Supabase Dashboard](https://supabase.com/dashboard)
2. 选择项目：`rdimpabyudcqemefldgv`
3. 进入 **Authentication** → **Providers**
4. 找到 **Google** 提供商

**需要检查**：
- [ ] Google Provider 是否已**启用**（Enabled）
- [ ] **Client ID** 是否填写：`516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6.apps.googleusercontent.com`
- [ ] **Client Secret** 是否填写（从 Google Cloud Console 获取）
- [ ] **Authorized redirect URIs** 是否包含：
  ```
  https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
  ```

**如果未配置**：
→ 这就是问题所在！Google 登录需要 Supabase 作为 OAuth 中间层。

---

### 2. 检查 Google Cloud Console 配置

**步骤**：
1. 登录 [Google Cloud Console](https://console.cloud.google.com/)
2. 选择项目（Client ID 对应的项目）
3. 进入 **APIs & Services** → **Credentials**
4. 找到 OAuth 2.0 客户端 ID：`516086676644...`

**需要检查**：
- [ ] **应用类型** 是否为 **iOS**（不是 Web）
- [ ] **Bundle ID** 是否正确：`com.quq.Petpal`（或您的实际 Bundle ID）
- [ ] **Authorized redirect URIs** 是否包含（如果是 Web 客户端）：
  ```
  https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
  ```

**注意**：
- iOS 客户端 ID 不需要配置重定向 URI（系统自动处理）
- 如果用了 Web 客户端 ID，则需要配置重定向 URI

---

### 3. 检查客户端 ID 类型

**当前使用的 Client ID**：
```
516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6.apps.googleusercontent.com
```

**问题**：
- 如果这是 **Web 客户端 ID**，需要配合 Supabase 使用
- 如果这是 **iOS 客户端 ID**，Supabase 的 Google Provider 需要使用对应的 Web 客户端 ID

**最佳实践**：
```
Google Cloud Console 需要创建两个客户端 ID：
1. iOS 客户端 ID - 用于 App 代码（Info.plist）
2. Web 客户端 ID - 用于 Supabase 配置（Google Provider）
```

---

## 🛠️ 修复方案

### 方案 A：配置 Supabase Google Provider（推荐）⭐

如果 Supabase 的 Google Provider 未启用，按以下步骤操作：

#### 步骤 1：在 Google Cloud Console 获取凭据
1. 进入 [Google Cloud Console](https://console.cloud.google.com/)
2. 选择项目，进入 **APIs & Services** → **Credentials**
3. **如果已有 Web 客户端 ID**：
   - 复制 **Client ID** 和 **Client Secret**
4. **如果只有 iOS 客户端 ID**：
   - 点击 **Create Credentials** → **OAuth 2.0 Client ID**
   - 应用类型选择 **Web application**
   - 名称：`Petpal Web (for Supabase)`
   - Authorized redirect URIs 添加：
     ```
     https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
     ```
   - 创建后复制 **Client ID** 和 **Client Secret**

#### 步骤 2：在 Supabase 配置 Google Provider
1. 登录 [Supabase Dashboard](https://supabase.com/dashboard)
2. 选择项目 → **Authentication** → **Providers**
3. 启用 **Google**
4. 填写配置：
   ```
   Client ID (for OAuth):     [Web 客户端 ID]
   Client Secret (for OAuth): [Web 客户端 Secret]
   ```
5. 点击 **Save**

#### 步骤 3：更新 Google Cloud Console 的重定向 URI
1. 在 Google Cloud Console 的 Web 客户端设置中
2. 确保 **Authorized redirect URIs** 包含：
   ```
   https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
   ```

#### 步骤 4：测试
1. 在 Xcode 中重新运行 App（真机或模拟器）
2. 点击 Google 登录按钮
3. 应该可以正常显示 Google 账号选择页面
4. 选择账号后自动返回 App 并登录

---

### 方案 B：使用纯客户端 Google Sign-In（不推荐）

如果不想配置 Supabase，可以修改代码仅使用 Google Sign-In SDK，不通过 Supabase：

```swift
// 不推荐，因为会失去 Supabase 的会话管理
let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: topController)
// 直接使用 Google 用户信息，不调用 supabase.auth.signInWithIdToken()
```

**缺点**：
- 失去统一的认证管理
- 无法与其他登录方式（邮箱、Apple）共享会话
- 需要单独管理用户状态

---

## 📝 诊断日志

在修复前，可以添加更多日志来诊断问题：

```swift
// AuthManager.swift - signInWithGoogle() 方法中添加
print("🔑 Google Client ID: \(GIDSignIn.sharedInstance.configuration?.clientID ?? "未设置")")
print("🌐 Supabase URL: \(supabase.supabaseURL)")

// 在调用 signInWithIdToken 之前
print("🎫 ID Token: \(idToken.prefix(20))...")
print("🎫 Access Token: \(accessToken.prefix(20))...")
```

---

## 🎯 最可能的原因

根据经验，**90% 的情况是 Supabase 的 Google Provider 未配置**。

**验证方法**：
```bash
# 查看 Supabase Auth 配置
curl https://rdimpabyudcqemefldgv.supabase.co/auth/v1/settings
```

如果返回的 JSON 中 `external.google.enabled: false`，说明未启用。

---

## 📞 需要帮助？

如果您完成以上步骤后仍有问题，请提供：
1. Supabase Dashboard → Authentication → Providers 的截图
2. Google Cloud Console → Credentials 的截图（隐藏 Secret）
3. Xcode 控制台的完整错误日志

---

**下一步**：请先检查 Supabase 的 Google Provider 是否启用并正确配置。这是最常见的问题。
