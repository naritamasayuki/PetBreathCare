import SwiftUI
import SwiftData

/// ホーム画面（今日のサマリー・服薬チェック・ワンタップ計測導線）
struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.locale) private var locale
    @EnvironmentObject private var storeManager: StoreManager

    let pets: [Pet]
    let selectedPet: Pet?
    let onSelectPet: (Pet) -> Void
    let onStartMeasure: () -> Void
    let onShowPaywall: () -> Void

    @State private var showAddMedication: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let pet = selectedPet {
                        latestStatusCard(for: pet)
                        medicationCard(for: pet)
                        recommendedCareCard
                        BannerAdContainer()
                    }
                }
                .padding()
            }
            .navigationTitle(String(localized: "tab.today", defaultValue: "ホーム"))
            .toolbar {
                if pets.count > 1 {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            ForEach(pets) { pet in
                                Button {
                                    onSelectPet(pet)
                                } label: {
                                    Label(pet.name, systemImage: pet.species.systemImageName)
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: selectedPet?.species.systemImageName ?? "pawprint.fill")
                                Text(selectedPet?.name ?? "")
                                    .fontWeight(.semibold)
                                Image(systemName: "chevron.down")
                                    .font(.caption2)
                            }
                        }
                    }
                } else if let pet = selectedPet {
                    ToolbarItem(placement: .topBarLeading) {
                        Label(pet.name, systemImage: pet.species.systemImageName)
                            .font(.subheadline.weight(.semibold))
                    }
                }

                if !storeManager.isPro {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: onShowPaywall) {
                            Label(String(localized: "badge.pro", defaultValue: "Pro"), systemImage: "crown.fill")
                                .font(.caption.weight(.bold))
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddMedication) {
                if let pet = selectedPet {
                    MedicationEditorView(pet: pet, medication: nil)
                }
            }
            .alert(
                String(localized: "common.error", defaultValue: "エラー"),
                isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
            ) {
                Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    @ViewBuilder
    private func latestStatusCard(for pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "today.latest.title", defaultValue: "最新の安静時呼吸数"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if let latest = pet.latestRecord {
                    StatusBadge(
                        status: BreathingCalculator.evaluateStatus(
                            bpm: latest.bpm,
                            warningThreshold: pet.thresholdWarningBpm,
                            alertThreshold: pet.thresholdAlertBpm
                        )
                    )
                }
            }

            if let latest = pet.latestRecord {
                let status = BreathingCalculator.evaluateStatus(
                    bpm: latest.bpm,
                    warningThreshold: pet.thresholdWarningBpm,
                    alertThreshold: pet.thresholdAlertBpm
                )
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(String(format: "%.1f", latest.bpm))
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                    Text(String(localized: "unit.bpm", defaultValue: "回/分"))
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(latest.state.localizedName)
                            .font(.caption.weight(.medium))
                        Text(latest.measuredAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(status.localizedAdvice)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text(String(localized: "today.latest.empty", defaultValue: "まだ呼吸数の記録がありません。\n眠っている時や安静時に計測してみましょう。"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            }

            Button(action: onStartMeasure) {
                Label(String(localized: "today.action.measure", defaultValue: "今すぐ呼吸数を計測"), systemImage: "lungs.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)

            // 医療免責事項（診断の代替ではない旨を常時明記）
            Text(String(localized: "medical.disclaimer.full", defaultValue: "本アプリは獣医療機器ではなく、飼い主による日々の記録を補助するツールです。診断や投薬判断の代替にはなりません。異常を感じた場合は速やかにかかりつけの獣医師へご相談ください。"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private func medicationCard(for pet: Pet) -> some View {
        let medications = (pet.medications ?? [])
            .filter(\.isEnabled)
            .sorted { $0.createdAt < $1.createdAt }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(String(localized: "today.medications.title", defaultValue: "今日のお薬"), systemImage: "pills.fill")
                    .font(.headline)
                Spacer()
                Button {
                    showAddMedication = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .accessibilityLabel(String(localized: "medication.add", defaultValue: "お薬を追加"))
            }

            if medications.isEmpty {
                Text(String(localized: "today.medications.empty", defaultValue: "お薬・サプリのリマインダーを登録すると、毎晩の記録忘れを防げます。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                ForEach(medications) { med in
                    ForEach(med.scheduleTimes, id: \.self) { time in
                        let key = BreathingCalculator.scheduledKey(date: Date(), timeString: time)
                        let isTaken = (med.logs ?? []).contains(where: { $0.scheduledKey == key && !$0.isSkipped })
                        Button {
                            toggleMedicationLog(med: med, petId: pet.id, scheduledKey: key, isTaken: isTaken)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: isTaken ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(isTaken ? .green : .secondary)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(med.name)
                                        .font(.subheadline.weight(.medium))
                                        .strikethrough(isTaken)
                                        .foregroundStyle(.primary)
                                    HStack(spacing: 8) {
                                        Text(BreathingCalculator.formatTimeString(time, locale: locale))
                                        if !med.dosage.isEmpty {
                                            Text(med.dosage)
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var recommendedCareCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(String(localized: "care.section.title", defaultValue: "おうちケアに役立つアイテム"), systemImage: "bag.fill")
                    .font(.headline)
                Spacer()
                Text("PR")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 4))
            }

            ForEach(AffiliateLinkBuilder.recommendedItems) { item in
                if let url = item.url(locale: locale) {
                    Link(destination: url) {
                        HStack(spacing: 12) {
                            Image(systemName: item.systemImageName)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 24)
                            Text(item.localizedTitle())
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private func toggleMedicationLog(med: Medication, petId: UUID, scheduledKey: String, isTaken: Bool) {
        if isTaken {
            if let existing = (med.logs ?? []).first(where: { $0.scheduledKey == scheduledKey }) {
                modelContext.delete(existing)
            }
        } else {
            let log = MedicationLog(medication: med, petId: petId, scheduledKey: scheduledKey, takenAt: Date())
            modelContext.insert(log)
        }
        do {
            try modelContext.save()
        } catch {
            AppLogger.data.error("Failed to toggle medication log: \(error.localizedDescription)")
            errorMessage = String(localized: "error.save.failed", defaultValue: "データの保存に失敗しました。もう一度お試しください。")
        }
    }
}
