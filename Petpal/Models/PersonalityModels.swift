//
//  PersonalityModels.swift
//  Petpal
//
//  性格分析数据模型
//
//  ⚠️ 注意：性格分析功能已迁移到 Edge Functions
//  这些模型保留用于 UI 显示，实际分析逻辑在 Supabase Edge Function 中
//

import Foundation

/// 性格分析结果
struct PersonalityAnalysisResult {
    /// 性格类型（例如 "ENFP - 活泼的探险家"）
    let personality: String

    /// 说话风格描述
    let speakingStyle: String

    /// 口头禅
    let catchphrase: String

    /// AI 评语/氛围描述
    let vibeDescription: String

    /// 性格特质评分
    let traits: PersonalityTraits
}

/// 性格特质评分（1-5 星）
struct PersonalityTraits {
    /// 攻击力（1-5）
    let attack: Int

    /// 贪吃度（1-5）
    let foodie: Int

    /// 活力值（1-5）
    let energy: Int

    /// 粘人度（1-5）
    let clingy: Int

    /// 智商（1-5）
    let smart: Int

    /// 验证评分范围（1-5）
    var isValid: Bool {
        [attack, foodie, energy, clingy, smart].allSatisfy { $0 >= 1 && $0 <= 5 }
    }
}

// MARK: - Codable Support (用于与 Edge Function 交互)

extension PersonalityAnalysisResult: Codable {
    enum CodingKeys: String, CodingKey {
        case personality
        case speakingStyle = "speaking_style"
        case catchphrase
        case vibeDescription = "vibe_description"
        case traits
    }
}

extension PersonalityTraits: Codable {
    enum CodingKeys: String, CodingKey {
        case attack, foodie, energy, clingy, smart
    }
}
