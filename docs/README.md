# Petpal 隐私政策和技术支持页面

## 📁 文件说明

- `privacy-policy.html` - 隐私政策页面
- `support.html` - 技术支持页面

## 🚀 部署方案

### 方案 1：使用 GitHub Pages（推荐）

**优点**：免费、简单、可靠

**步骤**：

1. **创建 GitHub 仓库**
   ```bash
   cd /Users/quq/Desktop/Petpal
   # 如果还没有初始化 git
   git init
   git add docs/
   git commit -m "Add privacy policy and support pages"
   ```

2. **推送到 GitHub**
   ```bash
   # 创建新仓库（在 GitHub 网站上操作）
   # 然后关联并推送
   git remote add origin https://github.com/YOUR_USERNAME/petpal.git
   git branch -M main
   git push -u origin main
   ```

3. **启用 GitHub Pages**
   - 进入仓库 Settings → Pages
   - Source 选择 "Deploy from a branch"
   - Branch 选择 "main" 和 "/docs" 文件夹
   - 点击 Save

4. **访问网址**
   - 隐私政策：`https://YOUR_USERNAME.github.io/petpal/privacy-policy.html`
   - 技术支持：`https://YOUR_USERNAME.github.io/petpal/support.html`

---

### 方案 2：使用 Supabase Storage

**优点**：与现有服务集成

**步骤**：

1. 在 Supabase Dashboard 创建 public bucket
2. 上传 HTML 文件
3. 获取公开链接

---

### 方案 3：使用 Netlify/Vercel

**优点**：自动部署、自定义域名

**步骤**：

1. 在 Netlify/Vercel 创建账号
2. 连接 GitHub 仓库
3. 自动部署

---

## 📱 在 App 中添加链接

### 方法 1：在"关于 Petpal"页面添加

修改 `ProfileView.swift`，点击"关于 Petpal"时跳转到技术支持页面。

### 方法 2：在"帮助与反馈"页面添加

创建一个新的 HelpView，包含：
- 隐私政策链接
- 技术支持链接
- 联系邮箱

### 示例代码

```swift
import SwiftUI
import SafariServices

struct HelpView: View {
    @State private var showPrivacyPolicy = false
    @State private var showSupport = false

    var body: some View {
        List {
            Section {
                Button {
                    showPrivacyPolicy = true
                } label: {
                    Label("隐私政策", systemImage: "hand.raised.fill")
                }

                Button {
                    showSupport = true
                } label: {
                    Label("技术支持", systemImage: "questionmark.circle.fill")
                }

                Link(destination: URL(string: "mailto:support@petpal.app")!) {
                    Label("联系我们", systemImage: "envelope.fill")
                }
            }
        }
        .navigationTitle("帮助与反馈")
        .sheet(isPresented: $showPrivacyPolicy) {
            SafariView(url: URL(string: "YOUR_PRIVACY_POLICY_URL")!)
        }
        .sheet(isPresented: $showSupport) {
            SafariView(url: URL(string: "YOUR_SUPPORT_URL")!)
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        return SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
```

---

## 🍎 App Store 提交

在 App Store Connect 中填写：

- **隐私政策 URL**：`https://YOUR_USERNAME.github.io/petpal/privacy-policy.html`
- **技术支持 URL**：`https://YOUR_USERNAME.github.io/petpal/support.html`
- **营销 URL**（可选）：同技术支持 URL

---

## ✏️ 自定义内容

请根据实际情况修改以下内容：

1. **邮箱地址**：将 `support@petpal.app` 改为您的真实邮箱
2. **公司/团队名称**：根据实际情况修改
3. **联系方式**：添加其他联系方式（如微信、QQ等）
4. **版本号**：与 App 版本保持同步

---

## 📝 注意事项

1. 隐私政策应准确反映应用的实际数据使用情况
2. 如有重大变更，记得更新"最后更新日期"
3. 保持技术支持页面的邮箱有效
4. 定期检查链接是否可访问

---

**祝您的 App 审核顺利！🎉**
