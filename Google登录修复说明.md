# Google 登录修复说明

**修复日期**: 2026-02-06 晚
**问题**: 真机和模拟器都显示空白页，无法登录

---

## ✅ 已修复的问题

### 根本原因
**Google Sign-In SDK 未正确初始化配置**

虽然 `Info.plist` 中有 `GIDClientID`，但 Google Sign-In SDK **不会自动读取**它。必须在代码中显式调用：
```swift
let config = GIDConfiguration(clientID: clientID)
GIDSignIn.sharedInstance.configuration = config
```

### 修复内容
**文件**: `Petpal/Services/AuthManager.swift` (Line 312-355)

**修改前**：
```swift
func signInWithGoogle() async {
    // 直接调用 signIn() - ❌ 错误！没有配置 clientID
    let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: topController)
    ...
}
```

**修改后**：
```swift
func signInWithGoogle() async {
    // ⭐ 1. 从 Info.plist 读取 Client ID
    guard let clientID = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String else {
        errorMessage = "Google Client ID 未配置"
        return
    }

    // ⭐ 2. 配置 Google Sign-In SDK
    let config = GIDConfiguration(clientID: clientID)
    GIDSignIn.sharedInstance.configuration = config

    print("🔑 Google Client ID: \(clientID)")

    // 3. 调用 Sign-In
    let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: topController)
    print("✅ Google Sign-In 成功")

    // 4. 获取 Token 并登录 Supabase
    ...
}
```

**添加的调试日志**：
```swift
print("🔑 Google Client ID: \(clientID)")
print("🌐 Supabase URL: \(supabase.supabaseURL)")
print("📱 开始 Google Sign-In 流程...")
print("✅ Google Sign-In 成功获取用户信息")
print("🎫 ID Token: \(idToken.prefix(20))...")
print("🔐 开始使用 ID Token 登录 Supabase...")
print("✅ Supabase 认证成功")
```

---

## 🧪 测试步骤

### 1. 在 Xcode 中重新运行
```bash
1. 打开 Xcode
2. 确保选择您的真机（不是模拟器）
3. 点击 Run 按钮（⌘R）或 Product → Run
```

### 2. 测试 Google 登录
```bash
1. App 启动后，点击 "登录页面右下角的 Google 按钮"
2. 应该会弹出 Google 账号选择页面（不再是空白页）
3. 选择您的 Google 账号
4. 授权后自动返回 App
5. 登录成功，跳转到主页
```

### 3. 查看 Xcode 控制台日志
如果仍有问题，请查看控制台输出，应该能看到：
```
🔑 Google Client ID: 516086676644-seb3ce593t5e9ktdnge5p5uqgg310bp6.apps.googleusercontent.com
🌐 Supabase URL: https://rdimpabyudcqemefldgv.supabase.co
📱 开始 Google Sign-In 流程...
✅ Google Sign-In 成功获取用户信息
🎫 ID Token: eyJhbGciOiJSUzI1NiI...
🎫 Access Token: ya29.a0AfH6SMBw7...
🔐 开始使用 ID Token 登录 Supabase...
✅ Supabase 认证成功
✅ Google 登录成功: example@gmail.com
```

---

## 📋 预期结果

### ✅ 成功登录
- 看到 Google 账号选择页面（非空白）
- 选择账号后自动返回 App
- 控制台显示 "✅ Google 登录成功"
- 跳转到主页

### ❌ 如果仍然失败
请提供以下信息：
1. Xcode 控制台的完整日志
2. 错误出现在哪个步骤（哪个 print 之后停止）
3. 截图

---

## 🔍 技术细节

### Google Sign-In SDK 初始化顺序
```
1. 读取 Info.plist 中的 GIDClientID ✅
2. 创建 GIDConfiguration 对象 ✅ (新增)
3. 设置 GIDSignIn.sharedInstance.configuration ✅ (新增)
4. 调用 signIn(withPresenting:) ✅
5. 获取 idToken 和 accessToken ✅
6. 调用 Supabase signInWithIdToken ✅
```

### 为什么之前不工作？
- Google Sign-In SDK 7.0+ 需要显式配置 `GIDConfiguration`
- 旧版本可能会自动读取 Info.plist，但新版不会
- 没有配置时，SDK 不知道使用哪个 Client ID
- 导致认证页面显示空白或报错

---

## 🎯 总结

**问题**: Google Sign-In SDK 配置缺失
**修复**: 添加 `GIDConfiguration` 初始化代码
**文件**: `AuthManager.swift` (Line 318-325)
**状态**: ✅ 已修复，待测试

---

**下一步**: 请在 Xcode 中重新运行 App 到真机，测试 Google 登录功能。
