//
//  LanguageManager.swift
//  Petpal
//
//  App 内语言管理器 — 支持中英文切换
//

import SwiftUI
import Combine

enum AppLanguage: String, CaseIterable {
    case zh = "zh"
    case en = "en"

    var displayName: String {
        switch self {
        case .zh: return "简体中文"
        case .en: return "English"
        }
    }
}

@MainActor
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()

    @AppStorage("appLanguage") var currentLanguage: String = {
        let preferred = Locale.preferredLanguages.first ?? "zh"
        return preferred.hasPrefix("zh") ? "zh" : "en"
    }()

    var language: AppLanguage {
        get { AppLanguage(rawValue: currentLanguage) ?? .zh }
        set {
            currentLanguage = newValue.rawValue
            objectWillChange.send()
        }
    }

    var isEnglish: Bool { language == .en }
    var isChinese: Bool { language == .zh }

    private init() {}
}

// MARK: - Localized String Helper

/// Usage: L("首页", "Home")
/// Nonisolated so it can be called from any context (e.g. LocalizedError)
func L(_ zh: String, _ en: String) -> String {
    let lang = UserDefaults.standard.string(forKey: "appLanguage") ?? "zh"
    return lang == "en" ? en : zh
}
