//
//  AuthManager.swift
//  Petpal
//
//  Created by Claude on 2026/1/9.
//

import Foundation
import SwiftUI
import Combine
import Supabase
import GoogleSignIn

#if canImport(UIKit)
import UIKit
#endif

/// 用户 Profile 数据结构（用于插入数据库）
private struct ProfileData: Encodable {
    let id: String
    let username: String
    let avatar_url: String
}

/// 认证管理器
/// 负责处理用户注册、登录、密码重置等认证相关功能
final class AuthManager: ObservableObject {

    // MARK: - Published Properties

    /// 是否已完全认证（完成所有注册流程）
    @Published var isAuthenticated = false

    /// 是否需要设置密码（OTP 验证通过，但还未设置密码）
    @Published var needsPasswordSetup = false

    /// 当前登录的用户
    @Published var currentUser: Auth.User?

    /// 加载状态
    @Published var isLoading = false

    /// 错误信息
    @Published var errorMessage: String?

    /// OTP 验证码是否已发送
    @Published var otpSent = false

    /// OTP 验证码是否验证通过
    @Published var otpVerified = false

    // MARK: - Private Properties

    /// Supabase 客户端实例
    private let supabase: SupabaseClient

    /// 临时存储的邮箱（用于注册和密码重置流程）
    private var tempEmail: String?

    // MARK: - Singleton

    @MainActor static let shared = AuthManager()

    // MARK: - Initialization

    @MainActor
    private init() {
        // 初始化 Supabase 客户端
        self.supabase = SupabaseClient(
            supabaseURL: URL(string: "https://rdimpabyudcqemefldgv.supabase.co")!,
            supabaseKey: "sb_publishable_pU2lMEZQ1_FB6mE7UBJdQA_hCJsoHQX"
        )

        // 初始状态设为加载中，等待会话检查完成
        isLoading = true

        // App 启动时检查会话状态
        Task {
            await checkSession()
        }
    }

    // MARK: - Session Management

    /// 检查当前会话状态（App 启动时调用）
    @MainActor
    func checkSession() async {
        // 添加小延迟，让 SplashView 的动画更流畅
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 秒

        do {
            let session = try await supabase.auth.session
            currentUser = session.user
            isAuthenticated = true
            isLoading = false // 检查完成，关闭加载状态
            PetManager.shared.switchUser(session.user.id.uuidString)
            print("✅ 会话有效，用户已登录: \(session.user.email ?? "无邮箱")")
        } catch {
            currentUser = nil
            isAuthenticated = false
            isLoading = false // 检查完成，关闭加载状态
            print("ℹ️ 未登录或会话已过期")
        }
    }

    // MARK: - 注册流程（简单的邮箱+密码注册）

    /// 使用邮箱和密码注册
    /// - Parameters:
    ///   - email: 用户邮箱
    ///   - password: 用户密码
    @MainActor
    func signUpWithEmailPassword(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            // 直接使用邮箱和密码注册
            let response = try await supabase.auth.signUp(
                email: email,
                password: password
            )

            currentUser = response.user

            // 如果有 session，说明注册成功并已登录（邮箱确认已关闭）
            if response.session != nil {
                isAuthenticated = true
                PetManager.shared.switchUser(response.user.id.uuidString)
                print("✅ 注册成功，已自动登录")

                // 创建用户 profile 记录
                await createUserProfile(userId: response.user.id, email: email)
            } else {
                // 没有 session 说明需要邮箱确认
                errorMessage = "注册成功，但需要邮箱确认。请在 Supabase 控制台关闭邮箱确认功能。"
                print("⚠️ 注册成功但需要邮箱确认")
            }

        } catch {
            errorMessage = "注册失败: \(error.localizedDescription)"
            print("❌ 注册失败: \(error)")
        }

        isLoading = false
    }

    // MARK: - 登录流程

    /// 邮箱密码登录
    /// - Parameters:
    ///   - email: 用户邮箱
    ///   - password: 用户密码
    @MainActor
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let session = try await supabase.auth.signIn(
                email: email,
                password: password
            )

            currentUser = session.user
            isAuthenticated = true
            PetManager.shared.switchUser(session.user.id.uuidString)

            print("✅ 登录成功: \(email)")

        } catch {
            errorMessage = "登录失败: 邮箱或密码错误"
            print("❌ 登录失败: \(error)")
        }

        isLoading = false
    }

    // MARK: - 密码重置流程

    /// 步骤 1: 发送密码重置验证码
    /// - Parameter email: 用户邮箱
    @MainActor
    func sendResetOTP(email: String) async {
        isLoading = true
        errorMessage = nil
        otpSent = false

        do {
            // 发送密码重置邮件（包含 OTP）
            try await supabase.auth.resetPasswordForEmail(email)

            tempEmail = email
            otpSent = true
            print("✅ 密码重置验证码已发送到: \(email)")

        } catch {
            errorMessage = "发送重置验证码失败: \(error.localizedDescription)"
            print("❌ 发送重置验证码失败: \(error)")
        }

        isLoading = false
    }

    /// 步骤 2: 验证密码重置 OTP
    /// - Parameters:
    ///   - email: 用户邮箱
    ///   - code: 6位验证码
    @MainActor
    func verifyResetOTP(email: String, code: String) async {
        isLoading = true
        errorMessage = nil
        otpVerified = false

        do {
            // 验证 OTP（类型为 recovery）
            let session = try await supabase.auth.verifyOTP(
                email: email,
                token: code,
                type: .recovery // 密码恢复类型
            )

            currentUser = session.user
            tempEmail = email
            otpVerified = true

            print("✅ 密码重置 OTP 验证成功，可以设置新密码")

        } catch {
            errorMessage = "验证码错误或已过期"
            print("❌ 验证重置 OTP 失败: \(error)")
        }

        isLoading = false
    }

    /// 步骤 3: 设置新密码
    /// - Parameter newPassword: 新密码
    @MainActor
    func resetPassword(newPassword: String) async {
        isLoading = true
        errorMessage = nil

        do {
            // 更新用户密码
            let updatedUser = try await supabase.auth.update(
                user: UserAttributes(password: newPassword)
            )

            currentUser = updatedUser
            isAuthenticated = true

            print("✅ 密码重置成功")

            // 清理临时数据
            tempEmail = nil
            otpSent = false
            otpVerified = false

        } catch {
            errorMessage = "重置密码失败: \(error.localizedDescription)"
            print("❌ 重置密码失败: \(error)")
        }

        isLoading = false
    }

    // MARK: - 登出

    /// 用户登出
    @MainActor
    func signOut() async {
        isLoading = true

        do {
            try await supabase.auth.signOut()

            currentUser = nil
            isAuthenticated = false
            needsPasswordSetup = false
            PetManager.shared.switchUser(nil)

            // 清理所有临时状态
            tempEmail = nil
            otpSent = false
            otpVerified = false
            errorMessage = nil

            print("✅ 登出成功")

        } catch {
            errorMessage = "登出失败: \(error.localizedDescription)"
            print("❌ 登出失败: \(error)")
        }

        isLoading = false
    }

    // MARK: - 删除账户

    /// 删除用户账户（包括所有关联数据）
    /// - Returns: Result<Void, Error>
    @MainActor
    func deleteAccount() async -> Result<Void, Error> {
        guard let userId = currentUser?.id.uuidString else {
            return .failure(NSError(domain: "AuthManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "用户未登录"]))
        }

        isLoading = true

        do {
            // 1. 删除用户在 Supabase 中的所有数据
            // 注意：由于 RLS（Row Level Security），普通用户可能无法删除某些数据
            // 需要使用 Supabase Admin API 或 Edge Function 来完成

            // 2. 删除用户账户（Supabase Auth）
            // 注意：Supabase Swift SDK 目前可能不支持直接删除用户
            // 需要调用 Management API 或 Edge Function

            print("🗑️ 开始删除账户: \(userId)")

            // 调用自定义的删除账户 Edge Function
            try await callDeleteAccountFunction(userId: userId)

            // 3. 清理本地数据
            currentUser = nil
            isAuthenticated = false
            needsPasswordSetup = false
            PetManager.shared.switchUser(nil)

            // 清理所有临时状态
            tempEmail = nil
            otpSent = false
            otpVerified = false
            errorMessage = nil

            isLoading = false

            print("✅ 账户删除成功")
            return .success(())

        } catch {
            isLoading = false
            errorMessage = "删除账户失败: \(error.localizedDescription)"
            print("❌ 删除账户失败: \(error)")
            return .failure(error)
        }
    }

    /// 调用删除账户 Edge Function
    private func callDeleteAccountFunction(userId: String) async throws {
        // 构建请求 URL
        let urlString = "https://rdimpabyudcqemefldgv.supabase.co/functions/v1/delete-account"
        guard let url = URL(string: urlString) else {
            throw NSError(domain: "AuthManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "无效的 URL"])
        }

        // 获取访问令牌
        let accessToken = try await getAccessToken()

        // 构建请求
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = ["user_id": userId]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        // 发送请求
        let (data, response) = try await URLSession.shared.data(for: request)

        // 检查响应
        if let httpResponse = response as? HTTPURLResponse {
            guard (200...299).contains(httpResponse.statusCode) else {
                let errorMsg = String(data: data, encoding: .utf8) ?? "Unknown error"
                throw NSError(domain: "AuthManager", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errorMsg])
            }
        }

        print("✅ Edge Function 调用成功")
    }

    // MARK: - 第三方登录

    /// Apple 登录
    /// TODO: 实现 Sign in with Apple 功能
    @MainActor
    func signInWithApple() async {
        // TODO: 实现 Apple 登录
        // 1. 导入 AuthenticationServices
        // 2. 使用 ASAuthorizationAppleIDProvider
        // 3. 获取 idToken 后调用 supabase.auth.signInWithIdToken
        print("⚠️ Apple 登录功能待实现")
    }

    /// Google 登录
    @MainActor
    func signInWithGoogle() async {
        #if canImport(UIKit)
        isLoading = true
        errorMessage = nil

        do {
            // ⭐ 1. 配置 Google Sign-In（从 Info.plist 读取 Client ID）
            guard let clientID = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String else {
                errorMessage = "Google Client ID 未配置"
                isLoading = false
                return
            }

            // ⭐ 2. 配置 serverClientID（Web Client ID，用于 Supabase）
            let serverClientID = "516086676644-dr26e0j6egblfkbdgailr6ameptasivq.apps.googleusercontent.com"

            let config = GIDConfiguration(clientID: clientID, serverClientID: serverClientID)
            GIDSignIn.sharedInstance.configuration = config

            print("🔑 iOS Client ID: \(clientID)")
            print("🔑 Server Client ID: \(serverClientID)")
            print("🌐 Supabase URL: https://rdimpabyudcqemefldgv.supabase.co")

            // 2. 获取当前窗口的 rootViewController
            guard let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
                  let window = windowScene.windows.first(where: { $0.isKeyWindow }),
                  var topController = window.rootViewController else {
                errorMessage = "无法获取根视图控制器"
                isLoading = false
                return
            }

            // 获取最顶层的 view controller
            while let presentedViewController = topController.presentedViewController {
                topController = presentedViewController
            }

            // 3. 调用 Google Sign-In
            print("📱 开始 Google Sign-In 流程...")
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: topController)
            print("✅ Google Sign-In 成功获取用户信息")

            // 4. 获取 ID Token
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "无法获取 Google ID Token"
                isLoading = false
                print("❌ 无法获取 ID Token")
                return
            }

            let accessToken = result.user.accessToken.tokenString
            print("🎫 ID Token: \(idToken.prefix(20))...")
            print("🎫 Access Token: \(accessToken.prefix(20))...")

            // 5. 使用 ID Token 登录 Supabase
            print("🔐 开始使用 ID Token 登录 Supabase...")
            let session = try await supabase.auth.signInWithIdToken(
                credentials: .init(
                    provider: .google,
                    idToken: idToken,
                    accessToken: accessToken
                )
            )
            print("✅ Supabase 认证成功")

            currentUser = session.user
            isAuthenticated = true
            PetManager.shared.switchUser(session.user.id.uuidString)

            // 创建用户 profile（如果不存在）
            if let email = session.user.email {
                await createUserProfile(userId: session.user.id, email: email)
            }

            print("✅ Google 登录成功: \(session.user.email ?? "无邮箱")")

        } catch {
            let nsError = error as NSError
            let errorCode = nsError.code

            print("❌ Google 登录错误详情:")
            print("  - Error Code: \(errorCode)")
            print("  - Domain: \(nsError.domain)")
            print("  - Description: \(error.localizedDescription)")
            print("  - User Info: \(nsError.userInfo)")

            // 特殊处理取消错误
            if errorCode == -5 {
                errorMessage = "Google 登录已取消"
                print("ℹ️ 用户取消了登录或 OAuth 配置有误")
            } else if errorCode == -4 {
                errorMessage = "网络错误，请检查网络连接"
                print("❌ 网络错误")
            } else if errorCode == -2 {
                errorMessage = "Google 配置错误，请检查 Client ID"
                print("❌ 配置错误 - 可能是 Client ID 或 OAuth 设置问题")
            } else {
                errorMessage = "Google 登录失败 (错误码: \(errorCode))"
                print("❌ 未知错误")
            }
        }

        isLoading = false
        #else
        errorMessage = "Google 登录仅支持 iOS 平台"
        print("⚠️ Google 登录仅支持 iOS")
        #endif
    }

    // MARK: - Helper Methods

    /// 创建用户 Profile 记录
    /// - Parameters:
    ///   - userId: 用户 ID
    ///   - email: 用户邮箱
    @MainActor
    private func createUserProfile(userId: UUID, email: String) async {
        do {
            // 从邮箱生成默认用户名
            let username = email.components(separatedBy: "@").first ?? "用户"

            let profile = ProfileData(
                id: userId.uuidString,
                username: username,
                avatar_url: ""
            )

            try await supabase
                .from("profiles")
                .insert(profile)
                .execute()

            print("✅ 用户 Profile 创建成功")

        } catch {
            print("⚠️ 创建 Profile 失败（可能已存在）: \(error)")
        }
    }

    /// 当前登录用户的 ID（UUID 字符串），未登录时为 nil
    var currentUserID: String? {
        currentUser?.id.uuidString
    }

    /// 获取当前访问令牌
    func getAccessToken() async throws -> String {
        let session = try await supabase.auth.session
        return session.accessToken
    }

    /// 清除错误信息
    @MainActor
    func clearError() {
        errorMessage = nil
    }

    /// 重置所有状态（用于重新开始流程）
    @MainActor
    func resetState() {
        tempEmail = nil
        otpSent = false
        otpVerified = false
        needsPasswordSetup = false
        errorMessage = nil
    }
}
