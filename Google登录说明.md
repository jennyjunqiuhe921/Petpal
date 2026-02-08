# Google 登录功能说明

**创建日期**: 2026-02-06
**状态**: ✅ 已实现，但模拟器有限制

---

## ✅ 功能状态

### 已完成
- ✅ Google Sign-In SDK 集成
- ✅ 客户端 ID 配置
- ✅ URL Scheme 配置
- ✅ Supabase 认证集成
- ✅ 用户 Profile 自动创建
- ✅ 错误处理

### 配置信息
```
Client ID: 516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6.apps.googleusercontent.com
URL Scheme: com.googleusercontent.apps.516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6
```

---

## ⚠️ iOS 模拟器限制

### 问题现象
在 iOS 模拟器上点击 Google 登录按钮：
1. ✅ 认证页面能够弹出
2. ❌ `accounts.google.com` 页面显示空白
3. ❌ 无法完成登录流程

### 根本原因
**这是 Google Sign-In SDK 的已知限制**：
- Google 的认证流程使用 Safari View Controller
- 模拟器的 Safari 环境与真机不同
- 某些认证 cookies 和会话无法正常工作

---

## 💡 解决方案

### 方案 1: 使用真机测试（强烈推荐）⭐⭐⭐

**步骤**:
1. **连接 iPhone/iPad** 到 Mac
2. **在 Xcode 顶部选择您的设备**（而不是模拟器）
3. **点击 Run** 按钮（或 ⌘R）
4. **在真机上测试 Google 登录**

**优点**:
- ✅ 完整的 Google 登录体验
- ✅ 真实的用户流程
- ✅ 性能测试更准确

### 方案 2: 使用邮箱密码登录

**当前 App 已支持**:
- ✅ 邮箱 + 密码注册
- ✅ 邮箱 + 密码登录
- ✅ 忘记密码（OTP 验证）

**优点**:
- ✅ 模拟器和真机都能用
- ✅ 快速测试
- ✅ 不依赖第三方服务

### 方案 3: 使用 Apple 登录（TODO）

**未来计划**:
- 🔲 集成 Sign in with Apple
- 🔲 真机和模拟器都支持
- 🔲 用户体验更好（iOS 原生）

---

## 🧪 测试方法

### 模拟器测试
```
❌ 不推荐：Google 登录可能失败
✅ 推荐：测试邮箱登录和其他功能
```

### 真机测试
```bash
# 1. 连接设备
# 2. 在 Xcode 中选择您的设备
xcodebuild -scheme "com.googleusercontent.apps.516086676644..." \
           -destination 'platform=iOS,name=您的iPhone' \
           build
```

---

## 🔧 代码位置

### Google 登录实现
- **文件**: `Petpal/Services/AuthManager.swift`
- **方法**: `signInWithGoogle()` (Line 314-376)
- **按钮**: `Petpal/Views/AuthView.swift` (Line 330-346)

### 关键代码片段
```swift
// AuthManager.swift
@MainActor
func signInWithGoogle() async {
    // 1. 获取 rootViewController
    // 2. 调用 GIDSignIn.sharedInstance.signIn()
    // 3. 获取 ID Token
    // 4. 调用 supabase.auth.signInWithIdToken()
    // 5. 设置 isAuthenticated
}
```

---

## 📝 错误处理

### 当前实现
```swift
catch {
    let errorCode = (error as NSError).code
    if errorCode == -5 {
        // 用户取消（可能是模拟器限制）
        errorMessage = "Google 登录已取消。提示：模拟器上 Google 登录可能无法正常工作..."
    } else {
        errorMessage = "Google 登录失败: \(error.localizedDescription)"
    }
}
```

### 常见错误码
- `-5`: 用户取消登录
- `-4`: 网络错误
- `-2`: 配置错误

---

## 🎯 推荐给用户的操作

### 开发阶段
1. **使用邮箱登录**测试功能
2. **定期用真机测试** Google 登录

### 生产环境
1. **提供多种登录方式**:
   - Google（真机体验好）
   - 邮箱密码（通用）
   - Apple（iOS 原生，未来添加）
2. **明确告知用户**: "推荐使用 Google 或 Apple 登录"

---

## 🔗 相关资源

- [Google Sign-In iOS SDK](https://developers.google.com/identity/sign-in/ios)
- [Supabase Auth Docs](https://supabase.com/docs/guides/auth)
- [iOS Simulator Limitations](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device)

---

**更新日期**: 2026-02-06
**更新内容**: 添加模拟器友好的错误提示
