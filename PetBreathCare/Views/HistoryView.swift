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

    private enum HistoryMetric: String, CaseIterable, Identifiable {
        case breathing
        case weight
        case water
        case appetite

        var id: String { rawValue }

        var localizedLabel: String {
            switch self {
            case .breathing:
                return String(localized: "history.metric.breathing", defaultValue: "呼吸数")
            case .weight:
                return String(localized: "history.metric.weight", defaultValue: "体重")
            case .water:
                return String(localized: "history.metric.water", defaultValue: "飲水量")
            case .appetite:
                return String(localized: "history.metric.appetite", defaultValue: "食欲")
            }
        }
    }

    @State private var selectedRange: HistoryRange = .twoWeeks
    @State private var selectedMetric: HistoryMetric = .breathing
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

                        Picker(String(localized: "history.metric.label", defaultValue: "表示項目"), selection: $selectedMetric) {
                            ForEach(HistoryMetric.allCases) { metric in
                                Text(metric.localizedLabel).tag(metric)
                            }
                        }
                        .pickerStyle(.segmented)

                        if !filteredRecords.isEmpty {
                            metricChartView(pet: pet, records: filteredRecords.reversed())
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

                                if record.weightKg != nil || record.waterIntakeMl != nil {
                                    HStack(spacing: 10) {
                                        if let weight = record.weightKg {
                                            Text(String(format: "%@: %.2f kg", String(localized: "history.metric.weight", defaultValue: "体重"), weight))
                                        }
                                        if let water = record.waterIntakeMl {
                                            Text(String(format: "%@: %.0f mL", String(localized: "history.metric.water", defaultValue: "飲水量"), water))
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }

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
    private func metricChartView(pet: Pet, records: [BreathingRecord]) -> some View {
        switch selectedMetric {
        case .breathing:
            chartView(pet: pet, records: records)
        case .weight:
            let weighted = records.compactMap { r -> (Date, Double)? in
                guard let w = r.weightKg else { return nil }
                return (r.measuredAt, w)
            }
            if weighted.isEmpty {
                emptyMetricNotice(String(localized: "history.weight.empty", defaultValue: "体重の記録がまだありません。計測画面で任意入力できます。"))
            } else {
                Chart {
                    ForEach(Array(weighted.enumerated()), id: \.offset) { _, item in
                        LineMark(
                            x: .value("Date", item.0),
                            y: .value("kg", item.1)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(.teal)

                        PointMark(
                            x: .value("Date", item.0),
                            y: .value("kg", item.1)
                        )
                        .foregroundStyle(.teal)
                    }
                }
            }
        case .water:
            let watered = records.compactMap { r -> (Date, Double)? in
                guard let ml = r.waterIntakeMl else { return nil }
                return (r.measuredAt, ml)
            }
            if watered.isEmpty {
                emptyMetricNotice(String(localized: "history.water.empty", defaultValue: "飲水量の記録がまだありません。計測画面で任意入力できます。"))
            } else {
                Chart {
                    ForEach(Array(watered.enumerated()), id: \.offset) { _, item in
                        BarMark(
                            x: .value("Date", item.0),
                            y: .value("mL", item.1)
                        )
                        .foregroundStyle(.blue.gradient)
                    }
                }
            }
        case .appetite:
            Chart {
                ForEach(records) { record in
                    BarMark(
                        x: .value("Date", record.measuredAt),
                        y: .value("Appetite", BreathingCalculator.appetiteScore(for: record.appetiteLevel))
                    )
                    .foregroundStyle(appetiteColor(record.appetiteLevel))
                }
            }
            .chartYScale(domain: 0...2)
            .chartYAxis {
                AxisMarks(values: [0, 1, 2]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            switch v {
                            case 2:
                                Text(SymptomLevel.none.localizedAppetiteLabel())
                            case 1:
                                Text(SymptomLevel.mild.localizedAppetiteLabel())
                            default:
                                Text(SymptomLevel.frequent.localizedAppetiteLabel())
                            }
                        }
                    }
                }
            }
        }
    }

    private func emptyMetricNotice(_ message: String) -> some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func appetiteColor(_ level: SymptomLevel) -> Color {
        switch level {
        case .none: return .green
        case .mild: return .orange
        case .frequent: return .red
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
