//
//  PetpalApp.swift
//  Petpal
//
//  Created by gong on 2026/1/7.
//

import SwiftUI
import Supabase
import GoogleSignIn

@main
struct PetpalApp: App {
    // 全局认证管理器（使用单例）
    @ObservedObject private var authManager = AuthManager.shared
    // 初始化 StoreKit（触发单例加载产品 + 监听交易）
    @ObservedObject private var storeManager = StoreManager.shared

    // 控制启动流程
    @State private var showBrandSplash = true
    @State private var showOnboarding = false

    // 全局重置密码状态（在 App 层级管理，避免被子视图重建影响）
    @State private var showResetPassword = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                // 主内容区
                if authManager.isLoading {
                    // 会话检查中 - 显示简单加载
                    Color(white: 0.96)
                        .ignoresSafeArea()
                } else if showOnboarding {
                    // 新用户引导
                    OnboardingView {
                        showOnboarding = false
                    }
                } else if authManager.isAuthenticated {
                    // 已登录 - 显示主页
                    ContentView()
                        .environmentObject(authManager)
                } else {
                    // 未登录 - 显示登录页
                    AuthView(showResetPassword: $showResetPassword)
                        .environmentObject(authManager)
                }

                // 品牌启动页（覆盖在最上层）
                if showBrandSplash {
                    BrandSplashView {
                        // 动画完成后的处理
                        showBrandSplash = false

                        // 检查是否需要显示引导页
                        if authManager.isAuthenticated {
                            let hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
                            showOnboarding = !hasCompletedOnboarding
                        }
                    }
                    .transition(.opacity)
                    .zIndex(999)
                }

                // 重置密码界面（使用 ZStack 覆盖，不使用 fullScreenCover）
                if showResetPassword {
                    ResetPasswordSheet(onDismiss: {
                        print("🚪 关闭重置密码 Sheet")
                        showResetPassword = false
                    })
                    .zIndex(1000)
                }
            }
            .onChange(of: showResetPassword) { oldValue, newValue in
                print("🔔 showResetPassword changed: \(oldValue) -> \(newValue)")
            }
            .task {
                // 监听认证状态变化
                await observeAuthStateChanges()
            }
            .onOpenURL { url in
                // 处理 Google Sign-In 回调
                GIDSignIn.sharedInstance.handle(url)
            }
        }
    }

    // MARK: - 全局认证监听

    /// 监听 Supabase 认证状态变化
    @MainActor
    private func observeAuthStateChanges() async {
        // 获取 Supabase 客户端实例
        let supabase = SupabaseClient(
            supabaseURL: URL(string: "https://rdimpabyudcqemefldgv.supabase.co")!,
            supabaseKey: "sb_publishable_pU2lMEZQ1_FB6mE7UBJdQA_hCJsoHQX"
        )

        // 监听认证状态变化
        for await state in supabase.auth.authStateChanges {
            switch state.event {
            case .signedIn:
                // 用户登录
                print("✅ [全局监听] 用户已登录: \(state.session?.user.email ?? "无邮箱")")
                authManager.currentUser = state.session?.user
                authManager.isAuthenticated = true
                authManager.needsPasswordSetup = false

            case .signedOut:
                // 用户登出
                print("ℹ️ [全局监听] 用户已登出")
                authManager.currentUser = nil
                authManager.isAuthenticated = false
                authManager.needsPasswordSetup = false

            case .tokenRefreshed:
                // Token 刷新
                print("🔄 [全局监听] Token 已刷新")
                authManager.currentUser = state.session?.user

            case .userUpdated:
                // 用户信息更新
                print("📝 [全局监听] 用户信息已更新")
                authManager.currentUser = state.session?.user

            case .passwordRecovery:
                // 密码恢复
                print("🔑 [全局监听] 密码恢复流程")

            case .mfaChallengeVerified:
                // MFA 验证通过
                print("🔐 [全局监听] MFA 验证通过")

            case .initialSession:
                // 初始会话
                print("🚀 [全局监听] 初始会话加载")
                if let user = state.session?.user {
                    authManager.currentUser = user
                    authManager.isAuthenticated = true
                }

            case .userDeleted:
                // 用户被删除
                print("🗑️ [全局监听] 用户已被删除")
                authManager.currentUser = nil
                authManager.isAuthenticated = false
            }
        }
    }
}
