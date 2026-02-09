//
//  WeightLogView.swift
//  Petpal
//
//  Created by Claude on 2026/1/14.
//

import SwiftUI
import Charts

struct WeightLogView: View {
    let petName: String
    let weightData: [WeightEntry]
    @Environment(\.dismiss) private var dismiss
    @State private var showAddWeight = false
    @State private var newWeight: String = ""

    private var latestWeight: Double {
        weightData.last?.weight ?? 0
    }

    private var weightChange: Double {
        guard weightData.count >= 2 else { return 0 }
        let last = weightData[weightData.count - 1].weight
        let previous = weightData[weightData.count - 2].weight
        return last - previous
    }

    private var averageWeight: Double {
        guard !weightData.isEmpty else { return 0 }
        return weightData.map(\.weight).reduce(0, +) / Double(weightData.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 当前体重卡片
                    currentWeightCard

                    // 统计信息
                    statsSection

                    // 体重曲线
                    chartSection

                    // 历史记录
                    historySection
                }
                .padding()
            }
            .background(Color.gray.opacity(0.1))
            .navigationTitle(L("\(petName)的体重", "\(petName)'s Weight"))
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
                        showAddWeight = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddWeight) {
                addWeightSheet
            }
        }
    }

    private var currentWeightCard: some View {
        VStack(spacing: 8) {
            Text(L("当前体重", "Current Weight"))
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(String(format: "%.1f", latestWeight))
                    .font(.system(size: 48, weight: .bold))
                    .foregroundColor(.orange)

                Text("kg")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            if weightChange != 0 {
                HStack(spacing: 4) {
                    Image(systemName: weightChange > 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption)

                    Text(String(format: "%+.1f kg", weightChange))
                        .font(.caption)
                }
                .foregroundColor(weightChange > 0 ? .red : .green)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(
                    (weightChange > 0 ? Color.red : Color.green).opacity(0.1)
                )
                .cornerRadius(12)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 2)
    }

    private var statsSection: some View {
        HStack(spacing: 12) {
            StatCard(
                title: L("最高", "Max"),
                value: String(format: "%.1f", weightData.map(\.weight).max() ?? 0),
                unit: "kg",
                color: .red
            )

            StatCard(
                title: L("最低", "Min"),
                value: String(format: "%.1f", weightData.map(\.weight).min() ?? 0),
                unit: "kg",
                color: .green
            )

            StatCard(
                title: L("平均", "Average"),
                value: String(format: "%.1f", averageWeight),
                unit: "kg",
                color: .blue
            )
        }
    }

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("体重趋势", "Weight Trend"))
                .font(.headline)

            Chart(weightData) { entry in
                LineMark(
                    x: .value(L("月份", "Month"), entry.month),
                    y: .value(L("体重", "Weight"), entry.weight)
                )
                .foregroundStyle(Color.orange)
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value(L("月份", "Month"), entry.month),
                    y: .value(L("体重", "Weight"), entry.weight)
                )
                .foregroundStyle(Color.orange)

                AreaMark(
                    x: .value(L("月份", "Month"), entry.month),
                    y: .value(L("体重", "Weight"), entry.weight)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.orange.opacity(0.3), Color.orange.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.catmullRom)
            }
            .frame(height: 200)
            .chartYScale(domain: .automatic(includesZero: false))
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 2)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("历史记录", "History"))
                .font(.headline)

            ForEach(weightData.reversed()) { entry in
                HStack {
                    Text(entry.month)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(width: 60, alignment: .leading)

                    Spacer()

                    Text(String(format: "%.1f kg", entry.weight))
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                .padding(.vertical, 8)

                if entry.id != weightData.first?.id {
                    Divider()
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 2)
    }

    private var addWeightSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text(L("记录体重", "Log Weight"))
                    .font(.headline)

                HStack(alignment: .lastTextBaseline) {
                    TextField("0.0", text: $newWeight)
                        .font(.system(size: 48, weight: .bold))
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                        .multilineTextAlignment(.center)
                        .frame(width: 120)

                    Text("kg")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }

                Text("今天 \(Date(), style: .date)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Button {
                    // Save weight
                    showAddWeight = false
                } label: {
                    Text(L("保存", "Save"))
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .cornerRadius(16)
                }
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("取消", "Cancel")) {
                        showAddWeight = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(color)

                Text(unit)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    WeightLogView(petName: "Momo", weightData: [
        WeightEntry(month: "7月", weight: 4.2),
        WeightEntry(month: "8月", weight: 4.3),
        WeightEntry(month: "9月", weight: 4.5),
        WeightEntry(month: "10月", weight: 4.4),
        WeightEntry(month: "11月", weight: 4.6),
        WeightEntry(month: "12月", weight: 4.5)
    ])
}
