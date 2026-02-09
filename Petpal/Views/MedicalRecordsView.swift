//
//  MedicalRecordsView.swift
//  Petpal
//
//  Created by Claude on 2026/1/14.
//

import SwiftUI

struct MedicalRecord: Identifiable {
    let id = UUID()
    let date: Date
    let hospital: String
    let diagnosis: String
    let treatment: String
    let doctor: String
    let notes: String
}

struct MedicalRecordsView: View {
    let petName: String
    @Environment(\.dismiss) private var dismiss
    @State private var records: [MedicalRecord] = [
        MedicalRecord(
            date: Calendar.current.date(byAdding: .day, value: -30, to: Date())!,
            hospital: "宠爱动物医院",
            diagnosis: "轻度肠胃炎",
            treatment: "口服益生菌，注意饮食",
            doctor: "王医生",
            notes: "建议一周后复查"
        ),
        MedicalRecord(
            date: Calendar.current.date(byAdding: .month, value: -3, to: Date())!,
            hospital: "阳光宠物诊所",
            diagnosis: "年度体检",
            treatment: "各项指标正常",
            doctor: "李医生",
            notes: "身体健康，继续保持"
        )
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if records.isEmpty {
                        emptyStateView
                    } else {
                        ForEach(records) { record in
                            RecordCard(record: record)
                        }
                    }
                }
                .padding()
            }
            .background(Color.gray.opacity(0.1))
            .navigationTitle(L("\(petName)的病历", "\(petName)'s Medical Records"))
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
                        // Add new record
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))

            Text(L("暂无病历记录", "No medical records"))
                .font(.headline)
                .foregroundColor(.secondary)

            Text(L("点击右上角 + 添加新记录", "Tap + to add records"))
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

struct RecordCard: View {
    let record: MedicalRecord

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "cross.case.fill")
                    .foregroundColor(.blue)

                Text(record.hospital)
                    .font(.headline)

                Spacer()

                Text(dateFormatter.string(from: record.date))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                InfoRow(label: L("诊断", "Diagnosis"), value: record.diagnosis)
                InfoRow(label: L("治疗", "Treatment"), value: record.treatment)
                InfoRow(label: L("医生", "Doctor"), value: record.doctor)

                if !record.notes.isEmpty {
                    InfoRow(label: L("备注", "Notes"), value: record.notes)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// InfoRow 已移至 SharedComponents.swift

#Preview {
    MedicalRecordsView(petName: "Momo")
}
