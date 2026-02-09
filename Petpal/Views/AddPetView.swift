//
//  AddPetView.swift
//  Petpal
//
//  Created by Claude on 2026/1/15.
//

import SwiftUI

struct AddPetView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var petManager = PetManager.shared

    /// 编辑模式：传入已有宠物
    var editingPet: Pet? = nil
    private var isEditing: Bool { editingPet != nil }

    // 表单状态
    @State private var name = ""
    @State private var petType: PetType = .dog
    @State private var breed = ""
    @State private var weight = ""
    @State private var gender: PetGender = .male
    @State private var isNeutered = false
    @State private var selectedTags: Set<PersonalityTag> = []
    @State private var selectedAvatarIndex = 0

    // 可选头像
    private let avatarOptions = [
        ("dog.fill", Color.orange),
        ("cat.fill", Color.purple),
        ("hare.fill", Color.pink),
        ("bird.fill", Color.green),
        ("fish.fill", Color.blue),
        ("pawprint.fill", Color.gray)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 头像选择
                    avatarSection

                    // 基本信息
                    basicInfoSection

                    // 性别和绝育
                    genderSection

                    // 性格标签
                    personalitySection

                    Spacer(minLength: 100)
                }
                .padding()
            }
            .background(Color.gray.opacity(0.05))
            .navigationTitle(isEditing ? L("编辑宠物", "Edit Pet") : L("添加宠物", "Add Pet"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("取消", "Cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("保存", "Save")) {
                        savePet()
                    }
                    .disabled(name.isEmpty || breed.isEmpty)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let pet = editingPet {
                    name = pet.name
                    petType = pet.petType
                    breed = pet.breed
                    weight = pet.weight > 0 ? String(pet.weight) : ""
                    gender = pet.gender
                    isNeutered = pet.isNeutered
                    selectedTags = Set(pet.personalityTags)
                    if let idx = avatarOptions.firstIndex(where: { $0.0 == pet.avatarName }) {
                        selectedAvatarIndex = idx
                    }
                }
            }
        }
    }

    // MARK: - 头像选择
    private var avatarSection: some View {
        VStack(spacing: 16) {
            Text(L("选择头像", "Choose Avatar"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            // 当前选中的头像
            ZStack {
                Circle()
                    .fill(avatarOptions[selectedAvatarIndex].1.opacity(0.2))
                    .frame(width: 100, height: 100)

                Image(systemName: avatarOptions[selectedAvatarIndex].0)
                    .font(.system(size: 50))
                    .foregroundColor(avatarOptions[selectedAvatarIndex].1)
            }

            // 头像选项
            HStack(spacing: 16) {
                ForEach(0..<avatarOptions.count, id: \.self) { index in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            selectedAvatarIndex = index
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(avatarOptions[index].1.opacity(selectedAvatarIndex == index ? 0.3 : 0.1))
                                .frame(width: 50, height: 50)

                            Image(systemName: avatarOptions[index].0)
                                .font(.system(size: 24))
                                .foregroundColor(avatarOptions[index].1)
                        }
                        .overlay(
                            Circle()
                                .stroke(avatarOptions[index].1, lineWidth: selectedAvatarIndex == index ? 2 : 0)
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - 基本信息
    private var basicInfoSection: some View {
        VStack(spacing: 16) {
            Text(L("基本信息", "Basic Info"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            // 宠物类型
            VStack(alignment: .leading, spacing: 8) {
                Text(L("宠物类型", "Pet Type"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                HStack(spacing: 12) {
                    ForEach(PetType.allCases, id: \.self) { type in
                        Button {
                            withAnimation {
                                petType = type
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: type.icon)
                                Text(type.rawValue)
                            }
                            .font(.subheadline)
                            .fontWeight(petType == type ? .semibold : .regular)
                            .foregroundColor(petType == type ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(petType == type ? Color.orange : Color.gray.opacity(0.1))
                            )
                        }
                    }
                }
            }

            // 昵称
            VStack(alignment: .leading, spacing: 8) {
                Text(L("昵称", "Name"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField(L("给宠物起个名字", "Give your pet a name"), text: $name)
                    .padding()
                    .background(Color.gray.opacity(0.05))
                    .cornerRadius(12)
            }

            // 品种
            VStack(alignment: .leading, spacing: 8) {
                Text(L("品种", "Breed"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField(L("如：金毛、英短蓝白", "e.g. Golden Retriever"), text: $breed)
                    .padding()
                    .background(Color.gray.opacity(0.05))
                    .cornerRadius(12)
            }

            // 体重
            VStack(alignment: .leading, spacing: 8) {
                Text(L("体重 (kg)", "Weight (kg)"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField("如：5.5", text: $weight)
                    #if os(iOS)
                    .keyboardType(.decimalPad)
                    #endif
                    .padding()
                    .background(Color.gray.opacity(0.05))
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - 性别和绝育
    private var genderSection: some View {
        VStack(spacing: 16) {
            // 性别选择
            VStack(alignment: .leading, spacing: 12) {
                Text(L("性别", "Gender"))
                    .font(.headline)

                HStack(spacing: 16) {
                    ForEach(PetGender.allCases, id: \.self) { genderOption in
                        Button {
                            withAnimation {
                                gender = genderOption
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Text(genderOption.icon)
                                    .font(.title2)
                                Text(genderOption.rawValue)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(gender == genderOption ? genderOption.color.opacity(0.2) : Color.gray.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(gender == genderOption ? genderOption.color : Color.clear, lineWidth: 2)
                            )
                            .foregroundColor(gender == genderOption ? genderOption.color : .primary)
                        }
                    }
                }
            }

            Divider()

            // 绝育状态
            Toggle(isOn: $isNeutered) {
                HStack {
                    Image(systemName: "cross.case.fill")
                        .foregroundColor(.orange)
                    Text(L("已绝育", "Neutered"))
                        .font(.subheadline)
                }
            }
            .tint(.orange)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - 性格标签
    private var personalitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L("性格标签", "Personality Tags"))
                    .font(.headline)

                Spacer()

                Text(L("已选 \(selectedTags.count) 个", "Selected \(selectedTags.count)"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            FlowLayout(spacing: 10) {
                ForEach(PersonalityTag.availableTags) { tag in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            if selectedTags.contains(tag) {
                                selectedTags.remove(tag)
                            } else {
                                selectedTags.insert(tag)
                            }
                        }
                    } label: {
                        Text(tag.name)
                            .font(.subheadline)
                            .foregroundColor(selectedTags.contains(tag) ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(selectedTags.contains(tag) ? Color.orange : Color.gray.opacity(0.1))
                            )
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    // MARK: - 保存宠物
    private func savePet() {
        if var existing = editingPet {
            // 编辑模式：更新已有宠物
            existing.name = name
            existing.petType = petType
            existing.breed = breed
            existing.avatarName = avatarOptions[selectedAvatarIndex].0
            existing.weight = Double(weight) ?? 0
            existing.gender = gender
            existing.isNeutered = isNeutered
            existing.personalityTags = Array(selectedTags)
            petManager.updatePet(existing)
        } else {
            // 新增模式
            let pet = Pet(
                name: name,
                petType: petType,
                breed: breed,
                avatarName: avatarOptions[selectedAvatarIndex].0,
                weight: Double(weight) ?? 0,
                gender: gender,
                isNeutered: isNeutered,
                personalityTags: Array(selectedTags)
            )
            petManager.addPet(pet)
        }
        dismiss()
    }
}

#Preview {
    AddPetView()
}
