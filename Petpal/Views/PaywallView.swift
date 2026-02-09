//
//  PaywallView.swift
//  Petpal
//
//  付费墙 — 显示当前用量 + 订阅/消耗品购买选项
//

import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var storeManager = StoreManager.shared
    @ObservedObject private var usageManager = UsageManager.shared

    /// 触发付费墙的功能（用于展示对应用量）
    let feature: PetpalFeature

    @State private var selectedProduct: Product? = nil
    @State private var showPurchaseSuccess = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 顶部图标和标题
                    headerSection

                    // 当前用量提示
                    usageBanner

                    // 订阅方案
                    if !storeManager.subscriptionProducts.isEmpty {
                        subscriptionSection
                    }

                    // 消耗品
                    if !storeManager.consumableProducts.isEmpty {
                        consumableSection
                    }

                    // 购买按钮
                    purchaseButton

                    // 恢复购买
                    restoreButton

                    // 条款说明
                    termsSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.49, green: 0.24, blue: 0.93).opacity(0.08),
                        Color(red: 1.0, green: 0.58, blue: 0.31).opacity(0.06),
                        Color.white
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .navigationTitle(L("解锁更多", "Unlock More"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                            .font(.system(size: 24))
                    }
                }
            }
            .alert(L("购买成功", "Purchase Successful"), isPresented: $showPurchaseSuccess) {
                Button(L("太好了", "Great!")) { dismiss() }
            } message: {
                Text(L("已解锁，快去体验吧！", "Unlocked! Go enjoy the features!"))
            }
            .onAppear {
                // 默认选中连续包月
                if selectedProduct == nil {
                    selectedProduct = storeManager.subscriptionProducts.first { $0.id == StoreProduct.premiumAutoRenew }
                        ?? storeManager.subscriptionProducts.first
                }
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.2), Color.orange.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)

                Image(systemName: "crown.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Text(L("PetPal 会员", "PetPal Premium"))
                .font(.system(size: 24, weight: .bold))

            Text(L("解锁无限聊天、读心术、艺术照等全部功能", "Unlock unlimited chat, mind reading, art photos and more"))
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 16)
    }

    // MARK: - Usage Banner

    private var usageBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: feature.icon)
                .font(.system(size: 20))
                .foregroundColor(.orange)

            Text(usageManager.usageDescription(feature))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.primary)

            Spacer()
        }
        .padding(16)
        .background(Color.orange.opacity(0.08))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.orange.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Subscription Section

    private var subscriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("会员方案", "Plans"))
                .font(.system(size: 16, weight: .bold))

            VStack(spacing: 10) {
                ForEach(storeManager.subscriptionProducts, id: \.id) { product in
                    SubscriptionCard(
                        product: product,
                        isSelected: selectedProduct?.id == product.id,
                        badge: storeManager.badge(for: product.id)
                    ) {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedProduct = product
                        }
                    }
                }
            }

            // 会员权益
            VStack(alignment: .leading, spacing: 8) {
                benefitRow(icon: "bubble.left.and.bubble.right.fill", text: L("无限 AI 聊天", "Unlimited AI Chat"))
                benefitRow(icon: "brain.head.profile", text: L("无限读心术", "Unlimited Mind Reading"))
                benefitRow(icon: "paintpalette.fill", text: L("每日 3 张艺术照", "3 Art Photos Daily"))
                benefitRow(icon: "person.text.rectangle.fill", text: L("无限性格分析", "Unlimited Personality Analysis"))
                benefitRow(icon: "sparkles", text: L("优先体验新功能", "Early Access to New Features"))
            }
            .padding(16)
            .background(Color.purple.opacity(0.04))
            .cornerRadius(12)
        }
    }

    private func benefitRow(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.purple)
                .frame(width: 24)
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.primary)
        }
    }

    // MARK: - Consumable Section

    private var consumableSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("单次购买", "One-time Purchase"))
                .font(.system(size: 16, weight: .bold))

            HStack(spacing: 12) {
                ForEach(storeManager.consumableProducts, id: \.id) { product in
                    ConsumableCard(
                        product: product,
                        isSelected: selectedProduct?.id == product.id
                    ) {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedProduct = product
                        }
                    }
                }
            }
        }
    }

    // MARK: - Purchase Button

    private var purchaseButton: some View {
        Button {
            guard let product = selectedProduct else { return }
            Task {
                let success = await storeManager.purchase(product)
                if success {
                    // 消耗品处理
                    if product.id == StoreProduct.chatPack50 {
                        usageManager.addConsumable(for: product.id, amount: 50)
                    } else if product.id == StoreProduct.artSingle {
                        usageManager.addConsumable(for: product.id, amount: 1)
                    }
                    showPurchaseSuccess = true
                }
            }
        } label: {
            HStack {
                if storeManager.purchaseInProgress {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.8)
                } else {
                    Text(purchaseButtonText)
                        .font(.system(size: 17, weight: .bold))
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: selectedProduct != nil ? [.purple, .orange] : [.gray, .gray],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(16)
            .shadow(color: selectedProduct != nil ? .purple.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
        }
        .disabled(selectedProduct == nil || storeManager.purchaseInProgress)
    }

    private var purchaseButtonText: String {
        guard let product = selectedProduct else { return L("请选择方案", "Select a plan") }
        return "\(L("立即购买", "Buy Now")) \(product.displayPrice)"
    }

    // MARK: - Restore

    private var restoreButton: some View {
        Button {
            Task {
                await storeManager.restorePurchases()
                if storeManager.isPremium {
                    dismiss()
                }
            }
        } label: {
            Text(L("恢复购买", "Restore Purchases"))
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Terms

    private var termsSection: some View {
        VStack(spacing: 4) {
            Text(L("订阅将自动续期，可随时在系统设置中取消", "Subscriptions renew automatically. Cancel anytime in Settings."))
                .font(.system(size: 11))
                .foregroundColor(.gray)
            HStack(spacing: 16) {
                Link(L("使用条款", "Terms of Use"), destination: URL(string: "https://jennyjunqiuhe921.github.io/petpal_support/terms.html")!)
                Link(L("隐私政策", "Privacy Policy"), destination: URL(string: "https://jennyjunqiuhe921.github.io/petpal_support/privacy-policy.html")!)
            }
            .font(.system(size: 11))
            .foregroundColor(.gray)
        }
        .multilineTextAlignment(.center)
    }
}

// MARK: - Subscription Card

struct SubscriptionCard: View {
    let product: Product
    let isSelected: Bool
    var badge: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                // 选中指示器
                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.purple : Color.gray.opacity(0.3), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(Color.purple)
                            .frame(width: 14, height: 14)
                    }
                }

                // 名称 + 描述
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(product.displayName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.primary)

                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(Capsule())
                        }
                    }

                    Text(product.description)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                // 价格
                Text(product.displayPrice)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isSelected ? .purple : .primary)
            }
            .padding(14)
            .background(isSelected ? Color.purple.opacity(0.06) : Color.white)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.purple : Color.gray.opacity(0.15), lineWidth: isSelected ? 2 : 1)
            )
        }
    }
}

// MARK: - Consumable Card

struct ConsumableCard: View {
    let product: Product
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(product.displayName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Text(product.displayPrice)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isSelected ? .orange : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? Color.orange.opacity(0.06) : Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.orange : Color.gray.opacity(0.15), lineWidth: isSelected ? 2 : 1)
            )
        }
    }
}

#Preview {
    PaywallView(feature: .chat)
}
