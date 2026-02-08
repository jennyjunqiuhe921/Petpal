# Google 登录 Client ID 问题诊断与修复

**问题**: Google 登录页面显示空白
**原因**: Client ID 配置可能不正确或与 Bundle ID 不匹配

---

## 🔍 当前配置情况

### App 配置
```
Bundle ID: com.tuotuo.Petpal
Info.plist 中的 Client ID: 516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6
URL Scheme: com.googleusercontent.apps.516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6
```

### 可能的问题
1. **Client ID 类型不对** - 使用了 Web 客户端 ID 而不是 iOS 客户端 ID
2. **Bundle ID 不匹配** - Google Cloud Console 中注册的 Bundle ID 与实际不符
3. **OAuth 同意屏幕未配置** - Google Cloud Console 项目设置不完整

---

## 🛠️ 解决方案

### 方案 A：重新创建正确的 iOS 客户端 ID ⭐ 推荐

#### 步骤 1：登录 Google Cloud Console
1. 访问 [Google Cloud Console](https://console.cloud.google.com/)
2. 登录您的 Google 账号
3. 选择项目（或创建新项目）

#### 步骤 2：启用 Google Sign-In API
1. 进入 **APIs & Services** → **Library**
2. 搜索 "Google Sign-In API" 或 "Google+ API"
3. 点击 **Enable**（如果未启用）

#### 步骤 3：配置 OAuth 同意屏幕
1. 进入 **APIs & Services** → **OAuth consent screen**
2. 选择 **External**（外部用户）
3. 填写必填信息：
   ```
   App name: Petpal
   User support email: 您的邮箱
   Developer contact information: 您的邮箱
   ```
4. 点击 **Save and Continue**
5. Scopes 页面：点击 **Save and Continue**（使用默认）
6. Test users 页面：添加您的测试邮箱（可选）
7. 点击 **Back to Dashboard**

#### 步骤 4：创建 iOS 客户端 ID
1. 进入 **APIs & Services** → **Credentials**
2. 点击 **+ CREATE CREDENTIALS** → **OAuth 2.0 Client ID**
3. 应用类型：选择 **iOS**
4. 填写信息：
   ```
   Name: Petpal iOS
   Bundle ID: com.tuotuo.Petpal
   App Store ID: (留空，如果还未上架)
   ```
5. 点击 **Create**
6. 📝 **复制生成的 Client ID**（格式：`XXXXXX-XXXXXXXX.apps.googleusercontent.com`）

#### 步骤 5：创建 Web 客户端 ID（用于 Supabase）
1. 继续在 **Credentials** 页面
2. 点击 **+ CREATE CREDENTIALS** → **OAuth 2.0 Client ID**
3. 应用类型：选择 **Web application**
4. 填写信息：
   ```
   Name: Petpal Web (for Supabase)
   Authorized redirect URIs: https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
   ```
5. 点击 **Create**
6. 📝 **复制 Client ID 和 Client Secret**

#### 步骤 6：更新 Info.plist
打开 `Petpal/Info.plist`，更新为新的 **iOS Client ID**：
```xml
<key>GIDClientID</key>
<string>您的新iOS客户端ID.apps.googleusercontent.com</string>
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.您的新iOS客户端ID</string>
        </array>
    </dict>
</array>
```

**⚠️ 重要**：URL Scheme 需要去掉 `.apps.googleusercontent.com` 后缀！
```
Client ID: 123456-abc.apps.googleusercontent.com
URL Scheme: com.googleusercontent.apps.123456-abc
```

#### 步骤 7：配置 Supabase Google Provider
1. 登录 [Supabase Dashboard](https://supabase.com/dashboard)
2. 选择项目 → **Authentication** → **Providers**
3. 启用 **Google**
4. 填写 **Web Client ID** 和 **Client Secret**（步骤 5 创建的）
5. 点击 **Save**

#### 步骤 8：测试
1. 在 Xcode 中 Clean Build Folder（⇧⌘K）
2. 重新运行到真机
3. 点击 Google 登录
4. 应该可以正常显示账号选择页面

---

### 方案 B：验证现有 Client ID 是否正确配置

如果您确认 Client ID 是正确的 iOS 类型，检查以下内容：

#### 1. 验证 Bundle ID
在 Google Cloud Console 中：
```
Credentials → 您的 iOS Client ID → 查看 Bundle ID 是否为：
com.tuotuo.Petpal
```

#### 2. 验证 OAuth 同意屏幕
```
OAuth consent screen → 确保状态不是 "Testing" 且已发布
或者，如果是 "Testing" 状态，确保您的测试账号在测试用户列表中
```

#### 3. 检查 API 状态
```
APIs & Services → Library → 确保 Google Sign-In API 已启用
```

---

## 🧪 快速测试方法

### 使用 OAuth Playground 测试
1. 访问 https://developers.google.com/oauthplayground/
2. 使用您的 Client ID 测试授权流程
3. 如果 OAuth Playground 也失败，说明是 Google Cloud Console 配置问题

---

## 📝 常见错误及解决方案

### 错误 1: "Access blocked: This app's request is invalid"
**原因**: OAuth 同意屏幕未配置或状态异常
**解决**: 重新配置 OAuth consent screen

### 错误 2: "Error 400: redirect_uri_mismatch"
**原因**: Supabase 回调 URL 未添加到授权重定向 URI
**解决**: 在 Web Client ID 中添加 `https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback`

### 错误 3: 空白页面（当前问题）
**原因**:
- iOS Client ID 未正确注册
- Bundle ID 不匹配
- Client ID 类型错误（用了 Web ID）

**解决**: 按照方案 A 重新创建正确的 iOS Client ID

---

## 🎯 检查清单

完成后，请确认：
- [ ] Google Cloud Console 中创建了 **iOS 客户端 ID**
- [ ] iOS Client ID 的 Bundle ID 是 `com.tuotuo.Petpal`
- [ ] Google Cloud Console 中创建了 **Web 客户端 ID**
- [ ] Web Client ID 的重定向 URI 包含 Supabase 回调地址
- [ ] OAuth 同意屏幕已配置
- [ ] Info.plist 中使用的是 **iOS Client ID**
- [ ] URL Scheme 格式正确（去掉 .apps.googleusercontent.com）
- [ ] Supabase Google Provider 配置了 **Web Client ID**

---

## 💡 理解 Client ID 的两种用途

```
iOS Client ID:
- 用途: App 代码中使用（Info.plist）
- 格式: XXXXXX-XXXXXXXX.apps.googleusercontent.com
- Bundle ID: 必须匹配 App 的 Bundle ID

Web Client ID:
- 用途: Supabase 后端使用（Google Provider 配置）
- 格式: XXXXXX-XXXXXXXX.apps.googleusercontent.com
- 重定向 URI: 必须包含 Supabase 回调地址
```

**为什么需要两个**：
- iOS Client ID: 让 Google 知道是哪个 iOS App 在请求登录
- Web Client ID: 让 Supabase 能够验证 Google 返回的 Token

---

**下一步**: 请按照上述步骤在 Google Cloud Console 中检查/创建正确的 Client ID，然后更新 Info.plist。
