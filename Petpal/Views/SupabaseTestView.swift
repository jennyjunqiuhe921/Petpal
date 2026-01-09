//
//  SupabaseTestView.swift
//  Petpal
//
//  Created by Claude on 2026/1/9.
//

import SwiftUI
import Supabase

// Supabase 客户端实例
let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://rdimpabyudcqemefldgv.supabase.co")!,
    supabaseKey: "sb_publishable_pU2lMEZQ1_FB6mE7UBJdQA_hCJsoHQX"
)

struct SupabaseTestView: View {
    @State private var isConnected: Bool? = nil
    @State private var debugLog: String = "点击下方按钮开始测试连接..."
    @State private var isTesting = false

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // 状态图标
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.2))
                        .frame(width: 120, height: 120)

                    Image(systemName: statusIcon)
                        .font(.system(size: 60))
                        .foregroundColor(statusColor)
                }
                .padding(.top, 40)

                // 调试日志文本框
                ScrollView {
                    Text(debugLog)
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.primary)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal, 24)

                // 测试按钮
                Button {
                    testConnection()
                } label: {
                    HStack {
                        if isTesting {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .frame(width: 20, height: 20)
                        }
                        Text(isTesting ? "测试中..." : "测试连接")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [Color.orange, Color.yellow],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.orange.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .disabled(isTesting)
                .padding(.horizontal, 24)

                Spacer()
            }
            .navigationTitle("Supabase 连接测试")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // 状态图标
    private var statusIcon: String {
        switch isConnected {
        case true:
            return "checkmark.circle.fill"
        case false:
            return "exclamationmark.circle.fill"
        case nil:
            return "questionmark.circle.fill"
        }
    }

    // 状态颜色
    private var statusColor: Color {
        switch isConnected {
        case true:
            return .green
        case false:
            return .red
        case nil:
            return .gray
        }
    }

    // 测试连接逻辑
    private func testConnection() {
        isTesting = true
        debugLog = "开始测试连接...\n"
        debugLog += "目标: https://rdimpabyudcqemefldgv.supabase.co\n"
        debugLog += "----------------------------------------\n"

        Task {
            do {
                debugLog += "正在发送测试请求...\n"

                // 故意查询一个不存在的表
                let _: [String] = try await supabase
                    .from("non_existent_table")
                    .select()
                    .execute()
                    .value

                // 如果没有抛出错误（不太可能），说明表存在
                await MainActor.run {
                    debugLog += "意外：查询成功（表可能存在）\n"
                    isConnected = true
                    isTesting = false
                }

            } catch {
                await MainActor.run {
                    debugLog += "收到响应错误：\n"
                    debugLog += "\(error.localizedDescription)\n"
                    debugLog += "----------------------------------------\n"

                    let errorString = error.localizedDescription.lowercased()

                    // 判断错误类型
                    if errorString.contains("pgrst") ||
                       errorString.contains("could not find the table") ||
                       errorString.contains("relation") && errorString.contains("does not exist") {

                        debugLog += "✅ 连接成功（服务器已响应）\n"
                        debugLog += "说明：虽然表不存在，但成功连接到 Supabase 服务器\n"
                        isConnected = true

                    } else if errorString.contains("hostname") ||
                              errorString.contains("url") ||
                              errorString.contains("nsurlerrordomain") {

                        debugLog += "❌ 连接失败：URL 错误或无网络\n"
                        debugLog += "请检查：\n"
                        debugLog += "1. 网络连接是否正常\n"
                        debugLog += "2. Supabase URL 是否正确\n"
                        isConnected = false

                    } else {
                        debugLog += "⚠️ 其他错误：\n"
                        debugLog += "\(error)\n"
                        isConnected = false
                    }

                    isTesting = false
                }
            }
        }
    }
}

#Preview {
    SupabaseTestView()
}
