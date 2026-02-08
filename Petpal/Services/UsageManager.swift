//
//  UsageManager.swift
//  Petpal
//
//  用量追踪单例 — UserDefaults 本地计数 + Supabase 同步
//

import Foundation
import SwiftUI
import Combine

// MARK: - Feature 定义

enum PetpalFeature: String, CaseIterable {
    case chat        = "chat"
    case mindReader  = "mind_reader"
    case petArt      = "pet_art"
    case personality = "personality"

    var displayName: String {
        switch self {
        case .chat:        return "AI 聊天"
        case .mindReader:  return "读心术"
        case .petArt:      return "艺术照"
        case .personality: return "性格分析"
        }
    }

    var icon: String {
        switch self {
        case .chat:        return "bubble.left.and.bubble.right.fill"
        case .mindReader:  return "brain.head.profile"
        case .petArt:      return "paintpalette.fill"
        case .personality: return "person.text.rectangle.fill"
        }
    }
}

// MARK: - Free Tier Limits

struct FreeTierLimit {
    let daily: Int?     // 每日限制（nil = 无每日限制）
    let weekly: Int?    // 每周限制（nil = 无每周限制）
    let perPet: Int?    // 每只宠物限制（nil = 无此限制）

    static let chat        = FreeTierLimit(daily: 3,   weekly: nil, perPet: nil)
    static let mindReader  = FreeTierLimit(daily: 1,   weekly: nil, perPet: nil)
    static let petArt      = FreeTierLimit(daily: nil, weekly: 1,   perPet: nil)
    static let personality = FreeTierLimit(daily: nil, weekly: nil, perPet: 1)

    static func limit(for feature: PetpalFeature) -> FreeTierLimit {
        switch feature {
        case .chat:        return .chat
        case .mindReader:  return .mindReader
        case .petArt:      return .petArt
        case .personality: return .personality
        }
    }
}

// MARK: - Premium Limits

struct PremiumLimit {
    static let chatDaily = Int.max       // 无限
    static let mindReaderDaily = Int.max // 无限
    static let petArtDaily = 3           // 3张/天
    static let personalityPerPet = Int.max // 无限
}

// MARK: - UsageManager

@MainActor
final class UsageManager: ObservableObject {

    static let shared = UsageManager()

    // MARK: Published

    @Published var todayUsage: [PetpalFeature: Int] = [:]

    // MARK: Private

    private let defaults = UserDefaults.standard
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return f
    }()

    private var weekFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-'W'ww"
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return f
    }()

    // MARK: Init

    private init() {
        refreshLocalCounts()
    }

    // MARK: - Check If Feature Can Be Used

    /// 检查用户是否可以使用某功能
    /// - Parameters:
    ///   - feature: 功能类型
    ///   - petId: 宠物 ID（性格分析时需要）
    /// - Returns: (可以使用, 已用次数, 总限制)
    func canUse(_ feature: PetpalFeature, petId: String? = nil) -> (allowed: Bool, used: Int, limit: Int) {
        let isPremium = StoreManager.shared.isPremium

        if isPremium {
            return checkPremiumLimit(feature)
        } else {
            return checkFreeLimit(feature, petId: petId)
        }
    }

    // MARK: - Record Usage

    /// 记录一次使用
    func recordUsage(_ feature: PetpalFeature, petId: String? = nil) {
        // 1. 本地计数 +1
        incrementLocalCount(feature, petId: petId)

        // 2. 刷新 published 数据
        refreshLocalCounts()

        // 3. 后台同步到 Supabase
        Task.detached {
            await Self.syncUsageToServer(feature: feature)
        }
    }

    // MARK: - Usage Description for Paywall

    /// 获取用量描述文案
    func usageDescription(_ feature: PetpalFeature, petId: String? = nil) -> String {
        let (_, used, limit) = canUse(feature, petId: petId)
        let isPremium = StoreManager.shared.isPremium

        if isPremium {
            if limit == Int.max {
                return "会员无限使用"
            }
            return "今日已用 \(used)/\(limit) 次"
        }

        let freeLimit = FreeTierLimit.limit(for: feature)
        if let daily = freeLimit.daily {
            return "今日已用 \(used)/\(daily) 次（免费额度）"
        } else if let weekly = freeLimit.weekly {
            let weekUsed = getWeeklyCount(feature)
            return "本周已用 \(weekUsed)/\(weekly) 次（免费额度）"
        } else if freeLimit.perPet != nil {
            return used > 0 ? "已分析过（免费额度已用）" : "免费额度 1 次"
        }
        return ""
    }

    // MARK: - Refresh

    func refreshLocalCounts() {
        for feature in PetpalFeature.allCases {
            todayUsage[feature] = getDailyCount(feature)
        }
    }

    // MARK: - Private: Local Counting

    private func dailyKey(_ feature: PetpalFeature) -> String {
        let today = dateFormatter.string(from: Date())
        let userId = AuthManager.shared.currentUserID ?? "anonymous"
        return "usage_\(userId)_\(feature.rawValue)_\(today)"
    }

    private func weeklyKey(_ feature: PetpalFeature) -> String {
        let week = weekFormatter.string(from: Date())
        let userId = AuthManager.shared.currentUserID ?? "anonymous"
        return "usage_\(userId)_\(feature.rawValue)_\(week)"
    }

    private func perPetKey(_ feature: PetpalFeature, petId: String) -> String {
        let userId = AuthManager.shared.currentUserID ?? "anonymous"
        return "usage_\(userId)_\(feature.rawValue)_pet_\(petId)"
    }

    private func getDailyCount(_ feature: PetpalFeature) -> Int {
        defaults.integer(forKey: dailyKey(feature))
    }

    private func getWeeklyCount(_ feature: PetpalFeature) -> Int {
        defaults.integer(forKey: weeklyKey(feature))
    }

    private func getPerPetCount(_ feature: PetpalFeature, petId: String) -> Int {
        defaults.integer(forKey: perPetKey(feature, petId: petId))
    }

    private func incrementLocalCount(_ feature: PetpalFeature, petId: String? = nil) {
        // 每日计数
        let dKey = dailyKey(feature)
        defaults.set(defaults.integer(forKey: dKey) + 1, forKey: dKey)

        // 每周计数
        let wKey = weeklyKey(feature)
        defaults.set(defaults.integer(forKey: wKey) + 1, forKey: wKey)

        // 每宠物计数
        if let petId = petId {
            let pKey = perPetKey(feature, petId: petId)
            defaults.set(defaults.integer(forKey: pKey) + 1, forKey: pKey)
        }
    }

    // MARK: - Private: Limit Checks

    private func checkFreeLimit(_ feature: PetpalFeature, petId: String?) -> (Bool, Int, Int) {
        let freeLimit = FreeTierLimit.limit(for: feature)

        // 检查消耗品余额（聊天包、艺术照单张）
        let extraBalance = getConsumableBalance(for: feature)

        if let daily = freeLimit.daily {
            let used = getDailyCount(feature)
            let totalLimit = daily + extraBalance
            return (used < totalLimit, used, totalLimit)
        }

        if let weekly = freeLimit.weekly {
            let used = getWeeklyCount(feature)
            let totalLimit = weekly + extraBalance
            return (used < totalLimit, used, totalLimit)
        }

        if let perPet = freeLimit.perPet, let petId = petId {
            let used = getPerPetCount(feature, petId: petId)
            let totalLimit = perPet + extraBalance
            return (used < totalLimit, used, totalLimit)
        }

        return (true, 0, Int.max)
    }

    private func checkPremiumLimit(_ feature: PetpalFeature) -> (Bool, Int, Int) {
        switch feature {
        case .chat:
            let used = getDailyCount(feature)
            return (true, used, PremiumLimit.chatDaily)
        case .mindReader:
            let used = getDailyCount(feature)
            return (true, used, PremiumLimit.mindReaderDaily)
        case .petArt:
            let used = getDailyCount(feature)
            return (used < PremiumLimit.petArtDaily, used, PremiumLimit.petArtDaily)
        case .personality:
            return (true, 0, PremiumLimit.personalityPerPet)
        }
    }

    /// 获取消耗品余额（本地缓存）
    private func getConsumableBalance(for feature: PetpalFeature) -> Int {
        let userId = AuthManager.shared.currentUserID ?? "anonymous"
        switch feature {
        case .chat:
            return defaults.integer(forKey: "consumable_\(userId)_chat_balance")
        case .petArt:
            return defaults.integer(forKey: "consumable_\(userId)_art_balance")
        default:
            return 0
        }
    }

    /// 扣减消耗品余额
    func deductConsumable(for feature: PetpalFeature) {
        let userId = AuthManager.shared.currentUserID ?? "anonymous"
        let key: String
        switch feature {
        case .chat:    key = "consumable_\(userId)_chat_balance"
        case .petArt:  key = "consumable_\(userId)_art_balance"
        default: return
        }
        let current = defaults.integer(forKey: key)
        if current > 0 {
            defaults.set(current - 1, forKey: key)
        }
    }

    /// 增加消耗品余额（购买后调用）
    func addConsumable(for productID: String, amount: Int) {
        let userId = AuthManager.shared.currentUserID ?? "anonymous"
        switch productID {
        case StoreProduct.chatPack50:
            let key = "consumable_\(userId)_chat_balance"
            defaults.set(defaults.integer(forKey: key) + amount, forKey: key)
        case StoreProduct.artSingle:
            let key = "consumable_\(userId)_art_balance"
            defaults.set(defaults.integer(forKey: key) + amount, forKey: key)
        default: break
        }
    }

    // MARK: - Server Sync

    private static func syncUsageToServer(feature: PetpalFeature) async {
        guard let userID = await MainActor.run(body: { AuthManager.shared.currentUserID }) else { return }

        guard let url = URL(string: "https://rdimpabyudcqemefldgv.supabase.co/rest/v1/user_usage") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "user_id": userID,
            "feature": feature.rawValue
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            if statusCode >= 200 && statusCode < 300 {
                print("✅ [UsageManager] 用量已同步 (\(feature.rawValue))")
            } else {
                print("⚠️ [UsageManager] 同步失败 HTTP \(statusCode)")
            }
        } catch {
            print("⚠️ [UsageManager] 同步网络错误: \(error)")
        }
    }
}
