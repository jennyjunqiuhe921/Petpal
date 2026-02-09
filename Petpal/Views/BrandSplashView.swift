//
//  BrandSplashView.swift
//  Petpal
//
//  品牌启动页 - 带动画效果
//

import SwiftUI

struct BrandSplashView: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var lineWidth: CGFloat = 0
    @State private var textOpacity: Double = 0
    @State private var gradientOffset: CGFloat = 0

    var onComplete: () -> Void

    var body: some View {
        ZStack {
            // 渐变背景（带呼吸动画）
            animatedGradientBackground

            VStack(spacing: 60) {
                Spacer()

                // Logo 区域
                logoSection

                // 横条 + 标语
                taglineSection

                Spacer()
                Spacer()
            }
        }
        .onAppear {
            startAnimations()
        }
    }

    // MARK: - 渐变背景

    private var animatedGradientBackground: some View {
        LinearGradient(
            colors: [
                Color(red: 0.49, green: 0.23, blue: 0.93), // 深紫
                Color(red: 0.87, green: 0.31, blue: 0.47), // 玫红
                Color(red: 1.0, green: 0.58, blue: 0.31)   // 橙色
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .hueRotation(.degrees(gradientOffset))
        .ignoresSafeArea()
    }

    // MARK: - Logo 区域

    private var logoSection: some View {
        VStack(spacing: 16) {
            // 图标
            ZStack {
                // 外圈光晕
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.3),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 40,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)
                    .opacity(logoOpacity)

                // 主图标背景
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.25),
                                Color.white.opacity(0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)

                // 宠物图标
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, Color.white.opacity(0.9)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            .scaleEffect(logoScale)
            .opacity(logoOpacity)

            // 应用名称
            Text("PetPal")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, Color.white.opacity(0.95)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .opacity(logoOpacity)
        }
    }

    // MARK: - 标语区域

    private var taglineSection: some View {
        VStack(spacing: 20) {
            // 装饰性横条
            HStack(spacing: 0) {
                // 左侧横条
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0),
                                Color.white.opacity(0.6)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: lineWidth, height: 2)

                // 中间装饰点
                Circle()
                    .fill(Color.white.opacity(0.8))
                    .frame(width: 6, height: 6)
                    .opacity(textOpacity)

                // 右侧横条
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.6),
                                Color.white.opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: lineWidth, height: 2)
            }
            .frame(width: 280)

            // 标语文字
            Text(L("宠物读心术", "Pet Mind Reader"))
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .opacity(textOpacity)
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
        }
    }

    // MARK: - 动画序列

    private func startAnimations() {
        // 1. Logo 缩放 + 淡入 (0-0.6s)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }

        // 2. 背景渐变呼吸 (持续)
        withAnimation(.linear(duration: 3).repeatForever(autoreverses: true)) {
            gradientOffset = 15
        }

        // 3. 横条展开 (0.4-0.8s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.4)) {
                lineWidth = 120
            }
        }

        // 4. 文字淡入 (0.6-1.0s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(.easeIn(duration: 0.4)) {
                textOpacity = 1.0
            }
        }

        // 5. 完成后跳转 (总计 1.5s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            onComplete()
        }
    }
}

#Preview {
    BrandSplashView(onComplete: {})
}
