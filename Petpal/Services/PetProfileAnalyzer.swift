//
//  PetProfileAnalyzer.swift
//  Petpal
//
//  宠物档案分析服务 - 调用 Edge Function 分析宠物图片
//

import Foundation
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

// MARK: - 分析结果模型

struct PetAnalysisResult: Codable {
    let success: Bool
    let message: String?
    let data: PetAnalysisData?
    let error: String?
}

struct PetAnalysisData: Codable {
    let petId: String
    let staticProfile: PetStaticProfile
    let evolvedSummary: String

    enum CodingKeys: String, CodingKey {
        case petId = "pet_id"
        case staticProfile = "static_profile"
        case evolvedSummary = "evolved_summary"
    }
}

struct PetStaticProfile: Codable {
    let species: String
    let breed: String
    let estimatedAge: String
    let appearance: PetAppearance
    let personality: PetPersonality
    let speakingStyle: PetSpeakingStyle
    let analyzedAt: String

    enum CodingKeys: String, CodingKey {
        case species, breed, appearance, personality
        case estimatedAge = "estimated_age"
        case speakingStyle = "speaking_style"
        case analyzedAt = "analyzed_at"
    }
}

struct PetAppearance: Codable {
    let color: String
    let size: String
    let features: [String]
}

struct PetPersonality: Codable {
    let traits: [String]
    let energyLevel: String
    let sociability: String

    enum CodingKeys: String, CodingKey {
        case traits
        case energyLevel = "energy_level"
        case sociability
    }
}

struct PetSpeakingStyle: Codable {
    let tone: String
    let catchphrase: String
    let personalityDescription: String

    enum CodingKeys: String, CodingKey {
        case tone, catchphrase
        case personalityDescription = "personality_description"
    }
}

// MARK: - 分析服务

class PetProfileAnalyzer {

    // Supabase 配置
    private static let supabaseUrl = "https://rdimpabyudcqemefldgv.supabase.co"
    private static let supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJkaW1wYWJ5dWRjcWVtZWZsZGd2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjcwMTEzNjgsImV4cCI6MjA4MjU4NzM2OH0.duSTmSl2ah4ebDE1rqIZmrJEkfq9BhGvYvaP1hkt2fQ"

    /// 分析宠物图片并更新档案
    ///
    /// - Parameters:
    ///   - image: 宠物图片
    ///   - petId: 宠物 ID
    ///   - accessToken: 用户的访问令牌（从 Auth 获取）
    /// - Returns: 分析结果
    static func analyzePetImage(
        image: UIImage,
        petId: String,
        accessToken: String
    ) async throws -> PetAnalysisResult {

        // 1. 压缩并转换图片为 Base64
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw AnalyzerError.imageConversionFailed
        }
        let base64String = imageData.base64EncodedString()

        // 2. 构建请求
        let url = URL(string: "\(supabaseUrl)/functions/v1/analyze-pet-visual")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(supabaseAnonKey, forHTTPHeaderField: "apikey")

        let body: [String: Any] = [
            "pet_id": petId,
            "image_base64": base64String
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        // 3. 发送请求
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AnalyzerError.invalidResponse
        }

        // 4. 解析响应
        let decoder = JSONDecoder()
        let result = try decoder.decode(PetAnalysisResult.self, from: data)

        if httpResponse.statusCode != 200 {
            throw AnalyzerError.serverError(result.error ?? "未知错误")
        }

        return result
    }

    /// 从 URL 分析宠物图片
    static func analyzePetImageFromURL(
        imageUrl: String,
        petId: String,
        accessToken: String
    ) async throws -> PetAnalysisResult {

        let url = URL(string: "\(supabaseUrl)/functions/v1/analyze-pet-visual")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(supabaseAnonKey, forHTTPHeaderField: "apikey")

        let body: [String: Any] = [
            "pet_id": petId,
            "image_url": imageUrl
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AnalyzerError.invalidResponse
        }

        let result = try JSONDecoder().decode(PetAnalysisResult.self, from: data)

        if httpResponse.statusCode != 200 {
            throw AnalyzerError.serverError(result.error ?? "未知错误")
        }

        return result
    }

    // MARK: - 错误类型

    enum AnalyzerError: LocalizedError {
        case imageConversionFailed
        case invalidResponse
        case serverError(String)

        var errorDescription: String? {
            switch self {
            case .imageConversionFailed:
                return "图片转换失败"
            case .invalidResponse:
                return "服务器响应无效"
            case .serverError(let message):
                return message
            }
        }
    }
}

// MARK: - 使用示例视图

import SwiftUI

struct PetAnalysisView: View {
    let petId: String
    let accessToken: String

    @State private var selectedImage: UIImage?
    @State private var isAnalyzing = false
    @State private var analysisResult: PetAnalysisResult?
    @State private var errorMessage: String?
    @State private var showImagePicker = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 图片选择区域
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 300)
                        .cornerRadius(16)
                } else {
                    Button {
                        showImagePicker = true
                    } label: {
                        VStack(spacing: 12) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 40))
                            Text("选择宠物照片")
                                .font(.headline)
                        }
                        .foregroundColor(.gray)
                        .frame(height: 200)
                        .frame(maxWidth: .infinity)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(16)
                    }
                }

                // 分析按钮
                if selectedImage != nil {
                    Button {
                        Task { await analyzeImage() }
                    } label: {
                        HStack {
                            if isAnalyzing {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isAnalyzing ? "AI 分析中..." : "开始分析")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isAnalyzing ? Color.gray : Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(isAnalyzing)
                }

                // 错误信息
                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                }

                // 分析结果
                if let result = analysisResult?.data {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("分析结果")
                            .font(.title2.bold())

                        ProfileCard(title: "基本信息") {
                            InfoRow(label: "物种", value: result.staticProfile.species)
                            InfoRow(label: "品种", value: result.staticProfile.breed)
                            InfoRow(label: "年龄", value: result.staticProfile.estimatedAge)
                            InfoRow(label: "体型", value: result.staticProfile.appearance.size)
                            InfoRow(label: "毛色", value: result.staticProfile.appearance.color)
                        }

                        ProfileCard(title: "性格特点") {
                            Text(result.staticProfile.personality.traits.joined(separator: "、"))
                                .font(.subheadline)
                            InfoRow(label: "活力", value: result.staticProfile.personality.energyLevel)
                            InfoRow(label: "社交", value: result.staticProfile.personality.sociability)
                        }

                        ProfileCard(title: "说话风格") {
                            InfoRow(label: "语气", value: result.staticProfile.speakingStyle.tone)
                            InfoRow(label: "口头禅", value: result.staticProfile.speakingStyle.catchphrase)
                            Text(result.staticProfile.speakingStyle.personalityDescription)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                }
            }
            .padding()
        }
        .navigationTitle("宠物档案分析")
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(image: $selectedImage)
        }
    }

    private func analyzeImage() async {
        guard let image = selectedImage else { return }

        isAnalyzing = true
        errorMessage = nil

        do {
            analysisResult = try await PetProfileAnalyzer.analyzePetImage(
                image: image,
                petId: petId,
                accessToken: accessToken
            )
        } catch {
            errorMessage = error.localizedDescription
        }

        isAnalyzing = false
    }
}

// MARK: - 辅助视图组件
// ProfileCard, InfoRow, ImagePicker 已移至 SharedComponents.swift
