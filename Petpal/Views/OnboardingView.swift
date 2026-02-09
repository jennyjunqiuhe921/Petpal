//
//  OnboardingView.swift
//  Petpal
//
//  新用户引导页 - 介绍核心功能
//

import SwiftUI

struct OnboardingView: View {
    @State private var currentPage = 0
    var onComplete: () -> Void

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "sparkles",
            title: L("欢迎来到 PetPal", "Welcome to PetPal"),
            description: L("你的专属宠物读心助手\n用 AI 读懂它的每一个小心思", "Your AI-powered pet mind reader\nUnderstand every little thought"),
            gradient: [
                Color(red: 0.49, green: 0.23, blue: 0.93),
                Color(red: 0.67, green: 0.31, blue: 0.87)
            ]
        ),
        OnboardingPage(
            icon: "eye.fill",
            title: L("宠物读心术", "Pet Mind Reader"),
            description: L("只需拍张照片\n就能听见它的心里话", "Just take a photo\nand hear their inner voice"),
            gradient: [
                Color(red: 0.87, green: 0.31, blue: 0.47),
                Color(red: 1.0, green: 0.45, blue: 0.50)
            ]
        ),
        OnboardingPage(
            icon: "brain.head.profile",
            title: L("性格深度分析", "Personality Analysis"),
            description: L("AI 视觉分析\n生成专属性格档案", "AI visual analysis\nto create a unique personality profile"),
            gradient: [
                Color(red: 0.29, green: 0.56, blue: 0.89),
                Color(red: 0.49, green: 0.23, blue: 0.93)
            ]
        ),
        OnboardingPage(
            icon: "message.fill",
            title: L("AI 智能对话", "AI Chat"),
            description: L("与宠物聊天互动\n建立情感连接，见证成长", "Chat with your pet\nBuild bonds and watch them grow"),
            gradient: [
                Color(red: 1.0, green: 0.58, blue: 0.31),
                Color(red: 1.0, green: 0.71, blue: 0.29)
            ]
        )
    ]

    var body: some View {
        ZStack {
            // 背景渐变（根据当前页切换）
            pages[currentPage].gradient[0]
                .overlay(
                    LinearGradient(
                        colors: pages[currentPage].gradient,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: currentPage)

            VStack(spacing: 0) {
                // 跳过按钮
                HStack {
                    Spacer()
                    Button {
                        completeOnboarding()
                    } label: {
                        Text(L("跳过", "Skip"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                    }
                }
                .padding(.top, 50)
                .padding(.horizontal, 20)

                // 内容区域
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(page: pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // 底部控制区
                VStack(spacing: 30) {
                    // 页面指示器
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Circle()
                                .fill(index == currentPage ? Color.white : Color.white.opacity(0.4))
                                .frame(width: index == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }

                    // 按钮
                    Button {
                        if currentPage < pages.count - 1 {
                            withAnimation {
                                currentPage += 1
                            }
                        } else {
                            completeOnboarding()
                        }
                    } label: {
                        Text(currentPage == pages.count - 1 ? L("开始使用", "Get Started") : L("下一步", "Next"))
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(pages[currentPage].gradient[0])
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.white)
                            .cornerRadius(28)
                            .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
                    }
                    .padding(.horizontal, 40)
                }
                .padding(.bottom, 50)
            }
        }
    }

    private func completeOnboarding() {
        // 标记已完成引导
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        onComplete()
    }
}

// MARK: - 单页内容

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var iconScale: CGFloat = 0.8
    @State private var iconRotation: Double = -10
    @State private var textOpacity: Double = 0

    var body: some View {
        VStack(spacing: 40) {
            Spacer()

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
                            startRadius: 60,
                            endRadius: 120
                        )
                    )
                    .frame(width: 240, height: 240)

                // 图标背景圈
                Circle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 140, height: 140)

                // SF Symbol 图标
                Image(systemName: page.icon)
                    .font(.system(size: 64, weight: .semibold))
                    .foregroundColor(.white)
            }
            .scaleEffect(iconScale)
            .rotationEffect(.degrees(iconRotation))

            // 标题和描述
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                Text(page.description)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 40)
            }
            .opacity(textOpacity)

            Spacer()
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                iconScale = 1.0
                iconRotation = 0
            }

            withAnimation(.easeIn(duration: 0.5).delay(0.2)) {
                textOpacity = 1.0
            }
        }
    }
}

// MARK: - 数据模型

struct OnboardingPage {
    let icon: String
    let title: String
    let description: String
    let gradient: [Color]
}

#Preview {
    OnboardingView(onComplete: {})
}
