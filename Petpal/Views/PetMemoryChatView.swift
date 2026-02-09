//
//  PetMemoryChatView.swift
//  Petpal
//
//  带长期记忆的宠物聊天视图
//  直接使用 Edge Function，无需先拍照
//

import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

struct PetMemoryChatView: View {
    @Environment(\.dismiss) private var dismiss

    let pet: Pet

    @State private var messages: [PetChatMessage] = []
    @State private var inputText = ""
    @State private var isTyping = false
    @State private var memoryStatus: MemoryStatus?
    @State private var showMemoryInfo = false
    @State private var showPaywall = false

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
            #if os(iOS)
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

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showMemoryInfo = true
                    } label: {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 16))
                            .foregroundColor(.purple)
                    }
                }
            }
            #endif
            .sheet(isPresented: $showMemoryInfo) {
                MemoryInfoSheet(pet: pet, memoryStatus: memoryStatus)
            }
            .onAppear {
                messages.append(PetChatMessage(
                    role: .pet,
                    content: pet.greetingMessage,
                    timestamp: Date()
                ))
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(feature: .chat)
            }
        }
    }

    // MARK: - 头部

    private var chatHeader: some View {
        HStack(spacing: 12) {
            // 宠物头像
            petAvatarView
                .frame(width: 44, height: 44)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.purple, lineWidth: 2))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(pet.name)
                        .font(.system(size: 16, weight: .bold))

                    // 记忆指示器
                    if memoryStatus?.hasDynamicMemory == true {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 12))
                            .foregroundColor(.purple)
                    }
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)

                    if let ownerName = memoryStatus?.ownerName {
                        Text(L("记得你是 \(ownerName)", "Remembers you as \(ownerName)"))
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    } else {
                        Text(L("在线", "Online"))
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()

            // 关系等级
            if let relationship = memoryStatus?.relationship {
                relationshipBadge(relationship)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 2)
    }

    @ViewBuilder
    private var petAvatarView: some View {
        if let avatarURL = pet.avatar, let url = URL(string: avatarURL) {
            AsyncImage(url: url) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                Image(systemName: pet.avatarName)
                    .font(.system(size: 24))
                    .foregroundColor(.purple)
            }
        } else {
            Image(systemName: pet.avatarName)
                .font(.system(size: 24))
                .foregroundColor(.purple)
                .frame(width: 44, height: 44)
                .background(Color.purple.opacity(0.1))
        }
    }

    private func relationshipBadge(_ relationship: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: relationshipIcon(relationship))
                .font(.system(size: 10))

            Text(relationshipLevelLocalized(relationship))
                .font(.system(size: 12))
        }
        .foregroundColor(relationshipColor(relationship))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(relationshipColor(relationship).opacity(0.1))
        .clipShape(Capsule())
    }

    private func relationshipIcon(_ level: String) -> String {
        let zhLevel = level
        let enLevel = relationshipLevelLocalized(level)
        switch zhLevel {
        case "挚爱": return "heart.fill"
        case "亲密": return "heart"
        case "熟悉": return "hand.wave"
        default: return "person.wave.2"
        }
    }

    private func relationshipColor(_ level: String) -> Color {
        let zhLevel = level
        switch zhLevel {
        case "挚爱": return .pink
        case "亲密": return .purple
        case "熟悉": return .blue
        default: return .gray
        }
    }

    private func relationshipLevelLocalized(_ level: String) -> String {
        switch level {
        case "挚爱": return L("挚爱", "Beloved")
        case "亲密": return L("亲密", "Close")
        case "熟悉": return L("熟悉", "Familiar")
        default: return level
        }
    }

    // MARK: - 消息列表

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    // 提示语
                    chatTip

                    ForEach(messages) { message in
                        MemoryChatBubble(message: message, pet: pet)
                            .id(message.id)
                    }

                    if isTyping {
                        MemoryTypingBubble(pet: pet)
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
                .foregroundColor(.purple)

            Text(memoryStatus?.hasDynamicMemory == true
                 ? L("\(pet.name) 记得你们之前的对话", "\(pet.name) remembers your previous conversations")
                 : L("开始和 \(pet.name) 聊天吧", "Start chatting with \(pet.name)"))
                .font(.system(size: 13))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.purple.opacity(0.1))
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
                    TextField(L("说点什么...", "Say something..."), text: $inputText)
                        .font(.system(size: 15))
                        #if os(iOS)
                        .submitLabel(.send)
                        #endif
                        .onSubmit {
                            sendMessage()
                        }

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
                                .fill(inputText.isEmpty || isTyping ? Color.gray : Color.purple)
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

    // MARK: - 预设回复（高频简单问候，本地拦截，不消耗额度）

    private static let greetingKeywords = ["你好", "早安", "晚安", "在吗", "hi", "hello", "嗨", "早上好", "晚上好"]

    private static let presetReplies: [String: [String]] = [
        "狗": [
            "汪汪！主人你来啦！本汪超开心！🐾",
            "嘿嘿，主人好！本汪一直在等你呢！",
            "汪！看到主人本汪尾巴都摇飞了！",
            "主人好呀~本汪今天也很爱你哦！🐶",
            "汪汪汪！主人终于理本汪了！",
        ],
        "猫": [
            "喵~哦，是你啊，本喵勉强回应一下吧。",
            "喵呜…本喵才没有在等你呢，哼。",
            "嗯？叫本喵有什么事？零食呢？🐱",
            "喵~本喵今天心情还不错，允许你摸一下。",
            "哼，来就来呗，本喵又不是很想你…才怪。",
        ],
        "鸟": [
            "咯咯~主人来啦！叽叽喳喳好开心！🐦",
            "啾啾！主人好！本鸟给你唱首歌吧~",
            "咯咯~今天天气真好，主人来陪本鸟玩！",
            "啾~主人来了！本鸟飞过来蹭蹭~",
        ],
        "鱼": [
            "咕咕~主人来看本鱼啦，吐个泡泡欢迎你~🐟",
            "咕噜咕噜~主人好呀，本鱼游个圈圈给你看！",
            "咕~今天的水温刚刚好，主人也来泡泡？",
            "咕咕~主人来了，本鱼好开心（摆尾）~",
        ],
        "兔子": [
            "嘟嘟~主人好！本兔蹦蹦跳跳欢迎你！🐰",
            "嘟~主人来啦，本兔的耳朵都竖起来了！",
            "嘟嘟~主人摸摸本兔的头好不好？",
            "嘟~本兔今天也很乖哦，有没有胡萝卜奖励？",
        ],
    ]

    private func tryPresetReply(for text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.count <= 10 else { return nil }
        let matched = Self.greetingKeywords.contains { trimmed.contains($0) }
        guard matched else { return nil }

        let species = pet.speciesName
        let pool = Self.presetReplies[species] ?? Self.presetReplies["狗"]!
        return pool.randomElement()
    }

    // MARK: - 发送消息

    private func sendMessage() {
        guard !inputText.isEmpty else { return }

        // 预设回复拦截（不消耗额度，不调 API）
        if let preset = tryPresetReply(for: inputText) {
            let userMessage = PetChatMessage(role: .user, content: inputText, timestamp: Date())
            messages.append(userMessage)
            inputText = ""

            // 模拟短暂延迟
            isTyping = true
            Task {
                try? await Task.sleep(nanoseconds: 500_000_000)
                await MainActor.run {
                    messages.append(PetChatMessage(role: .pet, content: preset, timestamp: Date()))
                    isTyping = false
                }
            }
            return
        }

        // 用量检查
        let (allowed, _, _) = UsageManager.shared.canUse(.chat)
        if !allowed {
            showPaywall = true
            return
        }

        // 记录用量
        UsageManager.shared.recordUsage(.chat)

        let userMessage = PetChatMessage(
            role: .user,
            content: inputText,
            timestamp: Date()
        )
        messages.append(userMessage)

        let sentText = inputText
        inputText = ""
        isTyping = true

        Task {
            do {
                let (reply, status) = try await PetMemoryService.shared.chatWithPet(
                    pet: pet,
                    message: sentText
                )

                await MainActor.run {
                    self.memoryStatus = status

                    let petMessage = PetChatMessage(
                        role: .pet,
                        content: reply,
                        timestamp: Date()
                    )
                    messages.append(petMessage)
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

// MARK: - 记忆信息弹窗

struct MemoryInfoSheet: View {
    let pet: Pet
    let memoryStatus: MemoryStatus?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section(L("记忆状态", "Memory Status")) {
                    HStack {
                        Text(L("长期记忆", "Long-term Memory"))
                        Spacer()
                        if memoryStatus?.hasDynamicMemory == true {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "xmark.circle")
                                .foregroundColor(.gray)
                        }
                    }

                    if let ownerName = memoryStatus?.ownerName {
                        HStack {
                            Text(L("记得主人名字", "Remembers Owner's Name"))
                            Spacer()
                            Text(ownerName)
                                .foregroundColor(.secondary)
                        }
                    }

                    if let relationship = memoryStatus?.relationship {
                        HStack {
                            Text(L("关系等级", "Relationship Level"))
                            Spacer()
                            Text(relationship)
                                .foregroundColor(.purple)
                        }
                    }
                }

                if let dm = pet.dynamicMemory {
                    if let likes = dm.likes, !likes.isEmpty {
                        Section(L("记得你喜欢", "Remembers You Like")) {
                            ForEach(likes, id: \.self) { item in
                                Text(item)
                            }
                        }
                    }

                    if let dislikes = dm.dislikes, !dislikes.isEmpty {
                        Section(L("记得你不喜欢", "Remembers You Dislike")) {
                            ForEach(dislikes, id: \.self) { item in
                                Text(item)
                            }
                        }
                    }
                }

                Section(L("说明", "Note")) {
                    Text(L("\(pet.name) 会记住你们的对话内容，并随着互动不断进化性格。", "\(pet.name) will remember your conversations and evolve their personality over time."))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle(L("\(pet.name) 的记忆", "\(pet.name)'s Memory"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("完成", "Done")) {
                        dismiss()
                    }
                }
            }
            #endif
        }
    }
}

// MARK: - 聊天气泡

struct MemoryChatBubble: View {
    let message: PetChatMessage
    let pet: Pet

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user {
                Spacer()
            }

            if message.role == .pet {
                // 宠物头像
                Image(systemName: pet.avatarName)
                    .font(.system(size: 16))
                    .foregroundColor(.purple)
                    .frame(width: 36, height: 36)
                    .background(Color.purple.opacity(0.1))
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
                        .fill(message.role == .user ? Color.purple : Color.white)
                )

            if message.role == .pet {
                Spacer()
            }
        }
    }
}

// MARK: - 打字中气泡

struct MemoryTypingBubble: View {
    let pet: Pet
    @State private var animating = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: pet.avatarName)
                .font(.system(size: 16))
                .foregroundColor(.purple)
                .frame(width: 36, height: 36)
                .background(Color.purple.opacity(0.1))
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
    PetMemoryChatView(pet: Pet.mockData[0])
}
