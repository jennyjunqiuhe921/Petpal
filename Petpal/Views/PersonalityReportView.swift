//
//  PersonalityReportView.swift
//  Petpal
//
//  性格诊断报告页面
//

import SwiftUI

struct PersonalityReportView: View {
    let petName: String
    let result: PersonalityAnalysisResult
    let onSave: () -> Void
    let onRetry: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 标题区域
                    headerSection

                    // MBTI 类型
                    mbtiSection

                    // 性格特质评分
                    traitsSection

                    // 说话风格
                    styleSection

                    // AI 评语
                    vibeSection

                    // 操作按钮
                    actionButtons
                }
                .padding()
            }
            .background(
                LinearGradient(
                    colors: [Color.orange.opacity(0.1), Color.pink.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .navigationTitle(L("性格分析报告", "Personality Report"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("关闭", "Close")) {
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - 子视图

    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 50))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.orange, .pink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text(L("\(petName) 的性格档案", "\(petName)'s Personality Profile"))
                .font(.title.bold())

            Text(L("性格分析报告", "Personality Report"))
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical)
    }

    private var mbtiSection: some View {
        VStack(spacing: 12) {
            Text(L("性格类型", "Personality Type"))
                .font(.headline)
                .foregroundColor(.secondary)

            Text(result.personality)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.orange, .pink],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
    }

    private var traitsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L("性格特质", "Traits"))
                .font(.headline)

            TraitRow(name: L("攻击力", "Attack"), icon: "flame.fill", value: result.traits.attack, color: .red)
            TraitRow(name: L("贪吃度", "Foodie"), icon: "fork.knife", value: result.traits.foodie, color: .orange)
            TraitRow(name: L("活力值", "Energy"), icon: "bolt.fill", value: result.traits.energy, color: .yellow)
            TraitRow(name: L("粘人度", "Clingy"), icon: "heart.fill", value: result.traits.clingy, color: .pink)
            TraitRow(name: L("智商", "IQ"), icon: "brain.head.profile", value: result.traits.smart, color: .purple)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
    }

    private var styleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "quote.opening")
                    .foregroundColor(.orange)
                Text(L("说话风格", "Speaking Style"))
                    .font(.headline)
            }

            Text(result.speakingStyle)
                .font(.body)
                .foregroundColor(.primary)

            HStack {
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
                Text(L("口头禅", "Catchphrase"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)

            Text("「\(result.catchphrase)」")
                .font(.title3.italic())
                .foregroundColor(.orange)
                .padding(.leading, 8)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
    }

    private var vibeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkle")
                    .foregroundColor(.orange)
                Text(L("评语", "Summary"))
                    .font(.headline)
            }

            Text(result.vibeDescription)
                .font(.body)
                .foregroundColor(.secondary)
                .lineSpacing(6)
        }
        .padding()
        .background(
            LinearGradient(
                colors: [Color.orange.opacity(0.1), Color.pink.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                onSave()
                dismiss()
            } label: {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text(L("准确！保存档案", "Accurate! Save Profile"))
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [.orange, .pink],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
            }

            Button {
                onRetry()
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text(L("不准，重测", "Redo Analysis"))
                }
                .font(.headline)
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.white)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.orange, lineWidth: 2)
                )
            }
        }
        .padding(.vertical)
    }
}

// MARK: - 辅助组件

struct TraitRow: View {
    let name: String
    let icon: String
    let value: Int  // 1-5
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 24)

            Text(name)
                .font(.subheadline)
                .foregroundColor(.primary)
                .frame(width: 60, alignment: .leading)

            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { index in
                    Image(systemName: index <= value ? "star.fill" : "star")
                        .font(.caption)
                        .foregroundColor(index <= value ? color : Color.gray.opacity(0.3))
                }
            }

            Spacer()

            Text("\(value)/5")
                .font(.caption.bold())
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - 预览

#Preview {
    PersonalityReportView(
        petName: "Momo",
        result: PersonalityAnalysisResult(
            personality: "ENFP",
            speakingStyle: "热情活泼，喜欢用可爱的语气说话",
            catchphrase: "喵呜~主人最棒啦！",
            vibeDescription: "Momo 是一只充满活力的小猫咪，对世界充满好奇。它热爱社交，总是用温柔的语气和主人交流，是一个天生的开心果。",
            traits: PersonalityTraits(
                attack: 2,
                foodie: 5,
                energy: 4,
                clingy: 5,
                smart: 4
            )
        ),
        onSave: { print("保存") },
        onRetry: { print("重测") }
    )
}
