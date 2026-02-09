//
//  VaccineReminderView.swift
//  Petpal
//
//  Created by Claude on 2026/1/14.
//

import SwiftUI

struct Vaccine: Identifiable {
    let id = UUID()
    let name: String
    let lastDate: Date?
    let nextDate: Date?
    let interval: Int // 间隔月数
    var isCompleted: Bool
}

struct VaccineReminderView: View {
    let petName: String
    @Environment(\.dismiss) private var dismiss
    @State private var vaccines: [Vaccine] = [
        Vaccine(
            name: "狂犬疫苗",
            lastDate: Calendar.current.date(byAdding: .month, value: -10, to: Date()),
            nextDate: Calendar.current.date(byAdding: .month, value: 2, to: Date()),
            interval: 12,
            isCompleted: true
        ),
        Vaccine(
            name: "犬瘟热疫苗",
            lastDate: Calendar.current.date(byAdding: .month, value: -11, to: Date()),
            nextDate: Calendar.current.date(byAdding: .month, value: 1, to: Date()),
            interval: 12,
            isCompleted: true
        ),
        Vaccine(
            name: "细小病毒疫苗",
            lastDate: nil,
            nextDate: Date(),
            interval: 12,
            isCompleted: false
        ),
        Vaccine(
            name: "驱虫药",
            lastDate: Calendar.current.date(byAdding: .month, value: -2, to: Date()),
            nextDate: Calendar.current.date(byAdding: .month, value: 1, to: Date()),
            interval: 3,
            isCompleted: true
        )
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // 即将到期提醒
                    upcomingSection

                    // 所有疫苗列表
                    allVaccinesSection
                }
                .padding()
            }
            .background(Color.gray.opacity(0.1))
            .navigationTitle(L("\(petName)的疫苗", "\(petName)'s Vaccines"))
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
                        // Add new vaccine record
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }

    private var upcomingSection: some View {
        let upcomingVaccines = vaccines.filter { vaccine in
            guard let nextDate = vaccine.nextDate else { return false }
            let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: nextDate).day ?? 0
            return daysUntil <= 30 && daysUntil >= 0
        }

        return Group {
            if !upcomingVaccines.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text(L("即将到期", "Due Soon"))
                            .font(.headline)
                    }

                    ForEach(upcomingVaccines) { vaccine in
                        UpcomingVaccineCard(vaccine: vaccine)
                    }
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .cornerRadius(16)
            }
        }
    }

    private var allVaccinesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("疫苗记录", "Vaccines"))
                .font(.headline)
                .padding(.top, 8)

            ForEach(vaccines) { vaccine in
                VaccineCard(vaccine: vaccine)
            }
        }
    }
}

struct UpcomingVaccineCard: View {
    let vaccine: Vaccine

    private var daysUntil: Int {
        guard let nextDate = vaccine.nextDate else { return 0 }
        return Calendar.current.dateComponents([.day], from: Date(), to: nextDate).day ?? 0
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(vaccine.name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(daysUntil == 0 ? L("今天到期", "Due Today") : L("\(daysUntil)天后到期", "\(daysUntil) days until due"))
                    .font(.caption)
                    .foregroundColor(daysUntil <= 7 ? .red : .orange)
            }

            Spacer()

            Button(L("预约", "Book")) {
                // Schedule appointment
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.orange)
            .foregroundColor(.white)
            .cornerRadius(8)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
    }
}

struct VaccineCard: View {
    let vaccine: Vaccine

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/M/d"
        return formatter
    }

    var body: some View {
        HStack {
            ZStack {
                Circle()
                    .fill(vaccine.isCompleted ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
                    .frame(width: 44, height: 44)

                Image(systemName: vaccine.isCompleted ? "checkmark.seal.fill" : "syringe")
                    .foregroundColor(vaccine.isCompleted ? .green : .gray)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(vaccine.name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                HStack(spacing: 8) {
                    if let lastDate = vaccine.lastDate {
                        Text(L("上次: \(dateFormatter.string(from: lastDate))", "Last: \(dateFormatter.string(from: lastDate))"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if let nextDate = vaccine.nextDate {
                        Text(L("下次: \(dateFormatter.string(from: nextDate))", "Next: \(dateFormatter.string(from: nextDate))"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()

            Text(L("每\(vaccine.interval)个月", "Every \(vaccine.interval) months"))
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    VaccineReminderView(petName: "Momo")
}
