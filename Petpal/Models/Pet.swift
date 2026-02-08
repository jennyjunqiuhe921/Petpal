//
//  Pet.swift
//  Petpal
//
//  Created by Claude on 2026/1/7.
//

import Foundation
import SwiftUI
import Combine

// MARK: - 宠物性别
enum PetGender: String, Codable, CaseIterable {
    case male = "公"
    case female = "母"

    var icon: String {
        switch self {
        case .male: return "♂"
        case .female: return "♀"
        }
    }

    var color: Color {
        switch self {
        case .male: return .blue
        case .female: return .pink
        }
    }
}

// MARK: - 宠物类型
enum PetType: String, Codable, CaseIterable {
    case dog = "狗狗"
    case cat = "猫咪"
    case other = "其他"

    var icon: String {
        switch self {
        case .dog: return "dog.fill"
        case .cat: return "cat.fill"
        case .other: return "pawprint.fill"
        }
    }
}

// MARK: - 性格标签
struct PersonalityTag: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }

    static let availableTags: [PersonalityTag] = [
        PersonalityTag(name: "胆小"),
        PersonalityTag(name: "粘人"),
        PersonalityTag(name: "活泼"),
        PersonalityTag(name: "温顺"),
        PersonalityTag(name: "独立"),
        PersonalityTag(name: "好奇"),
        PersonalityTag(name: "贪吃"),
        PersonalityTag(name: "爱叫"),
        PersonalityTag(name: "护主"),
        PersonalityTag(name: "怕生")
    ]
}

// MARK: - 动态记忆（AI 记忆系统）
struct DynamicMemory: Codable {
    var ownerName: String?
    var likes: [String]?
    var dislikes: [String]?
    var relationshipLevel: String?
    var familyMembers: [FamilyMember]?
    var otherPets: [OtherPet]?
    var importantEvents: [ImportantEvent]?
    var dailyRoutine: DailyRoutine?

    enum CodingKeys: String, CodingKey {
        case ownerName = "owner_name"
        case likes, dislikes
        case relationshipLevel = "relationship_level"
        case familyMembers = "family_members"
        case otherPets = "other_pets"
        case importantEvents = "important_events"
        case dailyRoutine = "daily_routine"
    }
}

struct FamilyMember: Codable {
    let name: String?
    let role: String?
}

struct OtherPet: Codable {
    let name: String?
    let species: String?
}

struct ImportantEvent: Codable {
    let date: String?
    let event: String?
}

struct DailyRoutine: Codable {
    let feedingTime: String?
    let walkTime: String?

    enum CodingKeys: String, CodingKey {
        case feedingTime = "feeding_time"
        case walkTime = "walk_time"
    }
}

// MARK: - 宠物模型
struct Pet: Identifiable, Codable {
    let id: UUID
    var userId: UUID?  // Supabase user ID
    var name: String
    var species: String?  // 物种 (从数据库同步)
    var petType: PetType
    var breed: String
    var birthDate: Date?  // 生日
    var avatarName: String  // SF Symbol 名称或图片名
    var avatar: String?  // Supabase 存储的头像 URL
    var weight: Double
    var gender: PetGender
    var isNeutered: Bool
    var personalityTags: [PersonalityTag]
    var days: Int // 陪伴天数
    var weightData: [WeightEntry]
    var diet: [String] // 饮食标签
    var tasks: [PetTask]
    var createdAt: Date

    // AI 性格档案字段
    var staticProfile: String?  // JSON 格式的静态档案
    var initialPersonality: String?  // 初始人格（首次分析结果）
    var evolvedSummary: String?  // 演化后的性格总结
    var knowledgeBase: String?  // 知识库（条目式事实）
    var dynamicMemory: DynamicMemory?  // 结构化动态记忆
    var aiPersonalitySummary: String?  // MBTI 类型
    var aiSpeakingStyle: String?  // 说话风格
    var aiCatchphrase: String?  // 口头禅

    init(
        id: UUID = UUID(),
        userId: UUID? = nil,
        name: String,
        species: String? = nil,
        petType: PetType = .dog,
        breed: String,
        birthDate: Date? = nil,
        avatarName: String = "pawprint.fill",
        avatar: String? = nil,
        weight: Double = 0,
        gender: PetGender = .male,
        isNeutered: Bool = false,
        personalityTags: [PersonalityTag] = [],
        days: Int = 0,
        weightData: [WeightEntry] = [],
        diet: [String] = [],
        tasks: [PetTask] = [],
        createdAt: Date = Date(),
        staticProfile: String? = nil,
        initialPersonality: String? = nil,
        evolvedSummary: String? = nil,
        knowledgeBase: String? = nil,
        dynamicMemory: DynamicMemory? = nil,
        aiPersonalitySummary: String? = nil,
        aiSpeakingStyle: String? = nil,
        aiCatchphrase: String? = nil
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.species = species
        self.petType = petType
        self.breed = breed
        self.birthDate = birthDate
        self.avatarName = avatarName
        self.avatar = avatar
        self.weight = weight
        self.gender = gender
        self.isNeutered = isNeutered
        self.personalityTags = personalityTags
        self.days = days
        self.weightData = weightData
        self.diet = diet
        self.tasks = tasks
        self.createdAt = createdAt
        self.staticProfile = staticProfile
        self.initialPersonality = initialPersonality
        self.evolvedSummary = evolvedSummary
        self.knowledgeBase = knowledgeBase
        self.dynamicMemory = dynamicMemory
        self.aiPersonalitySummary = aiPersonalitySummary
        self.aiSpeakingStyle = aiSpeakingStyle
        self.aiCatchphrase = aiCatchphrase
    }

    // MARK: - 物种信息

    /// 物种名称（优先根据 avatarName 推导，确保图标和文案一致）
    var speciesName: String {
        // 优先根据头像图标判断，避免 petType 和头像不匹配
        switch avatarName {
        case "dog.fill":   return "狗"
        case "cat.fill":   return "猫"
        case "bird.fill":  return "鸟"
        case "fish.fill":  return "鱼"
        case "hare.fill":  return "兔子"
        default:
            // 头像无法判断时，降级到 petType
            switch petType {
            case .dog: return "狗"
            case .cat: return "猫"
            case .other: return "其他"
            }
        }
    }

    /// 进入对话时的欢迎语
    var greetingMessage: String {
        switch speciesName {
        case "狗":   return "汪汪！主人来找我玩啦！"
        case "猫":   return "喵~ 有什么事找本喵？"
        case "鸟":   return "咯咯~ 主人来了！快来逗我玩！"
        case "鱼":   return "咕咕~ 主人来看本鱼啦~"
        case "兔子": return "嘟嘟~ 主人来了！好久不见~"
        default:     return "嘿~ 主人来找我啦！"
        }
    }

    /// 聊天页快捷回复
    var quickReplies: [String] {
        switch speciesName {
        case "狗":   return ["你开心吗？", "想出去玩吗？", "饿了吗？", "你最喜欢什么？"]
        case "猫":   return ["你在想什么？", "要吃零食吗？", "今天心情好吗？", "你爱我吗？"]
        case "鸟":   return ["你想飞吗？", "要吃种子吗？", "今天唱歌了吗？", "你会说话吗？"]
        case "鱼":   return ["水好吗？", "饿了吗？", "今天开心吗？", "你在想什么？"]
        case "兔子": return ["你在啃什么？", "想跳跳吗？", "饿了吗？", "今天开心吗？"]
        default:     return ["你开心吗？", "饿了吗？", "今天心情好吗？", "你喜欢什么？"]
        }
    }

    /// 宠物自称（用于 prompt）
    var selfReference: String {
        switch speciesName {
        case "狗":   return "本汪"
        case "猫":   return "本喵"
        case "鸟":   return "本鸟"
        case "鱼":   return "本鱼"
        case "兔子": return "本兔"
        default:     return "本宠"
        }
    }

    /// 说话语气描述（用于 prompt）
    var toneDescription: String {
        switch speciesName {
        case "狗":   return "热情憨憨"
        case "猫":   return "高冷傲娇"
        case "鸟":   return "活泼欢快"
        case "鱼":   return "悠闲淡定"
        case "兔子": return "温顺可爱"
        default:     return "友好亲切"
        }
    }

    /// 网络出错时的趣味消息
    var errorMessage: String {
        switch speciesName {
        case "狗":   return "汪... 网络好像有问题，等下再试试~"
        case "猫":   return "喵呜... 信号不太好，等下再聊吧~"
        case "鸟":   return "咯咯... 信号飞走了，等下再来~"
        case "鱼":   return "咕咕... 网络好像断了，等下再试~"
        case "兔子": return "嘟嘟... 信号好像不太好，等下再聊~"
        default:     return "嘿... 网络好像有点卡，等下再试试~"
        }
    }
}

// MARK: - 体重记录
struct WeightEntry: Identifiable, Codable {
    let id: UUID
    var month: String
    var weight: Double

    init(id: UUID = UUID(), month: String, weight: Double) {
        self.id = id
        self.month = month
        self.weight = weight
    }
}

// MARK: - 宠物任务
struct PetTask: Identifiable, Codable {
    let id: UUID
    var title: String
    var time: String
    var done: Bool

    init(id: UUID = UUID(), title: String, time: String, done: Bool = false) {
        self.id = id
        self.title = title
        self.time = time
        self.done = done
    }
}

// MARK: - 宠物管理器
@MainActor
class PetManager: ObservableObject {
    static let shared = PetManager()

    @Published var pets: [Pet] = []

    /// 当前用户 ID，决定存储 key
    private var currentUserId: String?

    /// 存储 key 按用户隔离；未登录时用兜底 key
    private var storageKey: String {
        if let uid = currentUserId {
            return "savedPets_\(uid)"
        }
        return "savedPets_anonymous"
    }

    private init() {
        // 启动时不 load，等 AuthManager 调用 switchUser 后再加载
    }

    // MARK: - 用户切换

    /// 登录/退出时调用，切换存储上下文
    func switchUser(_ userId: String?) {
        currentUserId = userId
        if userId != nil {
            loadPets()
        } else {
            pets = []
        }
    }

    // MARK: - 添加宠物
    func addPet(_ pet: Pet) {
        pets.append(pet)
        savePets()
    }

    // MARK: - 删除宠物
    func deletePet(_ pet: Pet) {
        pets.removeAll { $0.id == pet.id }
        savePets()
    }

    // MARK: - 更新宠物
    func updatePet(_ pet: Pet) {
        if let index = pets.firstIndex(where: { $0.id == pet.id }) {
            pets[index] = pet
            savePets()
        }
    }

    // MARK: - 持久化存储
    private func savePets() {
        if let encoded = try? JSONEncoder().encode(pets) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    private func loadPets() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([Pet].self, from: data) {
            pets = decoded
        } else {
            pets = []
        }
    }
}

// MARK: - Mock Data (用于预览和测试)
extension Pet {
    static let mockData: [Pet] = [
        Pet(
            name: "Momo",
            petType: .dog,
            breed: "金毛寻回犬",
            avatarName: "dog.fill",
            weight: 30.5,
            gender: .male,
            isNeutered: true,
            personalityTags: [PersonalityTag(name: "活泼"), PersonalityTag(name: "粘人")],
            days: 365,
            weightData: [
                WeightEntry(month: "1月", weight: 28),
                WeightEntry(month: "2月", weight: 29),
                WeightEntry(month: "3月", weight: 29.5),
                WeightEntry(month: "4月", weight: 30),
                WeightEntry(month: "5月", weight: 30.2),
                WeightEntry(month: "6月", weight: 30.5)
            ],
            diet: ["对鸡肉过敏", "爱吃冻干", "每天两顿"],
            tasks: [
                PetTask(title: "今日需喂食心脏处方粮", time: "08:00", done: false),
                PetTask(title: "距离下次驱虫还有 3 天", time: "待办", done: false)
            ]
        ),
        Pet(
            name: "Oreo",
            petType: .cat,
            breed: "英短蓝白",
            avatarName: "cat.fill",
            weight: 4.5,
            gender: .female,
            isNeutered: true,
            personalityTags: [PersonalityTag(name: "胆小"), PersonalityTag(name: "独立")],
            days: 128,
            weightData: [
                WeightEntry(month: "1月", weight: 3.5),
                WeightEntry(month: "2月", weight: 3.8),
                WeightEntry(month: "3月", weight: 4.0),
                WeightEntry(month: "4月", weight: 4.2),
                WeightEntry(month: "5月", weight: 4.3),
                WeightEntry(month: "6月", weight: 4.5)
            ],
            diet: ["玻璃胃", "只吃鱼肉", "需化毛膏"],
            tasks: [
                PetTask(title: "喂化毛膏", time: "20:00", done: false)
            ]
        )
    ]
}
