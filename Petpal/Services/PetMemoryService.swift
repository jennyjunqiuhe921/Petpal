//
//  PetMemoryService.swift
//  Petpal
//
//  AI 记忆系统服务 - 集成 Supabase Edge Functions
//  - analyze-pet-visual: 图片分析生成人格
//  - chat-with-pet: 带记忆的对话
//

import Foundation
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Configuration

struct SupabaseConfig {
    static let projectURL = "https://rdimpabyudcqemefldgv.supabase.co"
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJkaW1wYWJ5dWRjcWVtZWZsZGd2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjcwMTEzNjgsImV4cCI6MjA4MjU4NzM2OH0.duSTmSl2ah4ebDE1rqIZmrJEkfq9BhGvYvaP1hkt2fQ"

    static var functionsURL: String {
        return "\(projectURL)/functions/v1"
    }

    // Edge Function 端点
    static var analyzeMindURL: String { "\(functionsURL)/analyze-pet-mind" }
    static var analyzePersonalityURL: String { "\(functionsURL)/analyze-pet-personality" }
}

// MARK: - Response Models

/// 聊天响应
struct ChatWithPetResponse: Codable {
    let success: Bool
    let reply: String?
    let petName: String?
    let memoryStatus: MemoryStatus?
    let error: String?

    enum CodingKeys: String, CodingKey {
        case success, reply, error
        case petName = "pet_name"
        case memoryStatus = "memory_status"
    }
}

struct MemoryStatus: Codable {
    let hasDynamicMemory: Bool?
    let ownerName: String?
    let relationship: String?
    let evolveTriggered: Bool?

    enum CodingKeys: String, CodingKey {
        case hasDynamicMemory = "has_dynamic_memory"
        case ownerName = "owner_name"
        case relationship
        case evolveTriggered = "evolve_triggered"
    }
}

/// 图片分析响应
struct AnalyzePetVisualResponse: Codable {
    let success: Bool
    let message: String?
    let data: AnalysisData?
    let error: String?
}

struct AnalysisData: Codable {
    let petId: String?
    let staticProfile: StaticProfile?
    let initialPersonality: String?
    let evolvedSummary: String?

    enum CodingKeys: String, CodingKey {
        case petId = "pet_id"
        case staticProfile = "static_profile"
        case initialPersonality = "initial_personality"
        case evolvedSummary = "evolved_summary"
    }
}

struct StaticProfile: Codable {
    let species: String?
    let breed: String?
    let estimatedAge: String?
    let appearance: Appearance?
    let personality: PersonalityProfile?
    let speakingStyle: SpeakingStyle?
    let analyzedAt: String?

    enum CodingKeys: String, CodingKey {
        case species, breed, appearance, personality
        case estimatedAge = "estimated_age"
        case speakingStyle = "speaking_style"
        case analyzedAt = "analyzed_at"
    }
}

struct Appearance: Codable {
    let color: String?
    let size: String?
    let features: [String]?
}

struct PersonalityProfile: Codable {
    let traits: [String]?
    let energyLevel: String?
    let sociability: String?

    enum CodingKeys: String, CodingKey {
        case traits
        case energyLevel = "energy_level"
        case sociability
    }
}

struct SpeakingStyle: Codable {
    let tone: String?
    let selfReference: String?
    let catchphrase: String?
    let personalityDescription: String?

    enum CodingKeys: String, CodingKey {
        case tone, catchphrase
        case selfReference = "self_reference"
        case personalityDescription = "personality_description"
    }
}

// MARK: - Errors
// Note: DynamicMemory 及相关模型定义在 Pet.swift 中

enum PetMemoryError: LocalizedError {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case apiError(String)
    case noResponse
    case imageProcessingFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的 API 地址"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .decodingError(let error):
            return "数据解析错误: \(error.localizedDescription)"
        case .apiError(let message):
            return message
        case .noResponse:
            return "服务器无响应"
        case .imageProcessingFailed:
            return "图片处理失败"
        }
    }

    /// 有趣的错误提示（给用户看）
    var funnyMessage: String {
        switch self {
        case .networkError:
            return "网络信号被猫咪踩断了，请检查网络~ 🐱"
        case .apiError:
            return "服务器打了个盹，请稍后再试~ 😴"
        case .imageProcessingFailed:
            return "这张照片有点模糊，再拍一张试试？📷"
        default:
            return "出了点小问题，再试一次吧~ 🐾"
        }
    }
}

// MARK: - Pet Memory Service

class PetMemoryService {
    static let shared = PetMemoryService()

    private init() {}

    // MARK: - 1. Chat with Pet (带记忆的对话)

    /// 与宠物聊天（使用 Edge Function，带长期记忆）
    /// - Parameters:
    ///   - pet: 宠物对象（用于自动同步到数据库）
    ///   - message: 用户消息
    /// - Returns: 宠物回复和记忆状态
    func chatWithPet(pet: Pet, message: String) async throws -> (reply: String, memoryStatus: MemoryStatus?) {
        guard let url = URL(string: "\(SupabaseConfig.functionsURL)/chat-with-pet") else {
            throw PetMemoryError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let ownerId = await MainActor.run { AuthManager.shared.currentUserID ?? "" }

        let tagNames = await MainActor.run { pet.personalityTags.map { $0.name } }

        var body: [String: Any] = [
            "pet_id": pet.id.uuidString,
            "user_message": message,
            "pet_name": pet.name,
            "pet_species": pet.speciesName,
            "pet_breed": pet.breed,
            "owner_id": ownerId,
            "personality_tags": tagNames
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PetMemoryError.noResponse
        }

        // Debug: 打印响应
        if let responseString = String(data: data, encoding: .utf8) {
            print("📥 chat-with-pet response: \(responseString)")
        }

        let chatResponse = try JSONDecoder().decode(ChatWithPetResponse.self, from: data)

        if !chatResponse.success {
            throw PetMemoryError.apiError(chatResponse.error ?? "Unknown error")
        }

        guard let reply = chatResponse.reply else {
            throw PetMemoryError.noResponse
        }

        return (reply, chatResponse.memoryStatus)
    }

    // MARK: - 2. Analyze Pet Visual (图片分析)

    #if canImport(UIKit)
    /// 分析宠物图片，生成性格档案
    /// - Parameters:
    ///   - petId: 宠物 UUID
    ///   - image: 宠物图片
    /// - Returns: 分析结果
    func analyzePetVisual(petId: UUID, image: UIImage) async throws -> AnalysisData {
        guard let url = URL(string: "\(SupabaseConfig.functionsURL)/analyze-pet-visual") else {
            throw PetMemoryError.invalidURL
        }

        // 压缩图片
        let compressedImage = compressImage(image, maxWidth: 1024)
        guard let imageData = compressedImage.jpegData(compressionQuality: 0.75) else {
            throw PetMemoryError.imageProcessingFailed
        }

        let base64Image = imageData.base64EncodedString()

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60 // 图片分析可能需要更长时间

        let body: [String: Any] = [
            "pet_id": petId.uuidString,
            "image_base64": base64Image
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        print("📤 Sending image to analyze-pet-visual (size: \(imageData.count) bytes)")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PetMemoryError.noResponse
        }

        // Debug: 打印响应
        if let responseString = String(data: data, encoding: .utf8) {
            print("📥 analyze-pet-visual response: \(responseString.prefix(500))...")
        }

        let analysisResponse = try JSONDecoder().decode(AnalyzePetVisualResponse.self, from: data)

        if !analysisResponse.success {
            throw PetMemoryError.apiError(analysisResponse.error ?? "分析失败")
        }

        guard let analysisData = analysisResponse.data else {
            throw PetMemoryError.noResponse
        }

        return analysisData
    }
    #endif

    // MARK: - 读心术 (analyze-pet-mind)

    #if canImport(UIKit)
    /// 读心术 - 分析宠物内心想法
    func analyzePetMind(image: UIImage, pet: Pet) async throws -> String {
        guard let url = URL(string: SupabaseConfig.analyzeMindURL) else {
            throw PetMemoryError.invalidURL
        }

        let compressedImage = compressImage(image, maxWidth: 1024)
        guard let imageData = compressedImage.jpegData(compressionQuality: 0.75) else {
            throw PetMemoryError.imageProcessingFailed
        }

        let base64String = imageData.base64EncodedString()
        let dataURI = "data:image/jpeg;base64,\(base64String)"

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let body: [String: Any] = [
            "pet_id": pet.id.uuidString,
            "image_base64": dataURI,
            "pet_name": pet.name,
            "species": pet.speciesName
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PetMemoryError.noResponse
        }

        // 详细错误日志
        if httpResponse.statusCode != 200 {
            if let responseText = String(data: data, encoding: .utf8) {
                print("❌ 读心术错误 (\(httpResponse.statusCode)): \(responseText)")
            }
            // 尝试解析错误响应
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorJson["error"] as? String {
                throw PetMemoryError.apiError(errorMessage)
            }
            throw PetMemoryError.apiError("HTTP \(httpResponse.statusCode)")
        }

        struct MindReaderResponse: Codable {
            let thought: String
            let success: Bool
            let error: String?
        }

        let mindResponse = try JSONDecoder().decode(MindReaderResponse.self, from: data)

        if !mindResponse.success {
            throw PetMemoryError.apiError(mindResponse.error ?? "读心术失败")
        }

        return mindResponse.thought
    }
    #endif

    // MARK: - 性格档案查询

    /// 从数据库查询宠物的性格档案
    /// - Parameter petId: 宠物 UUID
    /// - Returns: 性格分析结果（如果存在），否则返回 nil
    func fetchPersonalityProfile(petId: String) async throws -> PersonalityAnalysisResult? {
        guard let url = URL(string: "\(SupabaseConfig.projectURL)/rest/v1/pets?id=eq.\(petId)&select=static_profile") else {
            throw PetMemoryError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return nil
        }

        struct PetProfileResponse: Codable {
            let static_profile: StaticProfileData?

            struct StaticProfileData: Codable {
                let speaking_style: SpeakingStyleData?
                let traits: PersonalityTraits?
                let personality_type: String?

                struct SpeakingStyleData: Codable {
                    let tone: String?
                    let self_reference: String?
                    let catchphrase: String?
                }
            }
        }

        let profiles = try JSONDecoder().decode([PetProfileResponse].self, from: data)

        guard let profile = profiles.first,
              let staticProfile = profile.static_profile,
              let speakingStyle = staticProfile.speaking_style,
              let traits = staticProfile.traits,
              let personalityType = staticProfile.personality_type else {
            return nil
        }

        return PersonalityAnalysisResult(
            personality: personalityType,
            speakingStyle: speakingStyle.tone ?? "友好亲切",
            catchphrase: speakingStyle.catchphrase ?? "喵~",
            vibeDescription: "", // 数据库中没有存储，可以后续优化
            traits: traits
        )
    }

    // MARK: - 性格分析 (analyze-pet-personality)

    #if canImport(UIKit)
    /// 性格分析 - 从照片生成性格档案
    func analyzePersonality(image: UIImage, petId: String, petName: String) async throws -> PersonalityAnalysisResult {
        guard let url = URL(string: SupabaseConfig.analyzePersonalityURL) else {
            throw PetMemoryError.invalidURL
        }

        let compressedImage = compressImage(image, maxWidth: 1024)
        guard let imageData = compressedImage.jpegData(compressionQuality: 0.75) else {
            throw PetMemoryError.imageProcessingFailed
        }

        let base64String = imageData.base64EncodedString()
        let dataURI = "data:image/jpeg;base64,\(base64String)"

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        let body: [String: Any] = [
            "pet_id": petId,
            "image_base64": dataURI,
            "pet_name": petName
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PetMemoryError.noResponse
        }

        // 详细错误日志
        if httpResponse.statusCode != 200 {
            if let responseText = String(data: data, encoding: .utf8) {
                print("❌ 性格分析错误 (\(httpResponse.statusCode)): \(responseText)")
            }
            // 尝试解析错误响应
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = errorJson["error"] as? String {
                throw PetMemoryError.apiError(errorMessage)
            }
            throw PetMemoryError.apiError("HTTP \(httpResponse.statusCode)")
        }

        struct PersonalityResponse: Codable {
            let personality: String
            let speakingStyle: SpeakingStyleResponse
            let traits: PersonalityTraits
            let vibeDescription: String
            let success: Bool
            let error: String?

            enum CodingKeys: String, CodingKey {
                case personality, traits, success, error
                case speakingStyle = "speaking_style"
                case vibeDescription = "vibe_description"
            }
        }

        struct SpeakingStyleResponse: Codable {
            let tone: String
            let selfReference: String
            let catchphrase: String

            enum CodingKeys: String, CodingKey {
                case tone, catchphrase
                case selfReference = "self_reference"
            }
        }

        let personalityResponse = try JSONDecoder().decode(PersonalityResponse.self, from: data)

        if !personalityResponse.success {
            throw PetMemoryError.apiError(personalityResponse.error ?? "性格分析失败")
        }

        return PersonalityAnalysisResult(
            personality: personalityResponse.personality,
            speakingStyle: personalityResponse.speakingStyle.tone,
            catchphrase: personalityResponse.speakingStyle.catchphrase,
            vibeDescription: personalityResponse.vibeDescription,
            traits: personalityResponse.traits
        )
    }
    #endif

    // MARK: - Helper Methods

    #if canImport(UIKit)
    /// 压缩图片
    private func compressImage(_ image: UIImage, maxWidth: CGFloat) -> UIImage {
        let originalWidth = image.size.width
        let originalHeight = image.size.height

        if originalWidth <= maxWidth {
            return image
        }

        let scale = maxWidth / originalWidth
        let newHeight = originalHeight * scale
        let newSize = CGSize(width: maxWidth, height: newHeight)

        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return resizedImage ?? image
    }
    #endif
}

// MARK: - Convenience Extensions

extension PetMemoryService {

    /// 简化版聊天接口（只返回回复文本）
    func chat(pet: Pet, message: String) async throws -> String {
        let (reply, _) = try await chatWithPet(pet: pet, message: message)
        return reply
    }

}
