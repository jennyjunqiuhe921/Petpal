# Google 登录完整排查清单

**问题**: 点击 Google 登录后，accounts.google.com 页面空白

---

## 🔍 问题分析

空白页通常是 **OAuth 同意屏幕配置问题**，而不是 Client ID 问题。

---

## ✅ 完整检查清单

### 1. OAuth 同意屏幕配置 ⭐ 最关键

#### 步骤：
1. 登录 [Google Cloud Console](https://console.cloud.google.com/)
2. 进入 **APIs & Services** → **OAuth consent screen**

#### 检查项：

**A. 发布状态**
- [ ] 状态是否为 **"Testing"**？
- [ ] 如果是 Testing，您的 Google 账号是否在 **Test users** 列表中？

**⚠️ 重要**：
- 如果状态是 "Testing" 且您的账号不在测试用户列表中，会显示空白页
- **解决方案**：添加您的 Google 账号到测试用户列表

**B. 必填信息是否完整**
- [ ] App name: 已填写（例如 "Petpal"）
- [ ] User support email: 已选择
- [ ] Developer contact information: 已填写
- [ ] App logo: 可选，但建议上传

**C. 域名验证**
- [ ] 如果要求域名验证，是否已通过？
- [ ] 如果未验证，尝试选择 "External" 类型

---

### 2. iOS Client ID 配置

#### 步骤：
1. 进入 **APIs & Services** → **Credentials**
2. 找到 iOS Client ID：`516086676644-37l361m355k2cleh1hnruegsjt1lcto1`
3. 点击查看详情

#### 检查项：
- [ ] Application type: **iOS**（不是 Web）
- [ ] Name: 任意（例如 "Petpal iOS"）
- [ ] Bundle ID: **com.tuotuo.Petpal**（必须完全匹配）
- [ ] App Store ID: 留空（如果还未上架）

---

### 3. API 启用状态

#### 步骤：
1. 进入 **APIs & Services** → **Library**
2. 搜索并检查以下 API

#### 检查项：
- [ ] **Google+ API** 或 **People API**: 已启用
- [ ] **Google Sign-In API**: 已启用（如果列表中有）

**如果未启用**：
- 点击 API 名称
- 点击 **Enable** 按钮

---

### 4. Web Client ID 配置（用于 Supabase）

#### 步骤：
1. 在 **Credentials** 页面找到 Web Client ID：`516086676644-dr26e0j6egblfkbdgailr6ameptasivq`

#### 检查项：
- [ ] Application type: **Web application**
- [ ] Authorized redirect URIs 包含：
  ```
  https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
  ```

---

### 5. 项目配额和限制

#### 检查项：
- [ ] 项目是否处于免费试用期？
- [ ] 是否有任何配额限制警告？
- [ ] Billing（账单）是否正常？

---

## 🛠️ 常见问题修复

### 问题 1: 空白页（当前问题）

**原因**：OAuth 同意屏幕配置不完整或状态异常

**解决方案**：
1. 进入 **OAuth consent screen**
2. 检查状态：
   - 如果是 **"Testing"**，点击 **"ADD USERS"** 添加您的 Google 账号
   - 如果是 **"In production"**，检查是否有警告信息
3. 确保所有必填项都已完成
4. 点击 **"PUBLISH APP"** 将状态改为 "In production"（如果可以）

---

### 问题 2: "Access blocked: This app's request is invalid"

**原因**：OAuth 同意屏幕未正确配置

**解决方案**：
1. 重新配置 OAuth consent screen
2. 确保 App name、User support email 等字段已填写
3. 保存后等待几分钟生效

---

### 问题 3: "Error 400: redirect_uri_mismatch"

**原因**：重定向 URI 不匹配

**解决方案**：
1. 检查 Web Client ID 的 Authorized redirect URIs
2. 确保包含 Supabase 回调地址
3. 注意：iOS Client ID **不需要**配置 redirect URIs

---

## 🎯 最可能的解决方案

根据您的情况，**最可能的问题是 OAuth 同意屏幕处于 Testing 状态，但您的账号不在测试用户列表中**。

### 快速修复步骤：

1. **进入 OAuth consent screen**
   ```
   Google Cloud Console → APIs & Services → OAuth consent screen
   ```

2. **添加测试用户**
   - 找到 "Test users" 部分
   - 点击 **"+ ADD USERS"**
   - 输入您的 Google 账号邮箱（要用来登录 App 的那个）
   - 点击 **"SAVE"**

3. **或者发布应用**
   - 如果不想限制测试用户，点击 **"PUBLISH APP"**
   - 将状态从 "Testing" 改为 "In production"
   - 注意：发布后 Google 可能需要审核（如果应用请求敏感权限）

4. **等待生效**
   - 配置修改后，等待 1-2 分钟
   - 重新在 App 中测试 Google 登录

---

## 📱 测试步骤

完成上述检查后：

1. **在 Xcode 中重新运行 App**
2. **点击 Google 登录按钮**
3. **预期结果**：
   - ✅ 显示 Google 账号选择页面（不再是空白）
   - ✅ 可以选择账号
   - ✅ 授权后返回 App

4. **如果仍然失败，查看 Xcode 控制台**：
   - 现在会显示详细的错误信息
   - 包括 Error Code、Domain、User Info
   - **把错误信息告诉我**

---

## 📊 配置验证工具

### 使用 OAuth 2.0 Playground 测试
1. 访问 https://developers.google.com/oauthplayground/
2. 点击右上角设置图标
3. 勾选 "Use your own OAuth credentials"
4. 输入您的 Client ID 和 Secret
5. 测试授权流程

如果 Playground 也失败，说明是 Google Cloud Console 配置问题，而不是 App 代码问题。

---

## 🔗 相关文档

- [OAuth 同意屏幕配置指南](https://support.google.com/cloud/answer/10311615)
- [Google Sign-In iOS 集成指南](https://developers.google.com/identity/sign-in/ios/start-integrating)
- [OAuth 2.0 错误码说明](https://developers.google.com/identity/protocols/oauth2/web-server#handlingresponse)

---

**下一步**：请按照上述清单检查 Google Cloud Console 配置，特别是 OAuth 同意屏幕的测试用户设置。
