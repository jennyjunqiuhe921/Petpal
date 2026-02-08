# Google 登录最终验证清单

**当前状态**: 页面仍然空白，没有错误信息

---

## 🔍 必须逐一验证的配置

### ✅ 第 1 步：验证 iOS Client ID 的 Bundle ID

1. **访问 Google Cloud Console**：
   https://console.cloud.google.com/

2. **进入 Clients 页面**：
   左侧菜单 → **Clients**

3. **找到 "Petpal iOS" 并点击**
   - Client ID：`516086676644-37l361m355k2cleh1hnruegsjt1lcto1`

4. **检查 Bundle ID**：
   - **必须**完全匹配：`com.tuotuo.Petpal`
   - **注意大小写**：T 和 P 必须大写
   - **不能有空格或其他字符**

**如果不匹配**：
- 点击编辑（铅笔图标）
- 修改 Bundle ID 为：`com.tuotuo.Petpal`
- 保存

---

### ✅ 第 2 步：确认已添加测试用户

1. **进入 Audience 页面**：
   左侧菜单 → **Audience**

2. **查看"测试用户"部分**：
   - 应该显示：**"1 个用户"** 或更多
   - **不能是**："0 个用户"

3. **如果是 0 个用户**：
   - 点击 **"+ 添加用户"** 按钮
   - 输入您的 Google 账号邮箱（要用来登录 App 的）
   - 例如：`jennyjunqiuhe921@gmail.com`
   - 点击"添加"或"保存"
   - 确认显示变为 "1 个用户"

4. **截图**：
   - 请截图"测试用户"部分，确认显示 "1 个用户"

---

### ✅ 第 3 步：验证 Supabase 配置

1. **访问 Supabase Dashboard**：
   https://supabase.com/dashboard/project/rdimpabyudcqemefldgv

2. **进入 Authentication → Providers**

3. **检查 Google Provider**：
   - Enable Sign in with Google：**已启用**（绿色开关）
   - Client IDs：`YOUR_GOOGLE_WEB_CLIENT_ID.apps.googleusercontent.com`
   - Client Secret：`YOUR_GOOGLE_CLIENT_SECRET`

4. **如果不对，点击 Save 重新保存**

---

### ✅ 第 4 步：验证 Web Client ID 的重定向 URI

1. **回到 Google Cloud Console → Clients**

2. **找到 "Petpal Web (适用于 Supabase)" 并点击**

3. **检查 "已获授权的重定向 URI"**：
   - 必须包含：`https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback`

4. **如果没有，点击编辑添加**：
   - 点击 "+ 添加 URI"
   - 输入：`https://rdimpabyudcqemefldgv.supabase.co/auth/v1/callback`
   - 保存

---

### ✅ 第 5 步：清理并重新测试

完成上述所有检查后：

1. **在 Xcode 中**：
   - 停止运行的 App
   - Clean Build Folder（⇧⌘K）
   - 重新运行到真机（⌘R）

2. **在真机上**：
   - 如果 App 仍在运行，先完全关闭 App（从后台滑掉）
   - 重新打开 App

3. **测试 Google 登录**：
   - 点击 Google 登录按钮
   - **观察页面**：
     - 是否仍然空白？
     - 是否显示任何文字？
     - 是否显示 Google 账号选择？

4. **查看 Xcode 控制台**：
   - 是否看到新的错误信息？
   - 把完整的日志发给我

---

## 🎯 如果还是空白页

### 尝试发布应用（绕过测试限制）

1. **进入 Audience 页面**

2. **点击 "发布应用" 按钮**
   - 将状态从"测试"改为"生产"

3. **确认发布**

4. **等待 1-2 分钟**

5. **重新测试**

---

## 📸 需要的截图

如果还是不行，请提供以下截图：

1. **Google Cloud Console - Clients 页面**：
   - 显示 "Petpal iOS" 的详情（包括 Bundle ID）

2. **Google Cloud Console - Audience 页面**：
   - 显示"测试用户"部分（确认用户数量）

3. **真机截图**：
   - 点击 Google 登录后显示的页面（即使是空白也截图）

4. **Xcode 控制台**：
   - 完整的日志输出（从点击登录到停止）

---

## 🔧 替代方案：使用邮箱登录

如果 Google 登录仍然无法解决，建议：

1. **暂时使用邮箱密码登录**
   - 这个功能已经完全正常
   - 可以先让用户使用这个方式登录

2. **Google 登录作为增强功能**
   - 等配置完全正确后再启用
   - 不影响 App 的主要功能

---

**下一步**：请逐一完成上述验证步骤，特别是第 1 步和第 2 步，然后提供截图。
