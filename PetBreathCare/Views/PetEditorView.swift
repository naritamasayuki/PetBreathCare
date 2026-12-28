import SwiftUI
import SwiftData

/// ペット情報の追加・編集画面
struct PetEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let pet: Pet?
    let nextSortOrder: Int
    let onSaved: (Pet) -> Void

    @State private var name: String = ""
    @State private var species: PetSpecies = .dog
    @State private var breed: String = ""
    @State private var weightText: String = ""
    @State private var warningThreshold: Int = 30
    @State private var alertThreshold: Int = 40
    @State private var note: String = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "pet.section.basic", defaultValue: "基本情報")) {
                    TextField(String(localized: "pet.field.name", defaultValue: "お名前"), text: $name)
                    Picker(String(localized: "pet.field.species", defaultValue: "種類"), selection: $species) {
                        ForEach(PetSpecies.allCases) { item in
                            Text(item.localizedName).tag(item)
                        }
                    }
                    TextField(String(localized: "pet.field.breed", defaultValue: "犬種・猫種（任意）"), text: $breed)
                    TextField(String(localized: "pet.field.weight", defaultValue: "体重 kg（任意）"), text: $weightText)
                        .keyboardType(.decimalPad)
                }

                Section(String(localized: "pet.field.threshold", defaultValue: "呼吸数の目安しきい値（1分あたり）")) {
                    Stepper(value: $warningThreshold, in: 15...60) {
                        Text(String(
                            format: String(localized: "pet.threshold.warning.value", defaultValue: "注意ライン: %d 回/分"),
                            warningThreshold
                        ))
                    }
                    Stepper(value: $alertThreshold, in: max(warningThreshold + 1, 20)...80) {
                        Text(String(
                            format: String(localized: "pet.threshold.alert.value", defaultValue: "要相談ライン: %d 回/分"),
                            alertThreshold
                        ))
                    }
                }

                Section(String(localized: "pet.field.note", defaultValue: "メモ（かかりつけ病院など）")) {
                    TextField(String(localized: "pet.field.note.placeholder", defaultValue: "任意"), text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(pet == nil
                             ? String(localized: "pet.add.title", defaultValue: "ペットを追加")
                             : String(localized: "pet.edit.title", defaultValue: "ペットを編集"))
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
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let pet {
                    name = pet.name
                    species = pet.species
                    breed = pet.breed
                    weightText = pet.weightKg.map { String(format: "%.1f", $0) } ?? ""
                    warningThreshold = pet.thresholdWarningBpm
                    alertThreshold = pet.thresholdAlertBpm
                    note = pet.note
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let parsedWeight = Double(weightText.replacingOccurrences(of: ",", with: "."))
        let safeAlert = max(warningThreshold + 1, alertThreshold)

        let target: Pet
        if let pet {
            pet.name = trimmedName
            pet.species = species
            pet.breed = breed.trimmingCharacters(in: .whitespacesAndNewlines)
            pet.weightKg = parsedWeight
            pet.thresholdWarningBpm = warningThreshold
            pet.thresholdAlertBpm = safeAlert
            pet.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            target = pet
        } else {
            let newPet = Pet(
                name: trimmedName,
                species: species,
                breed: breed.trimmingCharacters(in: .whitespacesAndNewlines),
                weightKg: parsedWeight,
                thresholdWarningBpm: warningThreshold,
                thresholdAlertBpm: safeAlert,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                sortOrder: nextSortOrder
            )
            modelContext.insert(newPet)
            target = newPet
        }

        do {
            try modelContext.save()
            onSaved(target)
            dismiss()
        } catch {
            AppLogger.data.error("Failed to save pet: \(error.localizedDescription)")
            errorMessage = String(localized: "error.save.failed", defaultValue: "データの保存に失敗しました。もう一度お試しください。")
        }
    }
}
