//
//  PetHomeView.swift
//  Petpal
//
//  MVP 简化首页 - 宠物列表 + 聊天入口
//

import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

struct PetHomeView: View {
    @ObservedObject private var petManager = PetManager.shared

    @State private var selectedPet: Pet?
    @State private var showAddPet = false
    @State private var showPetArt = false
    // 性格分析状态
    @State private var showPersonalityImagePicker = false
    @State private var personalityImage: UIImage?
    @State private var isAnalyzingPersonality = false
    @State private var personalityResult: PersonalityAnalysisResult?
    @State private var showPersonalityReport = false
    @State private var personalityError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 顶部欢迎语
                    headerSection

                    // 宠物列表
                    petListSection

                    if selectedPet != nil {
                        // 性格分析入口
                        personalityBanner
                    }

                    // 魔法照相馆入口
                    petArtBanner

                    Spacer(minLength: 120)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            .background(Color(white: 0.96))
            .navigationTitle("Petpal")
            .onAppear {
                // 自动选中第一个宠物
                if selectedPet == nil && !petManager.pets.isEmpty {
                    selectedPet = petManager.pets.first
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .sheet(isPresented: $showAddPet) {
                AddPetView()
            }
            .fullScreenCover(isPresented: $showPetArt) {
                PetArtView()
            }
            // 性格分析相关
            .sheet(isPresented: $showPersonalityImagePicker) {
                ImagePicker(image: $personalityImage)
            }
            .sheet(isPresented: $showPersonalityReport) {
                if let result = personalityResult, let pet = selectedPet {
                    PersonalityReportView(
                        petName: pet.name,
                        result: result,
                        onSave: { showPersonalityReport = false },
                        onRetry: {
                            showPersonalityReport = false
                            personalityImage = nil
                            showPersonalityImagePicker = true
                        }
                    )
                }
            }
            .onChange(of: personalityImage) { _, newImage in
                if newImage != nil {
                    Task { await analyzePersonality() }
                }
            }
            .alert(L("分析失败", "Analysis Failed"), isPresented: Binding(
                get: { personalityError != nil },
                set: { if !$0 { personalityError = nil } }
            )) {
                Button(L("确定", "OK")) {}
            } message: {
                Text(personalityError ?? "未知错误")
            }
            // 分析中遮罩
            .overlay {
                if isAnalyzingPersonality {
                    personalityAnalyzingOverlay
                }
            }
        }
    }


    // MARK: - 性格分析中遮罩

    private var personalityAnalyzingOverlay: some View {
        Color.black.opacity(0.4)
            .ignoresSafeArea()
            .overlay {
                VStack(spacing: 20) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(1.5)

                    Text(L("正在分析 \(selectedPet?.name ?? "宠物") 的性格...", "Analyzing \(selectedPet?.name ?? "pet")'s personality..."))
                        .font(.headline)
                        .foregroundColor(.white)
                }
                .padding(40)
                .background(Color.black.opacity(0.6))
                .cornerRadius(24)
            }
    }

    // MARK: - 性格分析

    /// 检查并显示性格档案（优先从数据库读取）
    private func checkAndShowPersonality() async {
        guard let pet = selectedPet else { return }

        await MainActor.run {
            isAnalyzingPersonality = true
            personalityError = nil
        }

        do {
            // 1. 先尝试从数据库获取已有档案
            if let existingProfile = try await PetMemoryService.shared.fetchPersonalityProfile(petId: pet.id.uuidString) {
                // 有档案 - 直接显示
                await MainActor.run {
                    personalityResult = existingProfile
                    showPersonalityReport = true
                    isAnalyzingPersonality = false
                }
            } else {
                // 无档案 - 打开图片选择器
                await MainActor.run {
                    isAnalyzingPersonality = false
                    showPersonalityImagePicker = true
                }
            }
        } catch {
            // 查询失败，降级到上传分析
            await MainActor.run {
                isAnalyzingPersonality = false
                showPersonalityImagePicker = true
            }
        }
    }

    /// 从照片分析性格（新分析或重新分析）
    private func analyzePersonality() async {
        guard let image = personalityImage, let pet = selectedPet else { return }

        await MainActor.run {
            isAnalyzingPersonality = true
            personalityError = nil
        }

        do {
            let result = try await PetMemoryService.shared.analyzePersonality(
                image: image,
                petId: pet.id.uuidString,
                petName: pet.name
            )

            await MainActor.run {
                personalityResult = result
                showPersonalityReport = true
                isAnalyzingPersonality = false
            }
        } catch {
            await MainActor.run {
                personalityError = error.localizedDescription
                isAnalyzingPersonality = false
            }
        }
    }

    // MARK: - 顶部欢迎语

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(greetingText)
                .font(.system(size: 28, weight: .bold))

            Text(petManager.pets.isEmpty
                 ? L("添加你的第一只宠物，开始读心之旅", "Add your first pet to start the mind-reading journey")
                 : L("今天想和谁聊聊？", "Who do you want to chat with today?"))
                .font(.system(size: 16))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 {
            return L("早上好 ☀️", "Good morning ☀️")
        } else if hour < 18 {
            return L("下午好 🌤", "Good afternoon 🌤")
        } else {
            return L("晚上好 🌙", "Good evening 🌙")
        }
    }

    // MARK: - 宠物列表

    private var petListSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L("我的宠物", "My Pets"))
                    .font(.headline)

                Spacer()

                Button {
                    showAddPet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text(L("添加", "Add"))
                    }
                    .font(.subheadline)
                    .foregroundColor(.orange)
                }
            }

            if petManager.pets.isEmpty {
                // 空状态
                emptyPetCard
            } else {
                // 宠物卡片列表
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(petManager.pets) { pet in
                            HomePetCard(
                                pet: pet,
                                isSelected: selectedPet?.id == pet.id,
                                onTap: {
                                    withAnimation(.spring(response: 0.3)) {
                                        selectedPet = pet
                                    }
                                },
                                onDelete: {
                                    withAnimation {
                                        if selectedPet?.id == pet.id {
                                            selectedPet = petManager.pets.first { $0.id != pet.id }
                                        }
                                        petManager.deletePet(pet)
                                    }
                                }
                            )
                        }
                    }
                }
            }
        }
    }

    private var emptyPetCard: some View {
        Button {
            showAddPet = true
        } label: {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.1))
                        .frame(width: 80, height: 80)

                    Image(systemName: "plus")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundColor(.orange)
                }

                Text(L("添加你的第一只宠物", "Add your first pet"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
        }
    }

    // MARK: - 性格分析入口

    private var personalityBanner: some View {
        Button {
            Task { await checkAndShowPersonality() }
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                        .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)

                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L("分析 \(selectedPet?.name ?? "宠物") 的性格", "Analyze \(selectedPet?.name ?? "pet")'s personality"))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.primary)
                    Text(L("上传照片，深度解读宠物内心世界", "Upload a photo to explore your pet's inner world"))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.purple.opacity(0.6))
            }
            .padding(18)
            .background(
                LinearGradient(
                    colors: [Color.purple.opacity(0.08), Color.blue.opacity(0.06)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.purple.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: Color.purple.opacity(0.12), radius: 8, x: 0, y: 4)
        }
    }

    // MARK: - 魔法照相馆入口

    private var petArtBanner: some View {
        Button {
            showPetArt = true
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.49, green: 0.31, blue: 1.0),
                                         Color(red: 0.88, green: 0.25, blue: 0.98)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                        .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)

                    Image(systemName: "sparkles")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L("魔法照相馆", "Magic Photo Studio"))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.primary)
                    Text(L("上传宠物照片，一键生成艺术画", "Upload a photo to create AI art"))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.purple.opacity(0.6))
            }
            .padding(18)
            .background(
                LinearGradient(
                    colors: [Color.purple.opacity(0.08), Color(red: 0.88, green: 0.25, blue: 0.98).opacity(0.06)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.purple.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: Color.purple.opacity(0.12), radius: 8, x: 0, y: 4)
        }
    }

}

// MARK: - 首页宠物卡片

struct HomePetCard: View {
    let pet: Pet
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void

    @State private var showChat = false
    @State private var showDeleteConfirmation = false
    @State private var showEditPet = false

    var body: some View {
        VStack(spacing: 12) {
            // 可点击选中的区域
            Button(action: onTap) {
                VStack(spacing: 12) {
                    // 头像
                    ZStack {
                        Circle()
                            .fill(isSelected ? Color.orange.opacity(0.2) : Color.gray.opacity(0.1))
                            .frame(width: 70, height: 70)

                        Image(systemName: pet.avatarName)
                            .font(.system(size: 32))
                            .foregroundColor(isSelected ? .orange : .gray)

                        // 选中指示
                        if isSelected {
                            Circle()
                                .stroke(Color.orange, lineWidth: 3)
                                .frame(width: 76, height: 76)
                        }
                    }

                    // 名字
                    Text(pet.name)
                        .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .orange : .primary)

                    // 品种
                    Text(pet.breed)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            // 聊天按钮
            Button {
                showChat = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 11))
                    Text(L("聊天", "Chat"))
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(
                    LinearGradient(
                        colors: [.purple, .purple.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(14)
            }
        }
        .frame(width: 110)
        .padding(.vertical, 16)
        .padding(.horizontal, 4)
        .background(isSelected ? Color.orange.opacity(0.05) : Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(isSelected ? 0.1 : 0.05), radius: 8, x: 0, y: 4)
        .contextMenu {
            Button {
                showEditPet = true
            } label: {
                Label(L("编辑信息", "Edit Info"), systemImage: "pencil")
            }
            Button(role: .destructive) {
                showDeleteConfirmation = true
            } label: {
                Label(L("删除宠物", "Delete Pet"), systemImage: "trash")
            }
        }
        .sheet(isPresented: $showEditPet) {
            AddPetView(editingPet: pet)
        }
        .confirmationDialog(
            L("确认删除 \(pet.name)？", "Delete \(pet.name)?"),
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(L("删除", "Delete"), role: .destructive) {
                onDelete()
            }
            Button(L("取消", "Cancel"), role: .cancel) {}
        } message: {
            Text(L("删除后将无法恢复该宠物的信息", "This pet's information cannot be recovered after deletion"))
        }
        .fullScreenCover(isPresented: $showChat) {
            PetMemoryChatView(pet: pet)
        }
    }
}

#Preview {
    PetHomeView()
}
