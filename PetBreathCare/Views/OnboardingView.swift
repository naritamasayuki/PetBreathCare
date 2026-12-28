import SwiftUI
import SwiftData

/// 初回起動時のペット登録＆医療免責オンボーディング
struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var name: String = ""
    @State private var species: PetSpecies = .dog
    @State private var breed: String = ""
    @State private var warningThreshold: Int = 30
    @State private var alertThreshold: Int = 40
    @State private var errorMessage: String?

    let onComplete: (Pet) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: "lungs.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.accentColor)

                        Text(String(localized: "onboarding.title", defaultValue: "毎日の呼吸数＆心臓ケアを\nかんたんに記録"))
                            .font(.title2.bold())

                        Text(String(localized: "onboarding.subtitle", defaultValue: "まずは見守るペットの情報を登録しましょう。後からいつでも変更できます。"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "pet.field.name", defaultValue: "お名前"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField(String(localized: "pet.field.name.placeholder", defaultValue: "例: ココア"), text: $name)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "pet.field.species", defaultValue: "種類"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Picker(String(localized: "pet.field.species", defaultValue: "種類"), selection: $species) {
                                ForEach(PetSpecies.allCases) { item in
                                    Text(item.localizedName).tag(item)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "pet.field.breed", defaultValue: "犬種・猫種（任意）"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField(String(localized: "pet.field.breed.placeholder", defaultValue: "例: チワワ / スコティッシュフォールド"), text: $breed)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(String(localized: "pet.field.threshold", defaultValue: "呼吸数の目安しきい値（1分あたり）"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)

                            Stepper(value: $warningThreshold, in: 15...60) {
                                Text(String(
                                    format: String(localized: "pet.threshold.warning.value", defaultValue: "注意ライン: %d 回/分"),
                                    warningThreshold
                                ))
                                .font(.subheadline)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            }
                            Stepper(value: $alertThreshold, in: max(warningThreshold + 1, 20)...80) {
                                Text(String(
                                    format: String(localized: "pet.threshold.alert.value", defaultValue: "要相談ライン: %d 回/分"),
                                    alertThreshold
                                ))
                                .font(.subheadline)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))

                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.secondary)
                        Text(String(localized: "medical.disclaimer.full", defaultValue: "本アプリは獣医療機器ではなく、飼い主による日々の記録を補助するツールです。診断や投薬判断の代替にはなりません。異常を感じた場合は速やかにかかりつけの獣医師へご相談ください。"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    Button(action: saveAndStart) {
                        Text(String(localized: "onboarding.start", defaultValue: "はじめる"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func saveAndStart() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let safeAlert = max(warningThreshold + 1, alertThreshold)
        let pet = Pet(
            name: trimmedName,
            species: species,
            breed: breed.trimmingCharacters(in: .whitespacesAndNewlines),
            thresholdWarningBpm: warningThreshold,
            thresholdAlertBpm: safeAlert,
            sortOrder: 0
        )
        modelContext.insert(pet)
        do {
            try modelContext.save()
            onComplete(pet)
        } catch {
            AppLogger.data.error("Failed to save onboarding pet: \(error.localizedDescription)")
            errorMessage = String(localized: "error.save.failed", defaultValue: "データの保存に失敗しました。もう一度お試しください。")
        }
    }
}
