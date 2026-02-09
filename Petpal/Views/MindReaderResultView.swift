//
//  MindReaderResultView.swift
//  Petpal
//
//  读心术结果展示页
//

import SwiftUI

struct MindReaderResultView: View {
    @Environment(\.dismiss) private var dismiss

    let pet: Pet
    let image: UIImage
    let thought: String
    let onRetake: () -> Void

    // 聊天
    @State private var showChat = false

    // 分享
    @State private var showShareCard = false
    @State private var shareCardImage: UIImage?
    @State private var showShareSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                // 背景
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    // 大图区
                    imageSection

                    // 气泡区（可滚动）
                    ScrollView(.vertical, showsIndicators: false) {
                        thoughtBubbleSection
                    }

                    Spacer(minLength: 8)

                    // 操作区
                    actionButtonsSection
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Circle().fill(Color.white.opacity(0.2)))
                    }
                }
            }
            .fullScreenCover(isPresented: $showChat) {
                PetChatView(
                    pet: pet,
                    image: image,
                    initialThought: thought
                )
            }
            .sheet(isPresented: $showShareSheet) {
                if let shareImage = shareCardImage {
                    ShareSheet(items: [shareImage])
                }
            }
        }
    }

    // MARK: - 大图区

    private var imageSection: some View {
        GeometryReader { geometry in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
        }
        .frame(height: UIScreen.main.bounds.height * 0.5)
    }

    // MARK: - 气泡区

    private var thoughtBubbleSection: some View {
        VStack(spacing: 16) {
            // 宠物头像和名字
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 48, height: 48)

                    Image(systemName: pet.petType.icon)
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(pet.name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)

                    Text(L("的内心戏", "'s Inner Thoughts"))
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.7))
                }

                Spacer()
            }
            .padding(.horizontal, 24)

            // 内心戏气泡
            HStack {
                Text(thought)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.white)
                    )
                    .overlay(
                        // 气泡箭头
                        Triangle()
                            .fill(Color.white)
                            .frame(width: 16, height: 12)
                            .rotationEffect(.degrees(180))
                            .offset(x: -80, y: -6),
                        alignment: .top
                    )

                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .padding(.top, 24)
    }

    // MARK: - 操作按钮区

    private var actionButtonsSection: some View {
        VStack(spacing: 16) {
            // 主要操作按钮
            HStack(spacing: 16) {
                // 生成分享卡片
                MindReaderActionButton(
                    icon: "square.and.arrow.up",
                    title: L("分享卡片", "Share"),
                    color: .orange
                ) {
                    generateShareCard()
                }

                // 和它聊聊
                MindReaderActionButton(
                    icon: "bubble.left.and.bubble.right.fill",
                    title: L("和它聊聊", "Chat"),
                    color: .pink
                ) {
                    showChat = true
                }

                // 再拍一张
                MindReaderActionButton(
                    icon: "camera.fill",
                    title: L("再拍一张", "Take Another"),
                    color: .blue
                ) {
                    onRetake()
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 32)
        .background(
            LinearGradient(
                colors: [Color.black.opacity(0), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    // MARK: - 生成分享卡片

    private func generateShareCard() {
        let cardView = ShareCardView(pet: pet, image: image, thought: thought)
        let renderer = ImageRenderer(content: cardView)
        renderer.scale = 3.0

        if let uiImage = renderer.uiImage {
            shareCardImage = uiImage
            showShareSheet = true
        }
    }
}

// MARK: - 操作按钮

struct MindReaderActionButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(color)
                        .frame(width: 56, height: 56)

                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                }

                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 三角形

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - 分享卡片视图（拍立得风格）

struct ShareCardView: View {
    let pet: Pet
    let image: UIImage
    let thought: String

    var body: some View {
        VStack(spacing: 0) {
            // 照片区
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 300, height: 350)
                .clipped()

            // 内心戏文案区
            VStack(spacing: 12) {
                Text("\"\(thought)\"")
                    .font(.custom("PingFangSC-Medium", size: 16))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 16)

                HStack {
                    Text("-- \(pet.name)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)

                    Spacer()

                    // App Logo/名称
                    HStack(spacing: 4) {
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 12))
                        Text("Petpal")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.orange)
                }
                .padding(.horizontal, 20)
            }
            .padding(.vertical, 20)
            .frame(width: 300)
            .background(Color.white)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
        .padding(20)
        .background(Color(white: 0.95))
    }
}

// MARK: - 分享 Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    MindReaderResultView(
        pet: Pet.mockData[0],
        image: UIImage(systemName: "photo")!,
        thought: "这个铲屎官又在偷拍我，不过本汪今天心情好，就让你拍吧~",
        onRetake: {}
    )
}
