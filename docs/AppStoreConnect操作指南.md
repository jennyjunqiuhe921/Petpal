# App Store Connect 操作指南

## 第一步：创建 App 条目

1. 打开 https://appstoreconnect.apple.com
2. 点击「我的 App」→「+」→「新建 App」
3. 填写：
   - 平台：iOS
   - 名称：PetPal - 宠物读心术
   - 主要语言：简体中文
   - Bundle ID：com.tuotuo.Petpal（从下拉选择）
   - SKU：petpal-ios-001（随意填，唯一即可）

---

## 第二步：创建内购产品（5个）

进入 App → 「功能」→「App 内购买项目」→「+」

### 产品 1：消耗型
| 字段 | 值 |
|------|---|
| 类型 | 消耗型项目 |
| 产品 ID | com.petpal.art.single |
| 参考名称 | 艺术照单张 |
| 价格 | ¥6（Tier 1） |
| 显示名称（中文） | 艺术照 x1 |
| 描述（中文） | 生成1张 AI 艺术风格宠物照片 |
| 显示名称（英文） | Pet Art Photo x1 |
| 描述（英文） | Generate 1 AI artistic style pet photo |

### 产品 2：消耗型
| 字段 | 值 |
|------|---|
| 类型 | 消耗型项目 |
| 产品 ID | com.petpal.chat.50pack |
| 参考名称 | 聊天50条包 |
| 价格 | ¥12（Tier 2） |
| 显示名称（中文） | 聊天 50条包 |
| 描述（中文） | 获得50条 AI 宠物聊天额度 |
| 显示名称（英文） | Chat Pack 50 |
| 描述（英文） | Get 50 AI pet chat credits |

### 产品 3：非续订订阅
| 字段 | 值 |
|------|---|
| 类型 | 非续订订阅 |
| 产品 ID | com.petpal.premium.monthly |
| 参考名称 | PetPal月卡 |
| 时长 | 1个月 |
| 价格 | ¥30（Tier 5） |
| 显示名称（中文） | 月卡 |
| 描述（中文） | 解锁全部高级功能，有效期30天，不自动续费 |
| 显示名称（英文） | Monthly Pass |
| 描述（英文） | Unlock all premium features for 30 days, no auto-renewal |

### 产品 4：自动续订订阅
> ⚠️ 需要先创建「订阅群组」，名称填：PetPal Premium

| 字段 | 值 |
|------|---|
| 类型 | 自动续订订阅 |
| 订阅群组 | PetPal Premium |
| 产品 ID | com.petpal.premium.autorenew |
| 参考名称 | PetPal连续包月 |
| 订阅时长 | 1个月 |
| 价格 | ¥18（Tier 3） |
| 显示名称（中文） | 连续包月 |
| 描述（中文） | 每月 ¥18，随时可取消，解锁全部高级功能 |
| 显示名称（英文） | Monthly Subscription |
| 描述（英文） | ¥18/month, cancel anytime, unlock all premium features |

### 产品 5：自动续订订阅
| 字段 | 值 |
|------|---|
| 类型 | 自动续订订阅 |
| 订阅群组 | PetPal Premium（同上） |
| 产品 ID | com.petpal.premium.annual |
| 参考名称 | PetPal年卡 |
| 订阅时长 | 1年 |
| 价格 | ¥68（Tier 10） |
| 显示名称（中文） | 年卡 |
| 描述（中文） | 年度会员 ¥68，相当于每月仅需 ¥5.7，最优惠的选择 |
| 显示名称（英文） | Annual Subscription |
| 描述（英文） | ¥68/year, best value at only ¥5.7/month |

---

## 第三步：创建沙盒测试账号

1. App Store Connect → 「用户和访问」→「沙盒」→「测试员」→「+」
2. 填写一个不存在的邮箱（不需要真实邮箱）：
   - 邮箱：sandbox_test_petpal@example.com
   - 密码：Test1234!
   - 名字：Test User
3. 保存

**在 iPhone/模拟器上测试内购：**
- 设置 → App Store → 沙盒账户 → 填入上面的账号
- 运行 App 点击购买，会弹出沙盒购买弹窗

---

## 第四步：填写 App 信息页

进入 App → 「1.0 准备提交」：

**App 信息：**
- 名称：PetPal - 宠物读心术
- 副标题：听见它的心里话
- 类别：生活（主）、娱乐（次）

**隐私政策 URL：**
- 填写你的隐私政策页面地址
- 如果没有网站，可以用 GitHub Pages 或 Notion 发布 privacy-policy.md

**年龄分级：**
- 全部选「无」→ 评级结果应为「4+」

---

## 第五步：上传截图

需要在模拟器里截图：

**方法：**
1. Xcode 运行 App 到模拟器
2. 模拟器菜单 → File → Take Screenshot（⌘S）
3. 截图保存到桌面

**需要截图的页面（至少5张）：**
1. 读心术结果页（MindReaderResultView）
2. 性格分析报告页（PersonalityReportView）
3. 宠物聊天页（PetMemoryChatView）
4. 宠物艺术照页（PetArtView）
5. 主页（PetHomeView）

**上传到：**
- iPhone 6.9"（必须）
- iPhone 6.5"（必须）

---

## 第六步：打包上传（Archive）

在 Xcode 中：
1. 顶部设备选择「Any iOS Device (arm64)」
2. 菜单 Product → Archive
3. Archive 完成后，点「Distribute App」
4. 选「App Store Connect」→「Upload」
5. 等待上传完成（约5-10分钟）

上传后在 App Store Connect → TestFlight 可以看到构建版本。

---

## 第七步：填写审核备注 & 提交

在「1.0 准备提交」页面底部：
- 「审核备注」填入 AppStore上架文案.md 中的审核备注内容
- 勾选「自动发布」或手动选择发布时间
- 点击「提交以供审核」

**平均审核时间：24-48小时**
