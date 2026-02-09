//
//  ProfileView.swift
//  Petpal
//
//  Created by Claude on 2026/1/7.
//

import SwiftUI
import Auth
import SafariServices

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ProfileView: View {
    // 环境对象：获取认证管理器
    @EnvironmentObject var authManager: AuthManager

    // 状态变量
    @State private var showSupabaseTest = false
    @State private var showLogoutConfirmation = false
    @State private var isLoggingOut = false

    // 删除账户相关
    @State private var showDeleteAccountConfirmation = false
    @State private var isDeletingAccount = false
    @State private var deleteAccountError: String?

    // 网页链接相关
    @State private var showPrivacyPolicy = false
    @State private var showSupport = false
    @State private var showLanguagePicker = false
    @ObservedObject private var lang = LanguageManager.shared

    var body: some View {
        NavigationStack {
        ScrollView {
            VStack(spacing: 0) {
                // Header Background
                RoundedRectangle(cornerRadius: 40, style: .continuous)
                    .fill(Color.orange)
                    .frame(height: 180)
                    .ignoresSafeArea(edges: .top)

                // Profile Card
                VStack(spacing: 0) {
                    // Avatar
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.orange.opacity(0.3), Color.purple.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 96, height: 96)
                        .overlay(
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 96))
                                .foregroundColor(.orange.opacity(0.6))
                        )
                        .overlay(
                            Button {} label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.gray)
                                    .padding(6)
                                    .background(Circle().fill(Color(white: 0.95)))
                            }
                            .offset(x: 32, y: 32)
                        )
                        .offset(y: -48)

                    // 用户名（从邮箱提取）
                    Text(username)
                        .font(.system(size: 20, weight: .bold))
                        .offset(y: -40)

                    // 用户邮箱
                    Text(userEmail)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .offset(y: -36)

                    // Stats
                    HStack(spacing: 0) {
                        StatItem(value: "\(PetManager.shared.pets.count)", label: L("毛孩子", "Pets"))
                        Divider().frame(height: 40)
                        StatItem(value: "0", label: L("获赞", "Likes"))
                        Divider().frame(height: 40)
                        StatItem(value: "0", label: L("关注", "Following"))
                        Divider().frame(height: 40)
                        StatItem(value: "0", label: L("粉丝", "Followers"))
                    }
                    .padding(.top, -20)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
                .padding(.top, 96)
                .background(Color.white)
                .cornerRadius(32)
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 2)
                .padding(.horizontal, 24)
                .offset(y: -96)

                // 占位（保持布局间距）
                Spacer()
                    .frame(height: 16)
                    .offset(y: -80)

                // Menu Groups
                VStack(spacing: 16) {
                    // 会员中心
                    VStack(spacing: 0) {
                        NavigationLink {
                            SubscriptionManagementView()
                        } label: {
                            HStack(spacing: 16) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(
                                        LinearGradient(colors: [.purple, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    )
                                    .frame(width: 32)

                                Text(L("会员中心", "Membership"))
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(.primary)

                                Spacer()

                                if StoreManager.shared.isPremium {
                                    Text("VIP")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(
                                            LinearGradient(colors: [.purple, .orange], startPoint: .leading, endPoint: .trailing)
                                        )
                                        .clipShape(Capsule())
                                } else {
                                    Text(L("免费版", "Free"))
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray.opacity(0.5))
                            }
                            .padding(16)
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(24)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)

                    // 账号与安全
                    VStack(spacing: 0) {
                        // 隐私政策
                        Button {
                            showPrivacyPolicy = true
                        } label: {
                            MenuItemContent(icon: "hand.raised.fill", label: L("隐私政策", "Privacy Policy"))
                        }
                        Divider().padding(.leading, 64)

                        // 技术支持
                        Button {
                            showSupport = true
                        } label: {
                            MenuItemContent(icon: "lifepreserver.fill", label: L("技术支持", "Support"))
                        }
                        Divider().padding(.leading, 64)

                        // 语言设置
                        Button {
                            showLanguagePicker = true
                        } label: {
                            MenuItemContent(icon: "globe", label: L("语言设置", "Language"), value: lang.language.displayName)
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(24)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)

                    // 其他
                    VStack(spacing: 0) {
                        MenuItem(icon: "info.circle.fill", label: L("关于 Petpal", "About Petpal"), value: "v1.0.0")
                    }
                    .background(Color.white)
                    .cornerRadius(24)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)

                    // Developer Menu Group (仅在开发环境显示)
                    #if DEBUG
                    VStack(spacing: 0) {
                        Button {
                            showSupabaseTest = true
                        } label: {
                            HStack(spacing: 16) {
                                Image(systemName: "wrench.and.screwdriver.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.gray)
                                    .frame(width: 32)

                                Text(L("Supabase 连接测试", "Supabase Test"))
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(.primary)

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray.opacity(0.5))
                            }
                            .padding(16)
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(24)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
                    #endif

                    // 退出登录按钮
                    Button {
                        showLogoutConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            if isLoggingOut {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .red))
                                    .padding(.trailing, 8)
                            }
                            Text(isLoggingOut ? L("退出中...", "Signing out...") : L("退出登录", "Sign Out"))
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.red)
                            Spacer()
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(24)
                        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
                    }
                    .disabled(isLoggingOut)

                    // 删除账户按钮
                    Button {
                        showDeleteAccountConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            if isDeletingAccount {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .red))
                                    .padding(.trailing, 8)
                            }
                            Text(isDeletingAccount ? L("删除中...", "Deleting...") : L("删除账户", "Delete Account"))
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.red)
                            Spacer()
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(24)
                        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
                    }
                    .disabled(isDeletingAccount)
                }
                .padding(.horizontal, 24)
                .offset(y: -64)
                .padding(.bottom, 120)
            }
        }
        #if canImport(UIKit)
        .background(Color(UIColor.systemGroupedBackground))
        #else
        .background(Color(NSColor.windowBackgroundColor))
        #endif
        .ignoresSafeArea(edges: .top)
        .sheet(isPresented: $showSupabaseTest) {
            SupabaseTestView()
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            #if canImport(UIKit)
            SafariView(url: URL(string: "https://jennyjunqiuhe921.github.io/petpal_support/privacy-policy.html")!)
            #endif
        }
        .sheet(isPresented: $showSupport) {
            #if canImport(UIKit)
            SafariView(url: URL(string: "https://jennyjunqiuhe921.github.io/petpal_support/support.html")!)
            #endif
        }
        .confirmationDialog(
            L("确认退出登录？", "Sign out?"),
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button(L("退出登录", "Sign Out"), role: .destructive) {
                performLogout()
            }
            Button(L("取消", "Cancel"), role: .cancel) {}
        } message: {
            Text(L("退出后需要重新登录才能使用", "You will need to sign in again to use the app"))
        }
        .confirmationDialog(
            L("确认删除账户？", "Delete account?"),
            isPresented: $showDeleteAccountConfirmation,
            titleVisibility: .visible
        ) {
            Button(L("永久删除账户", "Delete permanently"), role: .destructive) {
                performDeleteAccount()
            }
            Button(L("取消", "Cancel"), role: .cancel) {}
        } message: {
            Text(L("⚠️ 此操作不可撤销！\n删除账户后，您的所有数据（包括宠物信息、聊天记录等）将被永久删除。",
                    "⚠️ This cannot be undone!\nAll your data (pets, chats, etc.) will be permanently deleted."))
        }
        .alert(L("删除账户失败", "Delete failed"), isPresented: .constant(deleteAccountError != nil)) {
            Button(L("确定", "OK")) {
                deleteAccountError = nil
            }
        } message: {
            if let error = deleteAccountError {
                Text(error)
            }
        }
        .confirmationDialog(
            L("选择语言", "Select Language"),
            isPresented: $showLanguagePicker,
            titleVisibility: .visible
        ) {
            ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                Button(language.displayName) {
                    lang.language = language
                }
            }
            Button(L("取消", "Cancel"), role: .cancel) {}
        }
        .navigationBarHidden(true)
        } // NavigationStack
    }

    // MARK: - Computed Properties

    /// 用户名（从邮箱提取）
    private var username: String {
        guard let email = authManager.currentUser?.email else {
            return L("未登录用户", "Guest")
        }
        return email.components(separatedBy: "@").first ?? L("用户", "User")
    }

    /// 用户邮箱
    private var userEmail: String {
        authManager.currentUser?.email ?? L("未登录", "Not signed in")
    }

    // MARK: - Methods

    /// 执行登出操作
    private func performLogout() {
        isLoggingOut = true

        Task {
            await authManager.signOut()

            await MainActor.run {
                isLoggingOut = false
            }
        }
    }

    /// 执行删除账户操作
    private func performDeleteAccount() {
        isDeletingAccount = true
        deleteAccountError = nil

        Task {
            let result = await authManager.deleteAccount()

            await MainActor.run {
                isDeletingAccount = false

                switch result {
                case .success:
                    // 删除成功，会自动退出登录
                    print("✅ 账户已成功删除")
                case .failure(let error):
                    deleteAccountError = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Supporting Views

struct StatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold))

            Text(label)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct MenuItem: View {
    let icon: String
    let label: String
    var value: String? = nil
    var badge: String? = nil
    var badgeColor: Color = .red

    var body: some View {
        Button {} label: {
            MenuItemContent(icon: icon, label: label, value: value, badge: badge, badgeColor: badgeColor)
        }
    }
}

struct MenuItemContent: View {
    let icon: String
    let label: String
    var value: String? = nil
    var badge: String? = nil
    var badgeColor: Color = .orange

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.gray)
                .frame(width: 32)

            Text(label)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.primary)

            Spacer()

            if let value = value {
                Text(value)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
            }

            if let badge = badge {
                Text(badge)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(badgeColor))
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 14))
                .foregroundColor(.gray.opacity(0.5))
        }
        .padding(16)
    }
}

// MARK: - Safari View

#if canImport(UIKit)
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        return SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
#endif

#Preview {
    ProfileView()
        .environmentObject(AuthManager.shared)
}
