//
//  MindReaderView.swift
//  Petpal
//
//  宠物读心术 - 核心爆点功能
//

import SwiftUI
import PhotosUI

struct MindReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var petManager = PetManager.shared

    // 选择的宠物
    @State private var selectedPet: Pet?

    // 图片选择
    @State private var showImagePicker = false
    @State private var showCameraActionSheet = false
    @State private var imageSourceType: UIImagePickerController.SourceType = .photoLibrary
    @State private var selectedImage: UIImage?

    // AI 分析状态
    @State private var isAnalyzing = false
    @State private var analysisResult: String?

    // 错误处理
    @State private var showError = false
    @State private var errorMessage = ""

    // 导航
    @State private var showResult = false
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ZStack {
                // 背景
                LinearGradient(
                    colors: [Color.orange.opacity(0.1), Color.white],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    // 宠物选择器
                    petSelectorSection

                    Spacer()

                    // 主要内容区
                    if selectedPet != nil {
                        mainContentSection
                    } else {
                        noPetSelectedView
                    }

                    Spacer()
                }
                .padding()

                // 分析中的遮罩
                if isAnalyzing {
                    analyzingOverlay
                }
            }
            .navigationTitle(L("读心术", "Mind Reader"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(.gray)
                    }
                }
            }
            .confirmationDialog(L("选择图片来源", "Choose Image Source"), isPresented: $showCameraActionSheet, titleVisibility: .visible) {
                Button(L("拍照", "Camera")) {
                    imageSourceType = .camera
                    showImagePicker = true
                }
                Button(L("从相册选择", "Photo Library")) {
                    imageSourceType = .photoLibrary
                    showImagePicker = true
                }
                Button(L("取消", "Cancel"), role: .cancel) {}
            }
            .sheet(isPresented: $showImagePicker) {
                MindReaderImagePicker(sourceType: imageSourceType, selectedImage: $selectedImage)
            }
            .onChange(of: selectedImage) { oldValue, newValue in
                if let image = newValue {
                    analyzeImage(image)
                }
            }
            .fullScreenCover(isPresented: $showResult) {
                if let pet = selectedPet,
                   let image = selectedImage,
                   let result = analysisResult {
                    MindReaderResultView(
                        pet: pet,
                        image: image,
                        thought: result,
                        onRetake: {
                            showResult = false
                            selectedImage = nil
                            analysisResult = nil
                        }
                    )
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(feature: .mindReader)
            }
            .alert(L("提示", "Notice"), isPresented: $showError) {
                Button(L("确定", "OK"), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .onAppear {
                // 默认选择第一个宠物
                if selectedPet == nil && !petManager.pets.isEmpty {
                    selectedPet = petManager.pets.first
                }
            }
        }
    }

    // MARK: - 宠物选择器

    private var petSelectorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("选择宠物", "Select Pet"))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(petManager.pets) { pet in
                        PetSelectorCard(
                            pet: pet,
                            isSelected: selectedPet?.id == pet.id
                        ) {
                            withAnimation(.spring(response: 0.3)) {
                                selectedPet = pet
                            }
                        }
                    }

                    // 添加宠物按钮
                    if petManager.pets.isEmpty {
                        AddPetCard()
                    }
                }
            }
        }
    }

    // MARK: - 主要内容区

    private var mainContentSection: some View {
        VStack(spacing: 32) {
            // 读心术图标
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.orange.opacity(0.2), Color.clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 120
                        )
                    )
                    .frame(width: 240, height: 240)

                Circle()
                    .fill(Color.orange.opacity(0.1))
                    .frame(width: 160, height: 160)

                Image(systemName: "brain.head.profile")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .pink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            // 说明文字
            VStack(spacing: 8) {
                Text(L("只需拍张照", "Just take a photo"))
                    .font(.system(size: 24, weight: .bold))

                Text(L("就能听见它的心里话", "to hear their inner voice"))
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
            }

            // 拍照按钮
            Button {
                showCameraActionSheet = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 24))

                    Text(L("开始读心", "Read Mind"))
                        .font(.system(size: 18, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 48)
                .padding(.vertical, 18)
                .background(
                    LinearGradient(
                        colors: [.orange, .pink],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(Capsule())
                .shadow(color: .orange.opacity(0.4), radius: 12, x: 0, y: 6)
            }
        }
    }

    // MARK: - 无宠物视图

    private var noPetSelectedView: some View {
        VStack(spacing: 20) {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.3))

            Text(L("请先添加你的宠物", "Please add your pet first"))
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.secondary)

            NavigationLink {
                AddPetView()
            } label: {
                Text(L("添加宠物", "Add Pet"))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - 分析中遮罩

    private var analyzingOverlay: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                // 动画效果
                AnalyzingAnimation(avatarName: selectedPet?.avatarName ?? "pawprint.fill")

                // 文案
                Text(analyzingText)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var analyzingText: String {
        switch selectedPet?.speciesName {
        case "猫":   return L("正在翻译喵星语...", "Translating cat language...")
        case "狗":   return L("正在连接汪星信号...", "Connecting to dog signals...")
        case "鸟":   return L("正在接收鸟语信号...", "Receiving bird signals...")
        case "鱼":   return L("正在翻译鱼语...", "Translating fish language...")
        case "兔子": return L("正在连接兔星信号...", "Connecting to bunny signals...")
        default:     return L("正在分析宠物语言...", "Analyzing pet language...")
        }
    }

    // MARK: - 分析图片

    private func analyzeImage(_ image: UIImage) {
        guard let pet = selectedPet else {
            errorMessage = L("请先选择一个宠物", "Please select a pet first")
            showError = true
            return
        }

        // 用量检查
        let (allowed, _, _) = UsageManager.shared.canUse(.mindReader)
        if !allowed {
            showPaywall = true
            return
        }

        // 记录用量
        UsageManager.shared.recordUsage(.mindReader)

        isAnalyzing = true

        Task {
            do {
                // 调用新的 Edge Function
                let thought = try await PetMemoryService.shared.analyzePetMind(
                    image: image,
                    pet: pet
                )

                // 后台更新宠物档案（可选）
                Task {
                    await updatePetProfileInBackground(pet: pet, image: image)
                }

                await MainActor.run {
                    analysisResult = thought
                    isAnalyzing = false
                    showResult = true
                }
            } catch {
                await MainActor.run {
                    isAnalyzing = false
                    errorMessage = "读心术分析失败：\(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }

    // MARK: - 后台更新宠物档案（使用 Edge Function）

    private func updatePetProfileInBackground(pet: Pet, image: UIImage) async {
        do {
            let analysis = try await PetMemoryService.shared.analyzePetVisual(
                petId: pet.id,
                image: image
            )
            print("✅ 宠物档案已通过 Edge Function 更新: \(analysis.staticProfile?.breed ?? "未知品种")")
        } catch {
            // 静默失败，不影响主流程
            print("⚠️ 后台更新宠物档案失败: \(error.localizedDescription)")
        }
    }
}

// MARK: - 宠物选择卡片

struct PetSelectorCard: View {
    let pet: Pet
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.orange : Color.gray.opacity(0.1))
                        .frame(width: 64, height: 64)

                    Image(systemName: pet.petType.icon)
                        .font(.system(size: 28))
                        .foregroundColor(isSelected ? .white : .gray)
                }

                Text(pet.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isSelected ? .orange : .secondary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - 添加宠物卡片

struct AddPetCard: View {
    var body: some View {
        NavigationLink {
            AddPetView()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [6]))
                        .frame(width: 64, height: 64)

                    Image(systemName: "plus")
                        .font(.system(size: 24))
                        .foregroundColor(.gray)
                }

                Text(L("添加", "Add"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - 分析动画

struct AnalyzingAnimation: View {
    let avatarName: String
    @State private var isAnimating = false
    @State private var pulseAnimation = false

    var body: some View {
        ZStack {
            // 脉冲圆环
            ForEach(0..<3) { index in
                Circle()
                    .stroke(Color.orange.opacity(0.3), lineWidth: 3)
                    .frame(width: 120, height: 120)
                    .scaleEffect(pulseAnimation ? 1.5 : 1.0)
                    .opacity(pulseAnimation ? 0 : 1)
                    .animation(
                        .easeOut(duration: 1.5)
                        .repeatForever(autoreverses: false)
                        .delay(Double(index) * 0.5),
                        value: pulseAnimation
                    )
            }

            // 中心图标
            ZStack {
                Circle()
                    .fill(Color.orange)
                    .frame(width: 80, height: 80)

                Image(systemName: avatarName)
                    .font(.system(size: 36))
                    .foregroundColor(.white)
                    .rotationEffect(.degrees(isAnimating ? 10 : -10))
                    .animation(
                        .easeInOut(duration: 0.3)
                        .repeatForever(autoreverses: true),
                        value: isAnimating
                    )
            }

            // 星星装饰
            ForEach(0..<5) { index in
                Image(systemName: "sparkle")
                    .font(.system(size: 12))
                    .foregroundColor(.orange)
                    .offset(
                        x: CGFloat.random(in: -60...60),
                        y: CGFloat.random(in: -60...60)
                    )
                    .opacity(isAnimating ? 1 : 0.3)
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.15),
                        value: isAnimating
                    )
            }
        }
        .onAppear {
            isAnimating = true
            pulseAnimation = true
        }
    }
}

// MARK: - 图片选择器

struct MindReaderImagePicker: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: MindReaderImagePicker

        init(_ parent: MindReaderImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    MindReaderView()
}
