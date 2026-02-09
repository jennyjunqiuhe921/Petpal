//
//  SoulInjectionView.swift
//  Petpal
//
//  灵魂注入 - 宠物性格分析入口页面
//

import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

struct SoulInjectionView: View {
    let pet: Pet
    @StateObject private var authManager = AuthManager.shared

    @State private var selectedImage: UIImage?
    @State private var showImagePicker = false
    @State private var isAnalyzing = false
    @State private var analysisResult: PersonalityAnalysisResult?
    @State private var showReport = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 顶部说明
                    headerSection

                    // 图片选择区域
                    imageSection

                    // 分析按钮
                    if selectedImage != nil {
                        analyzeButton
                    }

                    // 错误信息
                    if let error = errorMessage {
                        errorSection(error)
                    }

                    // 查看已有档案按钮
                    if pet.aiPersonalitySummary != nil {
                        existingProfileButton
                    }
                }
                .padding()
            }
            .background(
                LinearGradient(
                    colors: [Color.purple.opacity(0.1), Color.blue.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .navigationTitle(L("灵魂注入", "Soul Injection"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $selectedImage)
            }
            .sheet(isPresented: $showReport) {
                if let result = analysisResult {
                    PersonalityReportView(
                        petName: pet.name,
                        result: result,
                        onSave: {
                            // 保存成功后的处理
                            showReport = false
                        },
                        onRetry: {
                            showReport = false
                            selectedImage = nil
                            showImagePicker = true
                        }
                    )
                }
            }
        }
    }

    // MARK: - 子视图

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.purple, .blue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text(L("为 \(pet.name) 注入灵魂", "Soul Injection for \(pet.name)"))
                .font(.title2.bold())

            Text(L("上传一张清晰的照片，AI 将分析 \(pet.name) 的性格特质", "Upload a clear photo, AI will analyze \(pet.name)'s personality"))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    private var imageSection: some View {
        VStack(spacing: 16) {
            if let image = selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 300)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)

                Button {
                    showImagePicker = true
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text(L("重新选择", "Choose Again"))
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                }
            } else {
                Button {
                    showImagePicker = true
                } label: {
                    VStack(spacing: 16) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)

                        Text(L("选择 \(pet.name) 的照片", "Choose \(pet.name)'s Photo"))
                            .font(.headline)

                        Text(L("建议使用五官清晰的正面照片", "Use a clear front-facing photo"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(height: 250)
                    .frame(maxWidth: .infinity)
                    .background(Color.white)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 2)
                            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
                    )
                }
            }
        }
    }

    private var analyzeButton: some View {
        Button {
            Task { await analyzePersonality() }
        } label: {
            HStack(spacing: 12) {
                if isAnalyzing {
                    ProgressView()
                        .tint(.white)
                }
                Text(isAnalyzing ? L("AI 分析中...", "AI Analyzing...") : L("开始分析性格", "Start Analysis"))
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                LinearGradient(
                    colors: isAnalyzing ? [.gray] : [.purple, .blue],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(16)
            .shadow(color: isAnalyzing ? .clear : Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .disabled(isAnalyzing)
    }

    private func errorSection(_ error: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            Text(error)
                .font(.subheadline)
                .foregroundColor(.red)
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(12)
    }

    private var existingProfileButton: some View {
        VStack(spacing: 8) {
            Divider()
                .padding(.vertical)

            Text(L("已有性格档案", "Profile Available"))
                .font(.headline)
                .foregroundColor(.secondary)

            Button {
                // 显示现有档案
                if let personality = pet.aiPersonalitySummary,
                   let style = pet.aiSpeakingStyle,
                   let catchphrase = pet.aiCatchphrase {
                    analysisResult = PersonalityAnalysisResult(
                        personality: personality,
                        speakingStyle: style,
                        catchphrase: catchphrase,
                        vibeDescription: L("这是 \(pet.name) 的已保存档案", "This is \(pet.name)'s saved profile"),
                        traits: PersonalityTraits(
                            attack: 3,
                            foodie: 4,
                            energy: 4,
                            clingy: 3,
                            smart: 4
                        )
                    )
                    showReport = true
                }
            } label: {
                HStack {
                    Image(systemName: "doc.text.fill")
                    Text(L("查看性格档案", "View Profile"))
                }
                .font(.subheadline)
                .foregroundColor(.purple)
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
            }
        }
    }

    // MARK: - 功能方法

    #if os(iOS)
    private func analyzePersonality() async {
        guard let image = selectedImage else { return }

        isAnalyzing = true
        errorMessage = nil

        do {
            // 调用新的 Edge Function
            let result = try await PetMemoryService.shared.analyzePersonality(
                image: image,
                petId: pet.id.uuidString,
                petName: pet.name
            )

            analysisResult = result
            showReport = true

        } catch {
            errorMessage = L("性格分析失败：\(error.localizedDescription)", "Personality analysis failed: \(error.localizedDescription)")
        }

        isAnalyzing = false
    }
    #endif
}

#Preview {
    let samplePet = Pet(
        id: UUID(),
        userId: UUID(),
        name: "Momo",
        species: "猫",
        petType: PetType.cat,
        breed: "英短",
        birthDate: Date(),
        avatarName: "cat.fill",
        avatar: nil as String?,
        weight: 4.5,
        gender: PetGender.female,
        aiPersonalitySummary: "ENFP",
        aiSpeakingStyle: "活泼可爱",
        aiCatchphrase: "喵呜~"
    )

    return SoulInjectionView(pet: samplePet)
}
