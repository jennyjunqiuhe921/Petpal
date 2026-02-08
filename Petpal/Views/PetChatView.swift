//
//  PetChatView.swift
//  Petpal
//
//  拟人化聊天 - 和宠物继续对话
//

import SwiftUI

struct PetChatMessage: Identifiable {
    let id = UUID()
    let role: ChatRole
    var content: String
    let timestamp: Date

    enum ChatRole {
        case user
        case pet
    }
}

struct PetChatView: View {
    @Environment(\.dismiss) private var dismiss

    let pet: Pet
    let image: UIImage
    let initialThought: String

    /// 是否使用 Edge Function（带长期记忆）
    var useEdgeFunction: Bool = true

    @State private var messages: [PetChatMessage] = []
    @State private var inputText = ""
    @State private var isTyping = false
    @State private var chatHistory: [(role: String, content: String)] = []
    @State private var memoryStatus: MemoryStatus?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 头部
                chatHeader

                // 消息列表
                messageList

                // 输入区
                inputArea
            }
            .background(Color(white: 0.95))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.primary)
                    }
                }
            }
            .onAppear {
                // 添加初始消息（刚才的内心戏）
                messages.append(PetChatMessage(
                    role: .pet,
                    content: initialThought,
                    timestamp: Date()
                ))
            }
        }
    }

    // MARK: - 头部

    private var chatHeader: some View {
        HStack(spacing: 12) {
            // 宠物照片
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 44, height: 44)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.orange, lineWidth: 2))

            VStack(alignment: .leading, spacing: 2) {
                Text(pet.name)
                    .font(.system(size: 16, weight: .bold))

                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)

                    Text("在线")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // 性格标签或记忆状态
            if let status = memoryStatus, let relationship = status.relationship {
                // 显示关系等级
                Text(relationship)
                    .font(.system(size: 12))
                    .foregroundColor(.purple)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.1))
                    .clipShape(Capsule())
            } else if let firstTag = pet.personalityTags.first {
                Text(firstTag.name)
                    .font(.system(size: 12))
                    .foregroundColor(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 2)
    }

    // MARK: - 消息列表

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    // 提示语
                    chatTip

                    ForEach(messages) { message in
                        ChatBubble(message: message, pet: pet, petImage: image)
                            .id(message.id)
                    }

                    if isTyping {
                        TypingBubble(pet: pet, petImage: image)
                    }
                }
                .padding()
            }
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy: proxy)
            }
        }
    }

    private var chatTip: some View {
        HStack {
            Image(systemName: "sparkles")
                .foregroundColor(.orange)

            Text("继续和 \(pet.name) 聊聊刚才那张照片吧")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.1))
        .clipShape(Capsule())
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let lastMessage = messages.last {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }

    // MARK: - 输入区

    private var inputArea: some View {
        VStack(spacing: 0) {
            // 快捷回复
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(quickReplies, id: \.self) { reply in
                        Button {
                            inputText = reply
                        } label: {
                            Text(reply)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.white)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            // 输入框
            HStack(spacing: 12) {
                HStack {
                    TextField("说点什么...", text: $inputText)
                        .font(.system(size: 15))

                    if !inputText.isEmpty {
                        Button {
                            inputText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color(white: 0.95))
                .clipShape(Capsule())

                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(inputText.isEmpty || isTyping ? Color.gray : Color.orange)
                        )
                }
                .disabled(inputText.isEmpty || isTyping)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.white)
        }
    }

    private var quickReplies: [String] { pet.quickReplies }

    // MARK: - 发送消息

    private func sendMessage() {
        guard !inputText.isEmpty else { return }

        let userMessage = PetChatMessage(
            role: .user,
            content: inputText,
            timestamp: Date()
        )
        messages.append(userMessage)

        // 保存到聊天历史
        chatHistory.append((role: "user", content: inputText))

        let sentText = inputText
        inputText = ""
        isTyping = true

        Task {
            do {
                // ⚠️ 架构统一：仅使用 Edge Function
                let (response, status) = try await PetMemoryService.shared.chatWithPet(
                    pet: pet,
                    message: sentText
                )
                let reply = response
                await MainActor.run {
                    self.memoryStatus = status
                }

                // 已废弃本地 API 调用（ClaudeVisionService 已删除）
                // 所有 AI 功能现统一走 Supabase Edge Functions

                await MainActor.run {
                    let petMessage = PetChatMessage(
                        role: .pet,
                        content: reply,
                        timestamp: Date()
                    )
                    messages.append(petMessage)
                    chatHistory.append((role: "assistant", content: reply))
                    isTyping = false
                }
            } catch {
                await MainActor.run {
                    let errorText: String
                    if let memoryError = error as? PetMemoryError {
                        errorText = memoryError.funnyMessage
                    } else {
                        errorText = pet.errorMessage
                    }
                    let errorMessage = PetChatMessage(
                        role: .pet,
                        content: errorText,
                        timestamp: Date()
                    )
                    messages.append(errorMessage)
                    isTyping = false
                }
            }
        }
    }
}

// MARK: - 聊天气泡

struct ChatBubble: View {
    let message: PetChatMessage
    let pet: Pet
    let petImage: UIImage

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user {
                Spacer()
            }

            if message.role == .pet {
                // 宠物头像
                Image(uiImage: petImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 36, height: 36)
                    .clipShape(Circle())
            }

            // 消息内容
            Text(message.content)
                .font(.system(size: 15))
                .foregroundColor(message.role == .user ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(message.role == .user ? Color.orange : Color.white)
                )

            if message.role == .pet {
                Spacer()
            }
        }
    }
}

// MARK: - 打字中气泡

struct TypingBubble: View {
    let pet: Pet
    let petImage: UIImage
    @State private var animating = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(uiImage: petImage)
                .resizable()
                .scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(Circle())

            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Color.gray)
                        .frame(width: 8, height: 8)
                        .scaleEffect(animating ? 1.0 : 0.5)
                        .animation(
                            .easeInOut(duration: 0.5)
                            .repeatForever()
                            .delay(Double(index) * 0.15),
                            value: animating
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white)
            )

            Spacer()
        }
        .onAppear {
            animating = true
        }
    }
}

#Preview {
    PetChatView(
        pet: Pet.mockData[0],
        image: UIImage(systemName: "photo")!,
        initialThought: "这个铲屎官又在偷拍我~"
    )
}
