//
//  StoreManager.swift
//  Petpal
//
//  StoreKit 2 单例 — 管理内购产品、购买流程、权益检查
//

import Foundation
import StoreKit
import SwiftUI
import Combine

// MARK: - Product ID 定义

enum StoreProduct {
    static let premiumMonthly    = "com.petpal.premium.monthly"      // 月卡 ¥30
    static let premiumAutoRenew  = "com.petpal.premium.autorenew"    // 连续包月 ¥18
    static let premiumAnnual     = "com.petpal.premium.annual"       // 年卡 ¥68
    static let artSingle         = "com.petpal.art.single"           // 艺术照单张 ¥6
    static let chatPack50        = "com.petpal.chat.50pack"          // 聊天50条包 ¥12

    static let subscriptionIDs: Set<String> = [
        premiumMonthly, premiumAutoRenew, premiumAnnual
    ]

    static let consumableIDs: Set<String> = [
        artSingle, chatPack50
    ]

    static let allIDs: Set<String> = subscriptionIDs.union(consumableIDs)
}

// MARK: - StoreManager

@MainActor
final class StoreManager: ObservableObject {

    static let shared = StoreManager()

    // MARK: Published

    @Published var products: [Product] = []
    @Published var isPremium: Bool = false
    @Published var currentSubscription: Product? = nil
    @Published var expirationDate: Date? = nil
    @Published var purchaseInProgress: Bool = false
    @Published var purchaseError: String? = nil

    // MARK: Private

    private var updateListenerTask: Task<Void, Never>? = nil

    // MARK: Init

    private init() {
        updateListenerTask = listenForTransactionUpdates()
        Task { await loadProducts() }
        Task { await refreshPurchaseStatus() }
    }

    deinit {
        updateListenerTask?.cancel()
    }

    // MARK: - Load Products

    func loadProducts() async {
        do {
            let storeProducts = try await Product.products(for: StoreProduct.allIDs)
            // 按价格排序：订阅在前，消耗品在后
            products = storeProducts.sorted { a, b in
                if StoreProduct.subscriptionIDs.contains(a.id) && !StoreProduct.subscriptionIDs.contains(b.id) {
                    return true
                }
                if !StoreProduct.subscriptionIDs.contains(a.id) && StoreProduct.subscriptionIDs.contains(b.id) {
                    return false
                }
                return a.price < b.price
            }
        } catch {
            print("⚠️ [StoreManager] 加载产品失败: \(error)")
        }
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async -> Bool {
        purchaseInProgress = true
        purchaseError = nil

        do {
            let result = try await product.purchase()

            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await handleTransaction(transaction, productID: product.id, jwsRepresentation: verification.jwsRepresentation)
                await transaction.finish()
                purchaseInProgress = false
                return true

            case .userCancelled:
                purchaseInProgress = false
                return false

            case .pending:
                purchaseInProgress = false
                purchaseError = "购买正在等待确认"
                return false

            @unknown default:
                purchaseInProgress = false
                return false
            }
        } catch {
            purchaseInProgress = false
            purchaseError = "购买失败: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Restore Purchases

    func restorePurchases() async {
        try? await AppStore.sync()
        await refreshPurchaseStatus()
    }

    // MARK: - Check Entitlement

    func refreshPurchaseStatus() async {
        var hasActiveSubscription = false
        var activeProduct: Product? = nil
        var expDate: Date? = nil

        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }

            if StoreProduct.subscriptionIDs.contains(transaction.productID) {
                hasActiveSubscription = true
                activeProduct = products.first { $0.id == transaction.productID }
                expDate = transaction.expirationDate
            }
        }

        isPremium = hasActiveSubscription
        currentSubscription = activeProduct
        expirationDate = expDate
    }

    // MARK: - Subscription Products (filtered)

    var subscriptionProducts: [Product] {
        products.filter { StoreProduct.subscriptionIDs.contains($0.id) }
    }

    var consumableProducts: [Product] {
        products.filter { StoreProduct.consumableIDs.contains($0.id) }
    }

    // MARK: - Helpers

    /// 产品显示名称
    func displayName(for productID: String) -> String {
        switch productID {
        case StoreProduct.premiumMonthly:   return "月卡"
        case StoreProduct.premiumAutoRenew: return "连续包月"
        case StoreProduct.premiumAnnual:    return "年卡"
        case StoreProduct.artSingle:        return "艺术照 x1"
        case StoreProduct.chatPack50:       return "聊天 50条"
        default: return productID
        }
    }

    /// 产品推荐标签
    func badge(for productID: String) -> String? {
        switch productID {
        case StoreProduct.premiumAutoRenew: return "最划算"
        case StoreProduct.premiumAnnual:    return "省68%"
        default: return nil
        }
    }

    // MARK: - Private

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value):
            return value
        case .unverified(_, let error):
            throw error
        }
    }

    private func handleTransaction(_ transaction: StoreKit.Transaction, productID: String, jwsRepresentation: String) async {
        if StoreProduct.subscriptionIDs.contains(productID) {
            isPremium = true
            currentSubscription = products.first { $0.id == productID }
            expirationDate = transaction.expirationDate
        } else if StoreProduct.consumableIDs.contains(productID) {
            let amount = productID == StoreProduct.chatPack50 ? 50 : 1
            UsageManager.shared.addConsumable(for: productID, amount: amount)
        }

        // 同步到 Supabase（后台执行，不阻塞）
        let jws = jwsRepresentation
        Task.detached { [weak self] in
            await self?.syncTransactionToServer(jws: jws)
        }
    }

    /// 将交易同步到 Supabase verify-receipt Edge Function（发送 JWS 进行服务端验证）
    private func syncTransactionToServer(jws: String) async {
        guard let userID = await MainActor.run(body: { AuthManager.shared.currentUserID }) else { return }

        guard let url = URL(string: "\(SupabaseConfig.functionsURL)/verify-receipt") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "jws_representation": jws,
            "user_id": userID
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                print("✅ [StoreManager] 交易已同步到服务端（JWS 验证）")
            } else {
                print("⚠️ [StoreManager] 同步交易失败，HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
            }
        } catch {
            print("⚠️ [StoreManager] 同步交易网络错误: \(error)")
        }
    }

    /// 监听交易更新（续订、退款等）
    private func listenForTransactionUpdates() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self = self else { break }
                let jws = result.jwsRepresentation
                if let transaction = try? await MainActor.run(body: { try self.checkVerified(result) }) {
                    await MainActor.run {
                        Task {
                            await self.handleTransaction(transaction, productID: transaction.productID, jwsRepresentation: jws)
                            await transaction.finish()
                        }
                    }
                }
            }
        }
    }
}
