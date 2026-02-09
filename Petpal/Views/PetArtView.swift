//
//  PetArtView.swift
//  Petpal
//
//  魔法照相馆 - 宠物艺术照生成页面
//  流程：选图 → 选风格 → 调用 generate-pet-art Edge Function → 展示结果
//

import SwiftUI
import Combine
import PhotosUI

#if canImport(UIKit)
import UIKit
#endif

// MARK: - 错误定义

enum PetArtError: LocalizedError {
    case invalidURL
    case imageProcessingFailed
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:            return L("无效的 API 地址", "Invalid API URL")
        case .imageProcessingFailed: return L("图片处理失败", "Image processing failed")
        case .decodingFailed:        return L("响应数据解析失败", "Response decoding failed")
        }
    }
}

// MARK: - PetArtView

struct PetArtView: View {
    @Environment(\.dismiss) private var dismiss

    // --- 图片选择 ---
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?

    // --- 风格选择 ---
    @State private var selectedStyle: String?

    // --- 生成状态 ---
    @State private var isGenerating = false
    @State private var resultURL: String?
    @State private var errorMessage: String?

    // --- 下载状态 ---
    @State private var isDownloading = false
    @State private var showDownloadSuccess = false

    // --- 付费墙 ---
    @State private var showPaywall = false

    // --- 生图期间宠物对话 ---
    @State private var quoteIndex = 0
    private let quoteTimer = Timer.publish(every: 6, on: .main, in: .common).autoconnect()

    static let petQuotes: [String] = [
        L("嗯~ 正在变漂亮中…", "Hmm~ Getting prettier..."),
        L("等等我哦~ 正在施加魔法~", "Wait for me~ Casting magic~"),
        L("吹吹毛，马上就好~ 🌸", "Grooming fur, almost done~ 🌸"),
        L("哎~ 画家正在努力工作~", "Sigh~ Artist working hard~"),
        L("这个风格好酷~ 再等一会儿~", "This style is cool~ Wait a bit~"),
        L("咕噜咕噜~ 魔法粉末正在发挥作用~", "Gurgle~ Magic powder is working~"),
        L("伸个懒腰~ 马上变成艺术品了~", "Stretching~ Becoming art soon~"),
        L("嘶~ 看起来效果不错哦~", "Hiss~ Looks good~"),
        L("偷偷看一眼… 还没好呢~", "Peeking... Not ready yet~"),
        L("哼哼~ 画家画得好仔细~", "Hmph~ Artist is so detailed~"),
    ]

    // --- 风格列表（与 Edge Function STYLE_MAP key 一致） ---
    static let styles: [(key: String, name: String, emoji: String)] = [
        ("pixar",        "Pixar 3D", "🎬"),
        ("sketch",       L("铅笔素描", "Pencil Sketch"),  "✏️"),
        ("cyberpunk",    L("赛博朋克", "Cyberpunk"),  "🤖"),
        ("watercolor",   L("水彩画", "Watercolor"),   "🎨"),
        ("vintage",      L("复古照片", "Vintage"),  "📷"),
        ("anime",        L("动漫风", "Anime"),   "🌸"),
        ("oil_painting", L("油画", "Oil Painting"),     "🖼️"),
        ("cartoon",      L("漫画风", "Comic"),   "💬"),
    ]

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    imageSection
                    styleSection
                    generateButton
                    if let err = errorMessage {
                        errorCard(err)
                    }
                    if let url = resultURL {
                        resultSection(url)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .background(Color(red: 0.96, green: 0.94, blue: 1.0))
            .onReceive(quoteTimer) { _ in
                guard isGenerating else { return }
                withAnimation(.easeInOut(duration: 0.4)) {
                    quoteIndex = (quoteIndex + 1) % PetArtView.petQuotes.count
                }
            }
            .navigationTitle(L("魔法照相馆", "Magic Photo Studio"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L("关闭", "Close")) { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(feature: .petArt)
            }
        }
    }

    // MARK: - 选图区域

    private var imageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("📸 宠物照片", "📸 Pet Photo"))
                .font(.system(size: 16, weight: .bold))

            PhotosPicker(selection: $selectedItem, matching: .images) {
                Group {
                    if let data = selectedImageData, let image = UIImage(data: data) {
                        ZStack(alignment: .topTrailing) {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 300)
                                .cornerRadius(16)

                            HStack(spacing: 4) {
                                Image(systemName: "photo.fill")
                                Text(L("更换", "Change"))
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.5))
                            .cornerRadius(20)
                            .padding(10)
                        }
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "photo.on.rectangle.person.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.purple.opacity(0.5))
                            Text(L("点击上传宠物照片", "Tap to upload pet photo"))
                                .font(.system(size: 15))
                                .foregroundColor(.purple.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                        .background(Color.white)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(
                                    Color.purple.opacity(0.3),
                                    style: StrokeStyle(lineWidth: 2, dash: [6, 4])
                                )
                        )
                    }
                }
            }
            .onChange(of: selectedItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self) {
                        selectedImageData = data
                        resultURL = nil
                        errorMessage = nil
                    }
                }
            }
        }
    }

    // MARK: - 风格选择网格

    private var styleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("🎨 选择风格", "🎨 Choose Style"))
                .font(.system(size: 16, weight: .bold))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(PetArtView.styles, id: \.key) { style in
                    let isSelected = selectedStyle == style.key
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedStyle = style.key
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(style.emoji)
                                .font(.system(size: 24))
                            Text(style.name)
                                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .purple : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(isSelected ? Color.purple.opacity(0.08) : Color.white)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(
                                    isSelected ? Color.purple : Color.gray.opacity(0.2),
                                    lineWidth: isSelected ? 2 : 1
                                )
                        )
                        .shadow(color: isSelected ? Color.purple.opacity(0.2) : .clear, radius: 4, x: 0, y: 2)
                    }
                }
            }
        }
    }

    // MARK: - 生成按钮

    private var generateButton: some View {
        let canGenerate = selectedImageData != nil && selectedStyle != nil && !isGenerating

        return Button {
            Task { await generate() }
        } label: {
            HStack(spacing: 8) {
                if isGenerating {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.7)
                } else {
                    Image(systemName: "sparkles")
                        .font(.system(size: 18))
                }
                Text(isGenerating ? PetArtView.petQuotes[quoteIndex] : L("✨ 生成艺术照", "✨ Generate Art Photo"))
                    .font(.system(size: 17, weight: .bold))
                    .transition(.opacity)
                    .id(isGenerating ? quoteIndex : -1)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                canGenerate
                ? LinearGradient(
                    colors: [Color(red: 0.49, green: 0.31, blue: 1.0),
                             Color(red: 0.88, green: 0.25, blue: 0.98)],
                    startPoint: .leading, endPoint: .trailing)
                : LinearGradient(
                    colors: [.gray, .gray],
                    startPoint: .leading, endPoint: .trailing)
            )
            .cornerRadius(26)
            .shadow(color: canGenerate ? Color.purple.opacity(0.35) : .clear, radius: 8, x: 0, y: 3)
        }
        .disabled(!canGenerate)
    }

    // MARK: - 错误卡片

    private func errorCard(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.red)
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(.red)
            Spacer()
            Button {
                Task { await generate() }
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .foregroundColor(.red)
            }
        }
        .padding(16)
        .background(Color.red.opacity(0.06))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - 结果展示

    private func resultSection(_ url: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("🎬 生成结果", "🎬 Result"))
                .font(.system(size: 16, weight: .bold))

            AsyncImage(url: URL(string: url)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .cornerRadius(16)
                case .empty:
                    Color.gray.opacity(0.15)
                        .frame(height: 200)
                        .cornerRadius(16)
                        .overlay(ProgressView())
                case .failure(_):
                    Color.gray.opacity(0.15)
                        .frame(height: 200)
                        .cornerRadius(16)
                        .overlay(
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundColor(.gray)
                        )
                @unknown default:
                    EmptyView()
                }
            }

            Text("风格: \(PetArtView.styles.first(where: { $0.key == selectedStyle })?.name ?? "") · 生成完成 ✅")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)

            // 下载按钮
            Button {
                Task { await downloadImage(from: url) }
            } label: {
                HStack(spacing: 8) {
                    if isDownloading {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else if showDownloadSuccess {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16))
                    } else {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 16))
                    }
                    Text(showDownloadSuccess ? L("已保存到相册", "Saved to Photos") : (isDownloading ? L("下载中...", "Downloading...") : L("保存到相册", "Save to Photos")))
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    Group {
                        if showDownloadSuccess {
                            LinearGradient(colors: [Color.green, Color.green], startPoint: .leading, endPoint: .trailing)
                        } else {
                            LinearGradient(colors: [Color.purple, Color.pink], startPoint: .leading, endPoint: .trailing)
                        }
                    }
                )
                .cornerRadius(12)
                .shadow(color: showDownloadSuccess ? Color.green.opacity(0.3) : Color.purple.opacity(0.3), radius: 6, x: 0, y: 2)
            }
            .disabled(isDownloading || showDownloadSuccess)
        }
    }

    // MARK: - 生成逻辑

    private func generate() async {
        guard let imageData = selectedImageData, let style = selectedStyle else { return }

        // 用量检查
        let (allowed, _, _) = await MainActor.run { UsageManager.shared.canUse(.petArt) }
        if !allowed {
            await MainActor.run { showPaywall = true }
            return
        }

        // 记录用量
        await MainActor.run { UsageManager.shared.recordUsage(.petArt) }

        await MainActor.run {
            isGenerating = true
            errorMessage = nil
            resultURL = nil
        }

        do {
            // 压缩 → base64
            guard let image = UIImage(data: imageData) else {
                throw PetArtError.imageProcessingFailed
            }
            let compressed = compressImage(image, maxWidth: 1024)
            guard let jpegData = compressed.jpegData(compressionQuality: 0.75) else {
                throw PetArtError.imageProcessingFailed
            }
            let dataURI = "data:image/jpeg;base64,\(jpegData.base64EncodedString())"

            // POST → Edge Function（内部轮询最多 ~110s）
            let result = try await postGeneratePetArt(body: [
                "image_base64": dataURI,
                "style_type":   style,
                "user_id":      await MainActor.run { AuthManager.shared.currentUserID ?? "" }
            ])

            // 处理响应
            if let url = result["image_url"] as? String {
                // Edge Function 内部已完成
                await MainActor.run {
                    resultURL = url
                    isGenerating = false
                }
            } else if let taskId = result["task_id"] as? String {
                let status = result["status"] as? String ?? ""
                if status == "PENDING" || status == "pending" || status == "RUNNING" {
                    // 超时，客户端继续轮询
                    await clientPoll(taskId: taskId)
                } else {
                    await MainActor.run {
                        errorMessage = result["error"] as? String ?? L("生成失败", "Generation failed")
                        isGenerating = false
                    }
                }
            } else {
                await MainActor.run {
                    errorMessage = result["error"] as? String ?? L("未知错误", "Unknown error")
                    isGenerating = false
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isGenerating = false
            }
        }
    }

    /// 客户端轮询（Edge Function 110s 超时后继续）
    private func clientPoll(taskId: String) async {
        let deadline = Date().addingTimeInterval(180) // 3 min

        while Date() < deadline {
            try? await Task.sleep(for: .seconds(5))

            do {
                let result = try await postGeneratePetArt(body: ["task_id": taskId])

                if let url = result["image_url"] as? String {
                    await MainActor.run {
                        resultURL = url
                        isGenerating = false
                    }
                    return
                }

                let status = result["status"] as? String ?? ""
                if status == "FAILED" || status == "TIMEOUT" {
                    await MainActor.run {
                        errorMessage = result["error"] as? String ?? L("生成失败", "Generation failed")
                        isGenerating = false
                    }
                    return
                }
                // PENDING / RUNNING → continue
            } catch {
                await MainActor.run {
                    errorMessage = L("轮询失败: \(error.localizedDescription)", "Polling failed: \(error.localizedDescription)")
                    isGenerating = false
                }
                return
            }
        }

        await MainActor.run {
            errorMessage = L("图片生成超时（3分钟），请重新尝试", "Image generation timeout (3 minutes), please try again")
            isGenerating = false
        }
    }

    // MARK: - 网络请求

    /// POST generate-pet-art Edge Function
    private func postGeneratePetArt(body: [String: Any]) async throws -> [String: Any] {
        guard let url = URL(string: "\(SupabaseConfig.functionsURL)/generate-pet-art") else {
            throw PetArtError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 150

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PetArtError.decodingFailed
        }
        return json
    }

    // MARK: - 下载图片到相册

    private func downloadImage(from urlString: String) async {
        guard let url = URL(string: urlString) else {
            await MainActor.run {
                errorMessage = L("无效的图片地址", "Invalid image URL")
            }
            return
        }

        await MainActor.run {
            isDownloading = true
            showDownloadSuccess = false
        }

        do {
            // 下载图片数据
            let (data, _) = try await URLSession.shared.data(from: url)

            guard let image = UIImage(data: data) else {
                throw PetArtError.imageProcessingFailed
            }

            // 保存到相册
            try await saveToPhotoLibrary(image: image)

            await MainActor.run {
                isDownloading = false
                showDownloadSuccess = true
            }

            // 2秒后重置成功状态
            try? await Task.sleep(for: .seconds(2))
            await MainActor.run {
                showDownloadSuccess = false
            }

        } catch {
            await MainActor.run {
                isDownloading = false
                errorMessage = L("下载失败: \(error.localizedDescription)", "Download failed: \(error.localizedDescription)")
            }
        }
    }

    #if canImport(UIKit)
    /// 保存图片到相册
    private func saveToPhotoLibrary(image: UIImage) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            continuation.resume()
        }
    }
    #endif

    // MARK: - Helpers

    #if canImport(UIKit)
    private func compressImage(_ image: UIImage, maxWidth: CGFloat) -> UIImage {
        guard image.size.width > maxWidth else { return image }
        let scale = maxWidth / image.size.width
        let newSize = CGSize(width: maxWidth, height: image.size.height * scale)

        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return resized ?? image
    }
    #endif
}

#Preview {
    PetArtView()
}
