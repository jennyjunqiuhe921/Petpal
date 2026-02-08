//
//  SubscriptionManagementView.swift
//  Petpal
//
//  会员中心 — 当前方案、到期时间、用量统计
//

import SwiftUI
import StoreKit

struct SubscriptionManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var storeManager = StoreManager.shared
    @ObservedObject private var usageManager = UsageManager.shared

    @State private var showPaywall = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 会员状态卡片
                membershipCard

                // 用量统计
                usageSection

                // 操作按钮
                actionsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .background(Color(white: 0.96))
        .navigationTitle("会员中心")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .sheet(isPresented: $showPaywall) {
            PaywallView(feature: .chat)
        }
    }

    // MARK: - Membership Card

    private var membershipCard: some View {
        VStack(spacing: 16) {
            // 图标 + 状态
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            storeManager.isPremium
                            ? LinearGradient(colors: [.purple, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [.gray.opacity(0.3), .gray.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 56, height: 56)

                    Image(systemName: storeManager.isPremium ? "crown.fill" : "crown")
                        .font(.system(size: 26))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(storeManager.isPremium ? "PetPal 会员" : "免费用户")
                        .font(.system(size: 18, weight: .bold))

                    if storeManager.isPremium {
                        if let product = storeManager.currentSubscription {
                            Text(product.displayName)
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                        if let date = storeManager.expirationDate {
                            Text("有效期至 \(date.formatted(date: .abbreviated, time: .omitted))")
                                .font(.system(size: 13))
                                .foregroundColor(.orange)
                        }
                    } else {
                        Text("升级解锁全部功能")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }

            // 非会员：升级按钮
            if !storeManager.isPremium {
                Button {
                    showPaywall = true
                } label: {
                    Text("立即升级")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(colors: [.purple, .orange], startPoint: .leading, endPoint: .trailing)
                        )
                        .cornerRadius(12)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - Usage Section

    private var usageSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("今日用量")
                .font(.system(size: 16, weight: .bold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(PetpalFeature.allCases, id: \.rawValue) { feature in
                    UsageCard(feature: feature)
                }
            }
        }
    }

    // MARK: - Actions Section

    private var actionsSection: some View {
        VStack(spacing: 0) {
            if storeManager.isPremium {
                Button {
                    #if os(iOS)
                    if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                        UIApplication.shared.open(url)
                    }
                    #endif
                } label: {
                    HStack {
                        Image(systemName: "gear")
                            .foregroundColor(.gray)
                            .frame(width: 32)
                        Text("管理订阅")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14))
                            .foregroundColor(.gray.opacity(0.5))
                    }
                    .padding(16)
                }

                Divider().padding(.leading, 56)
            }

            Button {
                Task { await storeManager.restorePurchases() }
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                        .foregroundColor(.gray)
                        .frame(width: 32)
                    Text("恢复购买")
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
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Usage Card

struct UsageCard: View {
    let feature: PetpalFeature
    @ObservedObject private var usageManager = UsageManager.shared
    @ObservedObject private var storeManager = StoreManager.shared

    var body: some View {
        let (_, used, limit) = usageManager.canUse(feature)

        VStack(spacing: 8) {
            Image(systemName: feature.icon)
                .font(.system(size: 22))
                .foregroundColor(.purple)

            Text(feature.displayName)
                .font(.system(size: 13, weight: .medium))

            if storeManager.isPremium && limit == Int.max {
                Text("无限")
                    .font(.system(size: 12))
                    .foregroundColor(.green)
            } else {
                Text("\(used)/\(limit == Int.max ? "∞" : "\(limit)")")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(used >= limit ? .red : .primary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 1)
    }
}

#Preview {
    NavigationStack {
        SubscriptionManagementView()
    }
}
