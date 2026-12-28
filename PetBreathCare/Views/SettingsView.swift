import SwiftUI
import SwiftData

/// 設定・ペット管理・お薬管理・Pro案内・匿名フィードバック画面
struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var notificationManager: NotificationManager

    let pets: [Pet]
    let selectedPet: Pet?
    let onSelectPet: (Pet) -> Void
    let onShowPaywall: () -> Void

    @State private var editingPet: Pet?
    @State private var showAddPet: Bool = false
    @State private var editingMedication: Medication?
    @State private var showAddMedication: Bool = false
    @State private var showFeedback: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                // Pro プラン案内
                Section {
                    Button(action: onShowPaywall) {
                        HStack(spacing: 12) {
                            Image(systemName: storeManager.isPro ? "checkmark.seal.fill" : "crown.fill")
                                .font(.title2)
                                .foregroundStyle(storeManager.isPro ? .green : .orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(storeManager.isPro
                                     ? String(localized: "settings.pro.active", defaultValue: "Proプラン利用中")
                                     : String(localized: "settings.pro.upgrade", defaultValue: "Proプランにアップグレード"))
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(storeManager.isPro
                                     ? String(localized: "settings.pro.active.desc", defaultValue: "多頭登録・全期間履歴・PDF出力・広告非表示が有効です。")
                                     : String(localized: "settings.pro.upgrade.desc", defaultValue: "多頭登録・全期間グラフ・長期PDF出力・広告非表示"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if !storeManager.isPro {
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // ペット管理
                Section(String(localized: "settings.section.pets", defaultValue: "ペット管理")) {
                    ForEach(pets) { pet in
                        HStack {
                            Button {
                                onSelectPet(pet)
                            } label: {
                                HStack {
                                    Image(systemName: pet.species.systemImageName)
                                        .foregroundStyle(Color.accentColor)
                                    VStack(alignment: .leading) {
                                        Text(pet.name)
                                            .foregroundStyle(.primary)
                                        Text("\(pet.species.localizedName)\(pet.breed.isEmpty ? "" : " ・ \(pet.breed)")")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if selectedPet?.id == pet.id {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                editingPet = pet
                            } label: {
                                Image(systemName: "pencil.circle")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(String(localized: "common.edit", defaultValue: "編集"))
                        }
                    }

                    Button {
                        if pets.count >= 1 && !storeManager.isPro {
                            onShowPaywall()
                        } else {
                            showAddPet = true
                        }
                    } label: {
                        Label(
                            pets.count >= 1 && !storeManager.isPro
                                ? String(localized: "settings.pet.add.pro", defaultValue: "ペットを追加（Pro）")
                                : String(localized: "settings.pet.add", defaultValue: "ペットを追加"),
                            systemImage: "plus.circle.fill"
                        )
                    }
                }

                // お薬リマインダー管理
                if let pet = selectedPet {
                    Section(String(
                        format: String(localized: "settings.section.medications", defaultValue: "%@のお薬・リマインダー"),
                        pet.name
                    )) {
                        let meds = (pet.medications ?? []).sorted { $0.createdAt < $1.createdAt }
                        ForEach(meds) { med in
                            Button {
                                editingMedication = med
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(med.name)
                                            .foregroundStyle(.primary)
                                        Text(med.scheduleTimes.joined(separator: ", "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(med.isEnabled
                                         ? String(localized: "common.on", defaultValue: "ON")
                                         : String(localized: "common.off", defaultValue: "OFF"))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(med.isEnabled ? .green : .secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { offsets in
                            deleteMedications(meds: meds, offsets: offsets)
                        }

                        Button {
                            showAddMedication = true
                        } label: {
                            Label(String(localized: "medication.add", defaultValue: "お薬を追加"), systemImage: "plus.circle.fill")
                        }
                    }
                }

                // サポート・匿名フィードバック
                Section(String(localized: "settings.section.support", defaultValue: "サポート")) {
                    Button {
                        showFeedback = true
                    } label: {
                        Label(String(localized: "settings.feedback", defaultValue: "匿名で要望・不具合を送る"), systemImage: "bubble.left.and.text.bubble.right")
                    }

                    Button {
                        Task {
                            await notificationManager.requestAuthorization()
                        }
                    } label: {
                        HStack {
                            Label(String(localized: "settings.notification.permission", defaultValue: "通知権限の確認"), systemImage: "bell.badge")
                            Spacer()
                            Text(notificationStatusLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // 医療免責・バージョン
                Section(String(localized: "settings.section.about", defaultValue: "アプリについて")) {
                    Text(String(localized: "medical.disclaimer.full", defaultValue: "本アプリは獣医療機器ではなく、飼い主による日々の記録を補助するツールです。診断や投薬判断の代替にはなりません。異常を感じた場合は速やかにかかりつけの獣医師へご相談ください。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack {
                        Text(String(localized: "settings.version", defaultValue: "バージョン"))
                        Spacer()
                        Text(appVersionText)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(String(localized: "tab.settings", defaultValue: "設定"))
            .sheet(isPresented: $showAddPet) {
                PetEditorView(pet: nil, nextSortOrder: pets.count) { newPet in
                    onSelectPet(newPet)
                }
            }
            .sheet(item: $editingPet) { pet in
                PetEditorView(pet: pet, nextSortOrder: pet.sortOrder) { _ in }
            }
            .sheet(isPresented: $showAddMedication) {
                if let pet = selectedPet {
                    MedicationEditorView(pet: pet, medication: nil)
                }
            }
            .sheet(item: $editingMedication) { med in
                if let pet = selectedPet {
                    MedicationEditorView(pet: pet, medication: med)
                }
            }
            .sheet(isPresented: $showFeedback) {
                FeedbackView()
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

    private var notificationStatusLabel: String {
        switch notificationManager.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return String(localized: "notification.status.allowed", defaultValue: "許可")
        case .denied:
            return String(localized: "notification.status.denied", defaultValue: "オフ")
        default:
            return String(localized: "notification.status.notDetermined", defaultValue: "未設定")
        }
    }

    private var appVersionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func deleteMedications(meds: [Medication], offsets: IndexSet) {
        for index in offsets {
            let target = meds[index]
            notificationManager.cancelNotifications(for: target.id)
            modelContext.delete(target)
        }
        do {
            try modelContext.save()
        } catch {
            AppLogger.data.error("Failed to delete medication: \(error.localizedDescription)")
            errorMessage = String(localized: "error.delete.failed", defaultValue: "データの削除に失敗しました。")
        }
    }
}
