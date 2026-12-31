import SwiftUI
import SwiftData
import Charts

/// 履歴・Swift Charts グラフ・獣医師共有用 PDF 出力画面
struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.locale) private var locale
    @EnvironmentObject private var storeManager: StoreManager

    let pet: Pet?
    let onShowPaywall: () -> Void

    @State private var selectedRange: HistoryRange = .twoWeeks
    @State private var shareURL: URL?
    @State private var errorMessage: String?

    private var filteredRecords: [BreathingRecord] {
        guard let pet else { return [] }
        let all = (pet.records ?? []).sorted { $0.measuredAt > $1.measuredAt }
        guard let days = selectedRange.days,
              let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) else {
            return all
        }
        return all.filter { $0.measuredAt >= cutoff }
    }

    var body: some View {
        NavigationStack {
            List {
                if let pet {
                    Section {
                        Picker(String(localized: "history.range.label", defaultValue: "表示期間"), selection: $selectedRange) {
                            ForEach(HistoryRange.allCases) { range in
                                Text(range.requiresPro && !storeManager.isPro ? "\(range.localizedLabel) 🔒" : range.localizedLabel)
                                    .tag(range)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: selectedRange) { _, newRange in
                            if newRange.requiresPro && !storeManager.isPro {
                                selectedRange = .twoWeeks
                                onShowPaywall()
                            }
                        }

                        if !filteredRecords.isEmpty {
                            chartView(pet: pet, records: filteredRecords.reversed())
                                .frame(height: 220)
                                .padding(.vertical, 8)
                        } else {
                            Text(String(localized: "history.empty", defaultValue: "この期間の記録はまだありません。"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 24)
                        }
                    } footer: {
                        Text(String(localized: "medical.disclaimer.short", defaultValue: "※ 本レポートは飼い主による日々の記録を補助するものであり、獣医療上の診断を代替するものではありません。"))
                    }

                    if let summary = BreathingCalculator.summary(records: filteredRecords) {
                        Section(String(localized: "history.summary.title", defaultValue: "期間サマリー")) {
                            HStack {
                                summaryStat(title: String(localized: "history.stat.avg", defaultValue: "平均"), value: summary.average)
                                Divider()
                                summaryStat(title: String(localized: "history.stat.min", defaultValue: "最小"), value: summary.min)
                                Divider()
                                summaryStat(title: String(localized: "history.stat.max", defaultValue: "最大"), value: summary.max)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }

                    Section(String(localized: "history.list.title", defaultValue: "記録一覧")) {
                        ForEach(filteredRecords) { record in
                            let status = BreathingCalculator.evaluateStatus(
                                bpm: record.bpm,
                                warningThreshold: pet.thresholdWarningBpm,
                                alertThreshold: pet.thresholdAlertBpm
                            )
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(String(format: "%.1f", record.bpm))
                                        .font(.title3.bold())
                                        .foregroundStyle(status.color)
                                    Text(String(localized: "unit.bpm", defaultValue: "回/分"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(record.measuredAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                HStack(spacing: 10) {
                                    Text(record.state.localizedName)
                                    Text("\(String(localized: "measure.cough", defaultValue: "咳の様子")): \(record.coughLevel.localizedCoughLabel())")
                                    Text("\(String(localized: "measure.appetite", defaultValue: "食欲")): \(record.appetiteLevel.localizedAppetiteLabel())")
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)

                                if !record.note.isEmpty {
                                    Text(record.note)
                                        .font(.caption)
                                        .foregroundStyle(.primary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .onDelete(perform: deleteRecords)
                    }
                } else {
                    Text(String(localized: "error.noPet", defaultValue: "ペットが登録されていません。"))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(String(localized: "tab.history", defaultValue: "履歴"))
            .toolbar {
                if let pet {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            exportPDF(pet: pet)
                        } label: {
                            Label(String(localized: "history.export.pdf", defaultValue: "PDF出力"), systemImage: "doc.richtext")
                        }
                        .disabled(filteredRecords.isEmpty)
                    }
                }
            }
            .sheet(isPresented: Binding(get: { shareURL != nil }, set: { if !$0 { shareURL = nil } })) {
                #if canImport(UIKit)
                if let url = shareURL {
                    ShareSheet(items: [url])
                }
                #endif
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
    private func chartView(pet: Pet, records: [BreathingRecord]) -> some View {
        Chart {
            ForEach(records) { record in
                LineMark(
                    x: .value("Date", record.measuredAt),
                    y: .value("BPM", record.bpm)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Color.accentColor)

                PointMark(
                    x: .value("Date", record.measuredAt),
                    y: .value("BPM", record.bpm)
                )
                .foregroundStyle(
                    BreathingCalculator.evaluateStatus(
                        bpm: record.bpm,
                        warningThreshold: pet.thresholdWarningBpm,
                        alertThreshold: pet.thresholdAlertBpm
                    ).color
                )
            }

            RuleMark(y: .value("Warning", pet.thresholdWarningBpm))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .foregroundStyle(.orange)

            RuleMark(y: .value("Alert", pet.thresholdAlertBpm))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                .foregroundStyle(.red)
        }
    }

    private func summaryStat(title: String, value: Double) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(String(format: "%.1f", value))
                .font(.headline.monospacedDigit())
        }
        .frame(maxWidth: .infinity)
    }

    private func deleteRecords(offsets: IndexSet) {
        let targets = offsets.map { filteredRecords[$0] }
        for target in targets {
            modelContext.delete(target)
        }
        do {
            try modelContext.save()
        } catch {
            AppLogger.data.error("Failed to delete breathing record: \(error.localizedDescription)")
            errorMessage = String(localized: "error.delete.failed", defaultValue: "データの削除に失敗しました。")
        }
    }

    private func exportPDF(pet: Pet) {
        // 長期 PDF 出力（30日以上）は Pro プラン限定
        if selectedRange.requiresPro && !storeManager.isPro {
            onShowPaywall()
            return
        }
        #if canImport(UIKit)
        do {
            let url = try PDFReportGenerator.generateReport(
                pet: pet,
                records: filteredRecords,
                rangeLabel: selectedRange.localizedLabel,
                locale: locale
            )
            shareURL = url
        } catch {
            errorMessage = error.localizedDescription
        }
        #endif
    }
}
