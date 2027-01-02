import SwiftUI
import SwiftData
import Combine
#if canImport(UIKit)
import UIKit
#endif

/// 静音・夜間配慮のワンタップ呼吸数計測画面
struct MeasureView: View {
    @Environment(\.modelContext) private var modelContext

    let pet: Pet?
    let onSaved: () -> Void

    @State private var timerMode: MeasurementTimerMode = .thirtySeconds
    @State private var isMeasuring: Bool = false
    @State private var isFinished: Bool = false
    @State private var tapCount: Int = 0
    @State private var elapsedSeconds: Double = 0
    @State private var startDate: Date?
    @State private var measurementState: MeasurementState = .sleeping
    @State private var coughLevel: SymptomLevel = .none
    @State private var appetiteLevel: SymptomLevel = .none
    @State private var weightText: String = ""
    @State private var waterIntakeText: String = ""
    @State private var note: String = ""
    @State private var errorMessage: String?

    private let tickTimer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    private var calculatedBPM: Double {
        let duration = targetDurationForCalculation
        return BreathingCalculator.calculateBPM(tapCount: tapCount, durationSeconds: duration)
    }

    private var targetDurationForCalculation: Double {
        if isFinished {
            if timerMode != .manual {
                return Double(timerMode.rawValue)
            }
            return max(elapsedSeconds, 1)
        }
        return max(elapsedSeconds, 1)
    }

    private var remainingSeconds: Double {
        guard timerMode != .manual else { return elapsedSeconds }
        return max(0, Double(timerMode.rawValue) - elapsedSeconds)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let pet {
                        Picker(String(localized: "measure.mode.label", defaultValue: "計測時間"), selection: $timerMode) {
                            ForEach(MeasurementTimerMode.allCases) { mode in
                                Text(mode.localizedLabel).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(isMeasuring)

                        // メイン数値表示
                        VStack(spacing: 6) {
                            Text(timerMode == .manual
                                 ? String(format: "%.1fs", elapsedSeconds)
                                 : String(format: "%.1fs", remainingSeconds))
                                .font(.system(size: 32, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.secondary)

                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(String(format: "%.1f", calculatedBPM))
                                    .font(.system(size: 54, weight: .bold, design: .rounded))
                                Text(String(localized: "unit.bpm", defaultValue: "回/分"))
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                            }

                            if isFinished {
                                StatusBadge(
                                    status: BreathingCalculator.evaluateStatus(
                                        bpm: calculatedBPM,
                                        warningThreshold: pet.thresholdWarningBpm,
                                        alertThreshold: pet.thresholdAlertBpm
                                    )
                                )
                            } else {
                                Text(String(
                                    format: String(localized: "measure.tap.count", defaultValue: "カウント: %d 回"),
                                    tapCount
                                ))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 6)

                        // 大きなワンタップボタン
                        Button(action: handleBreathTap) {
                            VStack(spacing: 12) {
                                Image(systemName: isFinished ? "checkmark.circle.fill" : "lungs.fill")
                                    .font(.system(size: 46))
                                Text(tapButtonTitle)
                                    .font(.title3.bold())
                                Text(String(localized: "measure.tap.hint", defaultValue: "胸が上がって下がる1回ごとにタップ"))
                                    .font(.caption)
                                    .opacity(0.85)
                                    .multilineTextAlignment(.center)
                            }
                            .foregroundStyle(.white)
                            .frame(width: 240, height: 240)
                            .background(
                                Circle().fill(isFinished ? Color.green : Color.accentColor)
                            )
                            .shadow(color: (isFinished ? Color.green : Color.accentColor).opacity(0.3), radius: 12, y: 6)
                        }
                        .buttonStyle(.plain)
                        .disabled(isFinished)
                        .accessibilityLabel(tapButtonTitle)

                        // 操作ボタン
                        HStack(spacing: 12) {
                            Button(action: undoTap) {
                                Label(String(localized: "measure.action.undo", defaultValue: "1回戻す"), systemImage: "arrow.uturn.backward")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .disabled(tapCount == 0)

                            if isMeasuring && timerMode == .manual {
                                Button(action: finishMeasurement) {
                                    Label(String(localized: "measure.action.stop", defaultValue: "終了"), systemImage: "stop.fill")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                            } else {
                                Button(action: resetMeasurement) {
                                    Label(String(localized: "measure.action.reset", defaultValue: "リセット"), systemImage: "arrow.counterclockwise")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .disabled(!isMeasuring && !isFinished && tapCount == 0)
                            }
                        }

                        // 状態・症状入力フォーム
                        VStack(alignment: .leading, spacing: 14) {
                            Picker(String(localized: "measure.state", defaultValue: "計測時の状態"), selection: $measurementState) {
                                ForEach(MeasurementState.allCases) { state in
                                    Text(state.localizedName).tag(state)
                                }
                            }
                            .pickerStyle(.menu)

                            Picker(String(localized: "measure.cough", defaultValue: "咳の様子"), selection: $coughLevel) {
                                ForEach(SymptomLevel.allCases) { level in
                                    Text(level.localizedCoughLabel()).tag(level)
                                }
                            }
                            .pickerStyle(.segmented)

                            Picker(String(localized: "measure.appetite", defaultValue: "食欲"), selection: $appetiteLevel) {
                                ForEach(SymptomLevel.allCases) { level in
                                    Text(level.localizedAppetiteLabel()).tag(level)
                                }
                            }
                            .pickerStyle(.segmented)

                            HStack(spacing: 12) {
                                TextField(String(localized: "measure.weight.placeholder", defaultValue: "体重 kg（任意）"), text: $weightText)
                                    #if canImport(UIKit)
                                    .keyboardType(.decimalPad)
                                    #endif
                                    .textFieldStyle(.roundedBorder)

                                TextField(String(localized: "measure.water.placeholder", defaultValue: "飲水量 mL（任意）"), text: $waterIntakeText)
                                    #if canImport(UIKit)
                                    .keyboardType(.decimalPad)
                                    #endif
                                    .textFieldStyle(.roundedBorder)
                            }

                            TextField(String(localized: "measure.note.placeholder", defaultValue: "メモ（例: お薬の後、よく眠っている）"), text: $note)
                                .textFieldStyle(.roundedBorder)
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))

                        Button {
                            saveRecord(for: pet)
                        } label: {
                            Label(String(localized: "measure.action.save", defaultValue: "記録を保存"), systemImage: "square.and.arrow.down.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(tapCount == 0)

                        Text(String(localized: "medical.disclaimer.short", defaultValue: "※ 本レポートは飼い主による日々の記録を補助するものであり、獣医療上の診断を代替するものではありません。"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    } else {
                        Text(String(localized: "error.noPet", defaultValue: "ペットが登録されていません。"))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle(String(localized: "tab.measure", defaultValue: "計測"))
            .onReceive(tickTimer) { _ in
                guard isMeasuring, let start = startDate else { return }
                elapsedSeconds = Date().timeIntervalSince(start)
                if timerMode != .manual && elapsedSeconds >= Double(timerMode.rawValue) {
                    elapsedSeconds = Double(timerMode.rawValue)
                    finishMeasurement()
                }
            }
            .onChange(of: timerMode) { _, _ in
                resetMeasurement()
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

    private var tapButtonTitle: String {
        if isFinished {
            return String(localized: "measure.status.done", defaultValue: "計測完了")
        }
        return isMeasuring
            ? String(localized: "measure.tap.continue", defaultValue: "タップ")
            : String(localized: "measure.tap.start", defaultValue: "タップして開始")
    }

    private func handleBreathTap() {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        #endif

        if !isMeasuring {
            startDate = Date()
            elapsedSeconds = 0
            isMeasuring = true
            isFinished = false
        }
        tapCount += 1
    }

    private func undoTap() {
        guard tapCount > 0 else { return }
        tapCount -= 1
    }

    private func finishMeasurement() {
        guard isMeasuring else { return }
        isMeasuring = false
        isFinished = true
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        #endif
    }

    private func resetMeasurement() {
        isMeasuring = false
        isFinished = false
        tapCount = 0
        elapsedSeconds = 0
        startDate = nil
    }

    private func saveRecord(for pet: Pet) {
        let duration: Double
        if timerMode != .manual && isFinished {
            duration = Double(timerMode.rawValue)
        } else {
            duration = max(elapsedSeconds, 1)
        }
        let bpm = BreathingCalculator.calculateBPM(tapCount: tapCount, durationSeconds: duration)
        guard bpm > 0 else { return }

        let record = BreathingRecord(
            pet: pet,
            measuredAt: Date(),
            tapCount: tapCount,
            durationSeconds: duration,
            bpm: bpm,
            state: measurementState,
            coughLevel: coughLevel,
            appetiteLevel: appetiteLevel,
            weightKg: BreathingCalculator.parseOptionalPositiveDouble(weightText),
            waterIntakeMl: BreathingCalculator.parseOptionalPositiveDouble(waterIntakeText),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(record)
        do {
            try modelContext.save()
            resetMeasurement()
            weightText = ""
            waterIntakeText = ""
            note = ""
            coughLevel = .none
            appetiteLevel = .none
            onSaved()
        } catch {
            AppLogger.data.error("Failed to save breathing record: \(error.localizedDescription)")
            errorMessage = String(localized: "error.save.failed", defaultValue: "データの保存に失敗しました。もう一度お試しください。")
        }
    }
}
