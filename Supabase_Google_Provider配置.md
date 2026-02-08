# Supabase Google Provider 配置

**需要配置的信息**：

```
Web Client ID: YOUR_GOOGLE_WEB_CLIENT_ID.apps.googleusercontent.com
Client Secret: YOUR_GOOGLE_CLIENT_SECRET
```

---

## 配置步骤

### 1. 登录 Supabase Dashboard
访问：https://supabase.com/dashboard/project/rdimpabyudcqemefldgv

### 2. 进入 Authentication 设置
点击左侧菜单：**Authentication** → **Providers**

### 3. 找到 Google Provider
在 Providers 列表中找到 **Google**

### 4. 启用并配置
- 开关设置为 **Enabled**（启用）
- **Client ID (for OAuth)**：`YOUR_GOOGLE_WEB_CLIENT_ID.apps.googleusercontent.com`
- **Client Secret (for OAuth)**：`YOUR_GOOGLE_CLIENT_SECRET`

### 5. 保存配置
点击 **Save** 按钮

---

## 验证配置

配置保存后，Supabase 会自动处理 Google OAuth 的回调。

**Authorized redirect URI**（自动配置）：
```
https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback
```

这个 URI 应该已经在您的 Google Cloud Console Web Client ID 中配置了。

---

**配置完成后，请告诉我，我会继续下一步！**
