//
//  MainTabView.swift
//  Petpal
//
//  Created by Claude on 2026/1/7.
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @State private var showMindReader = false  // 读心术

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // 内容区域 - 占据除 TabBar 外的所有空间
                ZStack {
                    // MVP: 简化首页
                    PetHomeView()
                        .opacity(selectedTab == 0 ? 1 : 0)
                        .zIndex(selectedTab == 0 ? 1 : 0)

                    // 我的页面
                    ProfileView()
                        .opacity(selectedTab == 1 ? 1 : 0)
                        .zIndex(selectedTab == 1 ? 1 : 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 底部 TabBar（MVP 简化版）
                MVPTabBar(selectedTab: $selectedTab, showMindReader: $showMindReader)
            }
        }
        .fullScreenCover(isPresented: $showMindReader) {
            MindReaderView()
        }
    }
}

// MARK: - MVP 简化版 TabBar（只有首页、读心、我的）
struct MVPTabBar: View {
    @Binding var selectedTab: Int
    @Binding var showMindReader: Bool

    var body: some View {
        ZStack {
            // Tab Bar 背景
            Rectangle()
                .fill(Color.white)
                .frame(height: 90)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: -4)

            // Tab 按钮
            HStack(spacing: 0) {
                TabBarButton(icon: "house.fill", label: L("首页", "Home"), isSelected: selectedTab == 0) {
                    selectedTab = 0
                }

                // 中间留空给读心术按钮
                Spacer()
                    .frame(width: 100)

                TabBarButton(icon: "person.fill", label: L("我的", "Me"), isSelected: selectedTab == 1) {
                    selectedTab = 1
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 20)

            // 读心术悬浮按钮（核心爆点）
            VStack(spacing: 2) {
                Button {
                    showMindReader = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.orange, Color.pink],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 64, height: 64)
                            .shadow(color: Color.orange.opacity(0.5), radius: 10, x: 0, y: 4)

                        Image(systemName: "camera.fill")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .offset(y: -28)

                Text(L("读心", "Mind"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.orange)
                    .offset(y: -22)
            }
        }
        .frame(height: 90)
    }
}

// MARK: - 原版 TabBar（隐藏，以后恢复用）
struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @Binding var showMindReader: Bool

    var body: some View {
        ZStack {
            // Tab Bar 背景
            Rectangle()
                .fill(Color.white)
                .frame(height: 90)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: -4)

            // Tab 按钮
            HStack(spacing: 0) {
                TabBarButton(icon: "house.fill", label: L("管家", "Butler"), isSelected: selectedTab == 0) {
                    selectedTab = 0
                }

                TabBarButton(icon: "map.fill", label: L("服务", "Service"), isSelected: selectedTab == 1) {
                    selectedTab = 1
                }

                // 中间留空给读心术按钮
                Spacer()
                    .frame(width: 80)

                TabBarButton(icon: "list.bullet.rectangle", label: L("订单", "Orders"), isSelected: selectedTab == 2) {
                    selectedTab = 2
                }

                TabBarButton(icon: "person.fill", label: L("我的", "Me"), isSelected: selectedTab == 3) {
                    selectedTab = 3
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)

            // 读心术悬浮按钮（核心爆点）
            VStack(spacing: 2) {
                Button {
                    showMindReader = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.orange, Color.pink],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 60, height: 60)
                            .shadow(color: Color.orange.opacity(0.5), radius: 10, x: 0, y: 4)

                        Image(systemName: "camera.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .offset(y: -24)

                Text(L("读心", "Mind"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.orange)
                    .offset(y: -18)
            }
        }
        .frame(height: 90)
    }
}

struct TabBarButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .regular))
                    .foregroundColor(isSelected ? .orange : .gray)

                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(isSelected ? .orange : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview {
    MainTabView()
}
