//
//  LabArchiveView.swift
//  Petpal
//
//  Created by Claude on 2026/1/14.
//

import SwiftUI

struct LabReport: Identifiable {
    let id = UUID()
    let date: Date
    let type: String
    let hospital: String
    let summary: String
    let isNormal: Bool
    let imageNames: [String] // 化验单图片
}

struct LabArchiveView: View {
    let petName: String
    @Environment(\.dismiss) private var dismiss
    @State private var reports: [LabReport] = [
        LabReport(
            date: Calendar.current.date(byAdding: .day, value: -7, to: Date())!,
            type: "血常规",
            hospital: "宠爱动物医院",
            summary: "各项指标正常",
            isNormal: true,
            imageNames: []
        ),
        LabReport(
            date: Calendar.current.date(byAdding: .month, value: -1, to: Date())!,
            type: "生化全套",
            hospital: "阳光宠物诊所",
            summary: "肝功能轻度异常，建议复查",
            isNormal: false,
            imageNames: []
        ),
        LabReport(
            date: Calendar.current.date(byAdding: .month, value: -3, to: Date())!,
            type: "尿常规",
            hospital: "宠爱动物医院",
            summary: "各项指标正常",
            isNormal: true,
            imageNames: []
        )
    ]
    @State private var selectedFilter: LabFilter = .all

    enum LabFilter: String, CaseIterable {
        case all = "全部"
        case normal = "正常"
        case abnormal = "异常"

        var localizedName: String {
            switch self {
            case .all: return L("全部", "All")
            case .normal: return L("正常", "Normal")
            case .abnormal: return L("异常", "Abnormal")
            }
        }
    }

    private var filteredReports: [LabReport] {
        switch selectedFilter {
        case .all:
            return reports
        case .normal:
            return reports.filter { $0.isNormal }
        case .abnormal:
            return reports.filter { !$0.isNormal }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 筛选器
                filterSection

                ScrollView {
                    VStack(spacing: 16) {
                        if filteredReports.isEmpty {
                            emptyStateView
                        } else {
                            ForEach(filteredReports) { report in
                                LabReportCard(report: report)
                            }
                        }
                    }
                    .padding()
                }
            }
            .background(Color.gray.opacity(0.1))
            .navigationTitle(L("\(petName)的化验单", "\(petName)'s Lab Reports"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("关闭", "Close")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        // Add new report
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }

    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LabFilter.allCases, id: \.self) { filter in
                    Button {
                        withAnimation {
                            selectedFilter = filter
                        }
                    } label: {
                        Text(filter.localizedName)
                            .font(.subheadline)
                            .fontWeight(selectedFilter == filter ? .semibold : .regular)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                selectedFilter == filter ? Color.purple : Color.gray.opacity(0.1)
                            )
                            .foregroundColor(selectedFilter == filter ? .white : .primary)
                            .cornerRadius(20)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
        .background(Color.white)
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "flask")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))

            Text(L("暂无化验记录", "No lab records yet"))
                .font(.headline)
                .foregroundColor(.secondary)

            Text(L("点击右上角 + 添加化验单", "Tap + to add lab records"))
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

struct LabReportCard: View {
    let report: LabReport

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                // 类型标签
                Text(report.type)
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.1))
                    .foregroundColor(.purple)
                    .cornerRadius(8)

                // 状态标签
                HStack(spacing: 4) {
                    Image(systemName: report.isNormal ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .font(.caption)
                    Text(report.isNormal ? L("正常", "Normal") : L("异常", "Abnormal"))
                        .font(.caption)
                }
                .foregroundColor(report.isNormal ? .green : .orange)

                Spacer()

                Text(dateFormatter.string(from: report.date))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text(report.summary)
                .font(.subheadline)
                .foregroundColor(.primary)

            HStack {
                Image(systemName: "building.2")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(report.hospital)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Button {
                    // View details
                } label: {
                    HStack(spacing: 4) {
                        Text(L("查看详情", "View Details"))
                            .font(.caption)
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                    }
                    .foregroundColor(.purple)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    LabArchiveView(petName: "Momo")
}
