import Foundation
import SwiftUI

/// ペットの種類
enum PetSpecies: String, Codable, CaseIterable, Identifiable {
    case dog
    case cat

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .dog:
            return String(localized: "species.dog", defaultValue: "犬")
        case .cat:
            return String(localized: "species.cat", defaultValue: "猫")
        }
    }

    var systemImageName: String {
        switch self {
        case .dog: return "dog.fill"
        case .cat: return "cat.fill"
        }
    }
}

/// 計測時のペットの状態
enum MeasurementState: String, Codable, CaseIterable, Identifiable {
    case sleeping
    case resting
    case awake
    case afterExercise

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .sleeping:
            return String(localized: "state.sleeping", defaultValue: "睡眠中")
        case .resting:
            return String(localized: "state.resting", defaultValue: "安静時")
        case .awake:
            return String(localized: "state.awake", defaultValue: "起きている")
        case .afterExercise:
            return String(localized: "state.afterExercise", defaultValue: "運動・興奮後")
        }
    }

    var systemImageName: String {
        switch self {
        case .sleeping: return "moon.zzz.fill"
        case .resting: return "bed.double.fill"
        case .awake: return "sun.max.fill"
        case .afterExercise: return "figure.walk"
        }
    }
}

/// 咳・食欲などの症状レベル
enum SymptomLevel: String, Codable, CaseIterable, Identifiable {
    case none
    case mild
    case frequent

    var id: String { rawValue }

    func localizedCoughLabel() -> String {
        switch self {
        case .none:
            return String(localized: "cough.none", defaultValue: "なし")
        case .mild:
            return String(localized: "cough.mild", defaultValue: "少しある")
        case .frequent:
            return String(localized: "cough.frequent", defaultValue: "多い")
        }
    }

    func localizedAppetiteLabel() -> String {
        switch self {
        case .none:
            return String(localized: "appetite.normal", defaultValue: "普通")
        case .mild:
            return String(localized: "appetite.reduced", defaultValue: "少なめ")
        case .frequent:
            return String(localized: "appetite.none", defaultValue: "食べない")
        }
    }
}

/// 呼吸数ステータス（獣医師が設定したしきい値に基づく）
enum BreathingStatus: String, Equatable {
    case normal
    case warning
    case alert

    var localizedLabel: String {
        switch self {
        case .normal:
            return String(localized: "status.normal", defaultValue: "安定")
        case .warning:
            return String(localized: "status.warning", defaultValue: "注意")
        case .alert:
            return String(localized: "status.alert", defaultValue: "要相談")
        }
    }

    var localizedAdvice: String {
        switch self {
        case .normal:
            return String(localized: "status.advice.normal", defaultValue: "設定された目安の範囲内です。引き続き日々の記録を続けましょう。")
        case .warning:
            return String(localized: "status.advice.warning", defaultValue: "やや高めの数値です。少し時間を置いて安静時に再計測し、続く場合は獣医師へご相談ください。")
        case .alert:
            return String(localized: "status.advice.alert", defaultValue: "高い数値が記録されました。苦しそうな様子や咳・舌の色の変化がある場合は、速やかに動物病院へ連絡してください。")
        }
    }

    var color: Color {
        switch self {
        case .normal: return .green
        case .warning: return .orange
        case .alert: return .red
        }
    }

    var systemImageName: String {
        switch self {
        case .normal: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .alert: return "exclamationmark.octagon.fill"
        }
    }
}

/// 匿名フィードバックのカテゴリ
enum FeedbackCategory: String, CaseIterable, Identifiable {
    case featureRequest
    case bugReport
    case other

    var id: String { rawValue }

    var localizedLabel: String {
        switch self {
        case .featureRequest:
            return String(localized: "feedback.category.feature", defaultValue: "機能のご要望")
        case .bugReport:
            return String(localized: "feedback.category.bug", defaultValue: "不具合の報告")
        case .other:
            return String(localized: "feedback.category.other", defaultValue: "その他")
        }
    }
}

/// 計測タイマーモード
enum MeasurementTimerMode: Int, CaseIterable, Identifiable {
    case thirtySeconds = 30
    case sixtySeconds = 60
    case manual = 0

    var id: Int { rawValue }

    var localizedLabel: String {
        switch self {
        case .thirtySeconds:
            return String(localized: "measure.mode.30s", defaultValue: "30秒")
        case .sixtySeconds:
            return String(localized: "measure.mode.60s", defaultValue: "60秒")
        case .manual:
            return String(localized: "measure.mode.manual", defaultValue: "自由")
        }
    }
}

/// 履歴表示の期間フィルタ
enum HistoryRange: String, CaseIterable, Identifiable {
    case week
    case twoWeeks
    case month
    case threeMonths
    case all

    var id: String { rawValue }

    var localizedLabel: String {
        switch self {
        case .week:
            return String(localized: "history.range.7d", defaultValue: "7日")
        case .twoWeeks:
            return String(localized: "history.range.14d", defaultValue: "14日")
        case .month:
            return String(localized: "history.range.30d", defaultValue: "30日")
        case .threeMonths:
            return String(localized: "history.range.90d", defaultValue: "90日")
        case .all:
            return String(localized: "history.range.all", defaultValue: "全期間")
        }
    }

    var days: Int? {
        switch self {
        case .week: return 7
        case .twoWeeks: return 14
        case .month: return 30
        case .threeMonths: return 90
        case .all: return nil
        }
    }

    /// 無料プランで閲覧できるかどうか
    var requiresPro: Bool {
        switch self {
        case .week, .twoWeeks: return false
        case .month, .threeMonths, .all: return true
        }
    }
}
