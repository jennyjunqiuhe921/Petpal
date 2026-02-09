//
//  AuthView.swift
//  Petpal
//
//  Created by Claude on 2026/1/9.
//

import SwiftUI
import Combine

#if canImport(UIKit)
import UIKit
#endif

struct AuthView: View {
    @StateObject private var authManager = AuthManager.shared

    // 从父视图传入的绑定
    @Binding var showResetPassword: Bool

    // Tab 切换状态
    @State private var selectedTab: AuthTab = .login

    // 登录状态
    @State private var loginEmail = ""
    @State private var loginPassword = ""
    @State private var showPassword = false

    // 注册状态
    @State private var registerEmail = ""
    @State private var registerOTP = ""
    @State private var registerPassword = ""
    @State private var showRegisterPassword = false
    @State private var confirmPassword = ""
    @State private var countdown = 60
    @State private var canResendOTP = false
    @State private var timer: Timer?

    // Toast 提示
    @State private var showToast = false
    @State private var toastMessage = ""

    var body: some View {
        ZStack {
            // 背景渐变
            LinearGradient(
                colors: [
                    Color(hex: "FF9500").opacity(0.1),
                    Color(hex: "FFCC00").opacity(0.05),
                    Color.white
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    // Logo 和标题
                    VStack(spacing: 16) {
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.orange, Color.yellow],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .padding(.top, 60)

                        Text("Petpal")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.orange)

                        Text(L("爱宠生活小助手", "Your Pet Companion"))
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                    }

                    // Tab 切换器
                    TabSwitcher(selectedTab: $selectedTab)
                        .padding(.horizontal, 40)

                    // 主内容区域
                    VStack(spacing: 24) {
                        if selectedTab == .login {
                            loginView
                        } else {
                            registerView
                        }
                    }
                    .padding(.horizontal, 32)

                    // 分隔线和第三方登录
                    if selectedTab == .login {
                        VStack(spacing: 20) {
                            HStack {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(height: 1)

                                Text(L("或者使用以下方式登录", "Or sign in with"))
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)

                                Rectangle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(height: 1)
                            }
                            .padding(.horizontal, 32)

                            thirdPartyLoginButtons
                        }
                        .padding(.top, 8)
                    }
                }
                .padding(.bottom, 40)
            }

            // Toast 提示
            if showToast {
                VStack {
                    Spacer()
                    Text(toastMessage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.8))
                        .cornerRadius(20)
                        .padding(.bottom, 50)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(), value: showToast)
            }

            // 错误提示
            if let error = authManager.errorMessage {
                VStack {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(error)
                            .font(.system(size: 14))
                            .foregroundColor(.red)
                        Spacer()
                        Button {
                            authManager.clearError()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.gray)
                        }
                    }
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal, 24)
                    Spacer()
                }
                .padding(.top, 60)
            }
        }
    }

    // MARK: - 登录视图

    private var loginView: some View {
        VStack(spacing: 20) {
            // 邮箱输入框
            #if canImport(UIKit)
            AuthTextField(
                icon: "envelope.fill",
                placeholder: L("邮箱", "Email"),
                text: $loginEmail,
                keyboardType: .emailAddress
            )
            #else
            AuthTextField(
                icon: "envelope.fill",
                placeholder: L("邮箱", "Email"),
                text: $loginEmail
            )
            #endif

            // 密码输入框
            AuthSecureField(
                icon: "lock.fill",
                placeholder: L("密码", "Password"),
                text: $loginPassword,
                showPassword: $showPassword
            )

            // 忘记密码
            HStack {
                Spacer()
                Button {
                    showResetPassword = true
                } label: {
                    Text(L("忘记密码？", "Forgot password?"))
                        .font(.system(size: 14))
                        .foregroundColor(.orange)
                }
            }
            .padding(.top, -8)

            // 登录按钮
            Button {
                Task {
                    await authManager.signIn(email: loginEmail, password: loginPassword)
                }
            } label: {
                HStack {
                    if authManager.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }
                    Text(authManager.isLoading ? L("登录中...", "Signing in...") : L("登录", "Sign In"))
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.orange, Color.yellow],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: Color.orange.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .disabled(authManager.isLoading || loginEmail.isEmpty || loginPassword.isEmpty)
            .opacity((authManager.isLoading || loginEmail.isEmpty || loginPassword.isEmpty) ? 0.6 : 1)
            .padding(.top, 8)
        }
    }

    // MARK: - 注册视图

    private var registerView: some View {
        stepOneEmailPasswordInput
    }

    // 注册：邮箱和密码输入
    private var stepOneEmailPasswordInput: some View {
        VStack(spacing: 20) {
            Text(L("创建账户", "Create Account"))
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)

            #if canImport(UIKit)
            AuthTextField(
                icon: "envelope.fill",
                placeholder: L("邮箱", "Email"),
                text: $registerEmail,
                keyboardType: .emailAddress
            )
            #else
            AuthTextField(
                icon: "envelope.fill",
                placeholder: L("邮箱", "Email"),
                text: $registerEmail
            )
            #endif

            AuthSecureField(
                icon: "lock.fill",
                placeholder: L("密码（至少 6 位）", "Password (min 6 chars)"),
                text: $registerPassword,
                showPassword: $showRegisterPassword
            )

            Button {
                Task {
                    await authManager.signUpWithEmailPassword(
                        email: registerEmail,
                        password: registerPassword
                    )
                }
            } label: {
                HStack {
                    if authManager.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    }
                    Text(authManager.isLoading ? L("注册中...", "Signing up...") : L("注册", "Sign Up"))
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.orange, Color.yellow],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
            }
            .disabled(authManager.isLoading || registerEmail.isEmpty || !isValidEmail(registerEmail) || registerPassword.count < 6)
            .opacity((authManager.isLoading || registerEmail.isEmpty || !isValidEmail(registerEmail) || registerPassword.count < 6) ? 0.6 : 1)
        }
    }

    // MARK: - 第三方登录按钮

    private var thirdPartyLoginButtons: some View {
        HStack(spacing: 16) {
            // Apple 登录
            Button {
                showToastMessage(L("Apple 登录即将开放", "Apple Sign-In coming soon"))
            } label: {
                HStack {
                    Image(systemName: "apple.logo")
                        .font(.system(size: 20))
                    Text("Apple")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.black)
                .cornerRadius(12)
            }

            // Google 登录
            Button {
                Task {
                    await authManager.signInWithGoogle()
                }
            } label: {
                HStack {
                    Image(systemName: "g.circle.fill")
                        .font(.system(size: 20))
                    Text("Google")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Helper Methods

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }

    private var passwordStrength: Int {
        var strength = 0
        if registerPassword.count >= 8 { strength += 1 }
        if registerPassword.rangeOfCharacter(from: .uppercaseLetters) != nil { strength += 1 }
        if registerPassword.rangeOfCharacter(from: .lowercaseLetters) != nil { strength += 1 }
        if registerPassword.rangeOfCharacter(from: .decimalDigits) != nil { strength += 1 }
        if registerPassword.rangeOfCharacter(from: CharacterSet(charactersIn: "!@#$%^&*()_+-=[]{}|;:,.<>?")) != nil { strength += 1 }
        return strength
    }

    private var passwordStrengthText: String {
        switch passwordStrength {
        case 0...1: return L("密码强度：弱", "Strength: Weak")
        case 2...3: return L("密码强度：中", "Strength: Medium")
        case 4...5: return L("密码强度：强", "Strength: Strong")
        default: return ""
        }
    }

    private func startCountdown() {
        countdown = 60
        canResendOTP = false
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if countdown > 0 {
                countdown -= 1
            } else {
                canResendOTP = true
                timer?.invalidate()
            }
        }
    }

    private func showToastMessage(_ message: String) {
        toastMessage = message
        showToast = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showToast = false
        }
    }
}

// MARK: - Tab Enum

enum AuthTab {
    case login
    case register
}

// MARK: - Tab Switcher

struct TabSwitcher: View {
    @Binding var selectedTab: AuthTab
    @Namespace private var animation

    var body: some View {
        HStack(spacing: 0) {
            AuthTabButton(title: L("登录", "Sign In"), isSelected: selectedTab == .login, animation: animation) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = .login
                }
            }

            AuthTabButton(title: L("注册", "Sign Up"), isSelected: selectedTab == .register, animation: animation) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = .register
                }
            }
        }
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

struct AuthTabButton: View {
    let title: String
    let isSelected: Bool
    let animation: Namespace.ID
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .orange : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)

                if isSelected {
                    Rectangle()
                        .fill(Color.orange)
                        .frame(height: 3)
                        .matchedGeometryEffect(id: "tab", in: animation)
                } else {
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: 3)
                }
            }
        }
    }
}

// MARK: - Progress Indicator

struct ProgressIndicator: View {
    let currentStep: Int
    let totalSteps: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...totalSteps, id: \.self) { step in
                Circle()
                    .fill(step <= currentStep ? Color.orange : Color.gray.opacity(0.3))
                    .frame(width: step == currentStep ? 12 : 8, height: step == currentStep ? 12 : 8)
                    .animation(.spring(), value: currentStep)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Custom Text Fields

struct AuthTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    #if canImport(UIKit)
    var keyboardType: UIKeyboardType = .default
    #endif

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.orange)
                .frame(width: 20)

            #if canImport(UIKit)
            TextField(placeholder, text: $text)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            #else
            TextField(placeholder, text: $text)
                .autocorrectionDisabled()
            #endif
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

struct AuthSecureField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    @Binding var showPassword: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.orange)
                .frame(width: 20)

            if showPassword {
                #if canImport(UIKit)
                TextField(placeholder, text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                #else
                TextField(placeholder, text: $text)
                    .autocorrectionDisabled()
                #endif
            } else {
                SecureField(placeholder, text: $text)
            }

            Button {
                showPassword.toggle()
            } label: {
                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Reset Password Sheet

struct ResetPasswordSheet: View {
    var onDismiss: (() -> Void)? = nil  // 关闭回调

    @State private var email = ""
    @State private var otp = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var countdown = 60
    @State private var canResend = false
    @State private var timer: Timer?
    @State private var currentStep: Int = 1 // 1=输入邮箱, 2=验证OTP, 3=设置密码

    // 本地状态管理
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
                ZStack {
                    ScrollView {
                    VStack(spacing: 24) {
                        // 根据当前步骤显示不同界面
                        Group {
                            switch currentStep {
                            case 1:
                                stepOneEmail
                            case 2:
                                stepTwoVerify
                            case 3:
                                stepThreeReset
                            default:
                                stepOneEmail
                            }
                        }
                        .id(currentStep) // 强制刷新视图
                    }
                    .padding(24)
                }

                // 错误提示
                if let error = errorMessage {
                    VStack {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(error)
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                            Spacer()
                            Button {
                                errorMessage = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal, 24)
                        Spacer()
                    }
                    .padding(.top, 80)
                }
            }
            .navigationTitle(L("找回密码 - 步骤", "Reset Password - Step") + " \(currentStep)/3")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("关闭", "Close")) {
                        print("🚪 用户点击关闭按钮")
                        currentStep = 1
                        timer?.invalidate()
                        onDismiss?()
                    }
                }
            }
            .onDisappear {
                print("⚠️ ResetPasswordSheet onDisappear 被调用！当前步骤: \(currentStep)")
                timer?.invalidate()
            }
        }
        .onAppear {
            print("👀 ResetPasswordSheet onAppear，当前步骤: \(currentStep)")
        }
    }

    private var stepOneEmail: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.rotation")
                .font(.system(size: 60))
                .foregroundColor(.orange)
                .padding(.top, 20)

            Text(L("请输入您的邮箱", "Enter your email"))
                .font(.system(size: 18, weight: .semibold))

            #if canImport(UIKit)
            AuthTextField(
                icon: "envelope.fill",
                placeholder: L("邮箱", "Email"),
                text: $email,
                keyboardType: .emailAddress
            )
            #else
            AuthTextField(
                icon: "envelope.fill",
                placeholder: L("邮箱", "Email"),
                text: $email
            )
            #endif

            Button {
                Task {
                    print("📤 [步骤1] 开始发送重置验证码到: \(email)")
                    print("🔍 [步骤1] 当前步骤: \(currentStep)")

                    await MainActor.run {
                        isLoading = true
                        errorMessage = nil
                        print("⏳ [步骤1] 已设置 isLoading = true")
                    }

                    // 直接调用 AuthManager 方法，但不观察其状态
                    await AuthManager.shared.sendResetOTP(email: email)

                    print("📥 [步骤1] sendResetOTP 调用完成")

                    // 检查结果
                    await MainActor.run {
                        isLoading = false
                        print("⏹️ [步骤1] 已设置 isLoading = false")

                        if AuthManager.shared.otpSent {
                            print("✅ [步骤1] 验证码已发送，开始倒计时")
                            startCountdown()
                            print("⏱️ [步骤1] 倒计时已启动")

                            // 强制延迟一下再切换，确保状态稳定
                            Task {
                                try? await Task.sleep(nanoseconds: 100_000_000) // 0.1秒
                                await MainActor.run {
                                    print("🔄 [步骤1] 准备切换步骤，当前: \(currentStep)")
                                    currentStep = 2
                                    print("📱 [步骤1→2] 已切换到步骤 2，当前步骤: \(currentStep)")
                                }
                            }
                        } else if let error = AuthManager.shared.errorMessage {
                            print("❌ [步骤1] 发送失败: \(error)")
                            errorMessage = error
                        }
                    }
                }
            } label: {
                Text(isLoading ? L("发送中...", "Sending...") : L("发送验证码", "Send Code"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .cornerRadius(12)
            }
            .disabled(isLoading || email.isEmpty)
        }
    }

    private var stepTwoVerify: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.shield")
                .font(.system(size: 60))
                .foregroundColor(.orange)
                .padding(.top, 20)

            Text(L("验证码已发送", "Code Sent"))
                .font(.system(size: 18, weight: .semibold))

            Text(L("请查收", "Check your inbox:") + " \(email)")
                .font(.system(size: 14))
                .foregroundColor(.secondary)

            #if canImport(UIKit)
            AuthTextField(
                icon: "number",
                placeholder: L("请输入 6 位验证码", "Enter 6-digit code"),
                text: $otp,
                keyboardType: .numberPad
            )
            .onChange(of: otp) { oldValue, newValue in
                if newValue.count > 6 {
                    otp = String(newValue.prefix(6))
                }
            }
            #else
            AuthTextField(
                icon: "number",
                placeholder: L("请输入 6 位验证码", "Enter 6-digit code"),
                text: $otp
            )
            .onChange(of: otp) { oldValue, newValue in
                if newValue.count > 6 {
                    otp = String(newValue.prefix(6))
                }
            }
            #endif

            HStack {
                Spacer()
                if canResend {
                    Button(L("重新发送", "Resend")) {
                        Task {
                            await MainActor.run {
                                isLoading = true
                                errorMessage = nil
                            }

                            await AuthManager.shared.sendResetOTP(email: email)

                            await MainActor.run {
                                isLoading = false
                                if AuthManager.shared.otpSent {
                                    startCountdown()
                                    print("✅ 验证码已重新发送")
                                } else if let error = AuthManager.shared.errorMessage {
                                    errorMessage = error
                                }
                            }
                        }
                    }
                    .foregroundColor(.orange)
                } else {
                    Text("\(countdown) " + L("秒后可重发", "seconds before resend"))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
            }

            Button {
                Task {
                    print("🔍 开始验证 OTP: \(otp)")

                    await MainActor.run {
                        isLoading = true
                        errorMessage = nil
                    }

                    await AuthManager.shared.verifyResetOTP(email: email, code: otp)

                    // 验证成功后切换到步骤 3
                    await MainActor.run {
                        isLoading = false

                        if AuthManager.shared.otpVerified {
                            currentStep = 3
                            print("📱 OTP 验证成功，已切换到步骤 3")
                        } else if let error = AuthManager.shared.errorMessage {
                            print("❌ OTP 验证失败: \(error)")
                            errorMessage = error
                        }
                    }
                }
            } label: {
                Text(isLoading ? L("验证中...", "Verifying...") : L("验证", "Verify"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .cornerRadius(12)
            }
            .disabled(isLoading || otp.count != 6)
        }
    }

    private var stepThreeReset: some View {
        VStack(spacing: 20) {
            Image(systemName: "key.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
                .padding(.top, 20)

            Text(L("设置新密码", "Set New Password"))
                .font(.system(size: 18, weight: .semibold))

            AuthSecureField(
                icon: "lock.fill",
                placeholder: L("新密码（至少 8 位）", "New password (min 8 chars)"),
                text: $newPassword,
                showPassword: .constant(false)
            )

            AuthSecureField(
                icon: "lock.fill",
                placeholder: L("确认新密码", "Confirm password"),
                text: $confirmPassword,
                showPassword: .constant(false)
            )

            Button {
                if newPassword == confirmPassword {
                    Task {
                        print("🔐 开始重置密码")

                        await MainActor.run {
                            isLoading = true
                            errorMessage = nil
                        }

                        await AuthManager.shared.resetPassword(newPassword: newPassword)

                        await MainActor.run {
                            isLoading = false

                            if AuthManager.shared.isAuthenticated {
                                print("✅ 密码重置成功，已自动登录")
                                onDismiss?()
                            } else if let error = AuthManager.shared.errorMessage {
                                print("❌ 密码重置失败: \(error)")
                                errorMessage = error
                            }
                        }
                    }
                }
            } label: {
                Text(isLoading ? L("重置中...", "Resetting...") : L("完成重置", "Reset Password"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .cornerRadius(12)
            }
            .disabled(isLoading || newPassword.count < 8 || confirmPassword.isEmpty || newPassword != confirmPassword)
        }
    }

    private func startCountdown() {
        countdown = 60
        canResend = false
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if countdown > 0 {
                countdown -= 1
            } else {
                canResend = true
                timer?.invalidate()
            }
        }
    }
}

// MARK: - Preview

#Preview {
    AuthView(showResetPassword: .constant(false))
}
