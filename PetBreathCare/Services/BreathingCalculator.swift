import Foundation

/// 呼吸数（BPM）計算・ステータス判定・服薬キー生成の純粋ロジック
enum BreathingCalculator {
    /// タップ回数と経過秒数から1分間あたりの呼吸数（BPM）を算出する
    /// - Returns: 有効な場合は BPM、入力が不正（0秒以下・負の回数）の場合は 0
    static func calculateBPM(tapCount: Int, durationSeconds: Double) -> Double {
        guard tapCount > 0, durationSeconds > 0 else { return 0 }
        let raw = (Double(tapCount) / durationSeconds) * 60.0
        return (raw * 10).rounded() / 10
    }

    /// 獣医師設定しきい値に基づいて呼吸数ステータスを判定する
    static func evaluateStatus(bpm: Double, warningThreshold: Int, alertThreshold: Int) -> BreathingStatus {
        let safeWarning = max(1, warningThreshold)
        let safeAlert = max(safeWarning + 1, alertThreshold)
        if bpm >= Double(safeAlert) {
            return .alert
        } else if bpm >= Double(safeWarning) {
            return .warning
        } else {
            return .normal
        }
    }

    /// 平均・最小・最大 BPM を算出する
    static func summary(records: [BreathingRecord]) -> (average: Double, min: Double, max: Double)? {
        guard !records.isEmpty else { return nil }
        let values = records.map(\.bpm)
        let sum = values.reduce(0, +)
        guard let minVal = values.min(), let maxVal = values.max() else { return nil }
        let avg = ((sum / Double(values.count)) * 10).rounded() / 10
        return (average: avg, min: minVal, max: maxVal)
    }

    /// 服薬ログ識別用の日付＋時刻キーを生成する（例: "2026-12-28_20:00"）
    static func scheduledKey(date: Date, timeString: String, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 2000
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d_%@", year, month, day, timeString)
    }

    /// "HH:mm" 文字列を (hour, minute) に分解する
    static func parseTimeComponents(_ timeString: String) -> (hour: Int, minute: Int)? {
        let parts = timeString.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute) else {
            return nil
        }
        return (hour, minute)
    }

    /// ロケールに応じて "HH:mm" 文字列をフォーマットする
    static func formatTimeString(_ timeString: String, locale: Locale = .current) -> String {
        guard let (hour, minute) = parseTimeComponents(timeString),
              let date = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) else {
            return timeString
        }
        return date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
    }

    /// 任意の正の数値を入力文字列から安全にパースする（カンマ小数点対応）
    static func parseOptionalPositiveDouble(_ text: String) -> Double? {
        let normalized = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !normalized.isEmpty,
              let value = Double(normalized),
              value.isFinite,
              value > 0 else {
            return nil
        }
        return (value * 100).rounded() / 100
    }

    /// 食欲レベルをグラフ表示用スコアへ変換する（普通=2 / 少なめ=1 / 食べない=0）
    static func appetiteScore(for level: SymptomLevel) -> Int {
        switch level {
        case .none:
            return 2
        case .mild:
            return 1
        case .frequent:
            return 0
        }
    }
}
