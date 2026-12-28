import SwiftUI
import SwiftData

/// お薬・リマインダー時刻の追加・編集画面
struct MedicationEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager

    let pet: Pet
    let medication: Medication?

    @State private var name: String = ""
    @State private var dosage: String = ""
    @State private var notes: String = ""
    @State private var isEnabled: Bool = true
    @State private var scheduleTimes: [String] = ["20:00"]
    @State private var newTimeDate: Date = {
        Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    }()
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "medication.section.basic", defaultValue: "お薬情報")) {
                    TextField(String(localized: "medication.field.name", defaultValue: "お薬名（例: ベトメディン）"), text: $name)
                    TextField(String(localized: "medication.field.dosage", defaultValue: "用量（任意・例: 半錠）"), text: $dosage)
                    Toggle(String(localized: "medication.field.enabled", defaultValue: "リマインダー通知を有効にする"), isOn: $isEnabled)
                }

                Section(String(localized: "medication.section.times", defaultValue: "通知時刻")) {
                    ForEach(scheduleTimes, id: \.self) { time in
                        Text(BreathingCalculator.formatTimeString(time))
                    }
                    .onDelete { offsets in
                        scheduleTimes.remove(atOffsets: offsets)
                    }

                    HStack {
                        DatePicker(
                            String(localized: "medication.field.addTime", defaultValue: "時刻を追加"),
                            selection: $newTimeDate,
                            displayedComponents: .hourAndMinute
                        )
                        Button(String(localized: "common.add", defaultValue: "追加")) {
                            addScheduleTime()
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Section(String(localized: "medication.field.notes", defaultValue: "メモ（任意）")) {
                    TextField(String(localized: "medication.field.notes.placeholder", defaultValue: "食後、ピルポケット使用など"), text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(medication == nil
                             ? String(localized: "medication.add", defaultValue: "お薬を追加")
                             : String(localized: "medication.edit", defaultValue: "お薬を編集"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common.cancel", defaultValue: "キャンセル")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.save", defaultValue: "保存")) {
                        save()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || scheduleTimes.isEmpty)
                }
            }
            .onAppear {
                if let medication {
                    name = medication.name
                    dosage = medication.dosage
                    notes = medication.notes
                    isEnabled = medication.isEnabled
                    scheduleTimes = medication.scheduleTimes.isEmpty ? ["20:00"] : medication.scheduleTimes
                }
            }
        }
    }

    private func addScheduleTime() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: newTimeDate)
        let hour = components.hour ?? 8
        let minute = components.minute ?? 0
        let formatted = String(format: "%02d:%02d", hour, minute)
        if !scheduleTimes.contains(formatted) {
            scheduleTimes.append(formatted)
            scheduleTimes.sort()
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let target: Medication
        if let medication {
            medication.name = trimmedName
            medication.dosage = dosage.trimmingCharacters(in: .whitespacesAndNewlines)
            medication.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            medication.isEnabled = isEnabled
            medication.scheduleTimes = scheduleTimes
            target = medication
        } else {
            let newMed = Medication(
                pet: pet,
                name: trimmedName,
                dosage: dosage.trimmingCharacters(in: .whitespacesAndNewlines),
                scheduleTimes: scheduleTimes,
                isEnabled: isEnabled,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            modelContext.insert(newMed)
            target = newMed
        }

        do {
            try modelContext.save()
            Task {
                if isEnabled {
                    await notificationManager.requestAuthorization()
                }
                await notificationManager.syncNotifications(for: target)
            }
            dismiss()
        } catch {
            AppLogger.data.error("Failed to save medication: \(error.localizedDescription)")
            errorMessage = String(localized: "error.save.failed", defaultValue: "データの保存に失敗しました。もう一度お試しください。")
        }
    }
}
