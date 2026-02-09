//
//  SplashView.swift
//  Petpal
//
//  Created by Claude on 2026/1/9.
//

import SwiftUI

struct SplashView: View {
    @ObservedObject var authManager: AuthManager
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            // 背景渐变
            LinearGradient(
                colors: [
                    Color(hex: "FF9500").opacity(0.05),
                    Color.white,
                    Color(hex: "FFCC00").opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                // Logo 图标
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 100))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.orange, Color.yellow],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(isAnimating ? 1.1 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.5)
                        .repeatForever(autoreverses: true),
                        value: isAnimating
                    )
                    .shadow(color: Color.orange.opacity(0.3), radius: 20, x: 0, y: 10)

                // App 名称
                Text("Petpal")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.orange, Color.yellow],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                // 副标题
                Text(L("爱宠生活小助手", "Your Pet Companion"))
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.secondary)
                    .opacity(isAnimating ? 0.7 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.5)
                        .repeatForever(autoreverses: true),
                        value: isAnimating
                    )

                // 加载指示器
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .orange))
                    .scaleEffect(1.2)
                    .padding(.top, 40)
            }
        }
        .onAppear {
            // 启动动画
            isAnimating = true

            // 检查用户会话状态
            Task {
                await authManager.checkSession()
            }
        }
    }
}

// Color Extension (如果 AuthView.swift 中已有，可删除此部分)
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    SplashView(authManager: AuthManager.shared)
}
