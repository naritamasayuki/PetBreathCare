import Foundation
import SwiftData

/// 呼吸数（SRR）の計測記録
@Model
final class BreathingRecord {
    var id: UUID = UUID()
    var pet: Pet?
    var measuredAt: Date = Date()
    var tapCount: Int = 0
    var durationSeconds: Double = 30
    var bpm: Double = 0
    var stateRaw: String = MeasurementState.sleeping.rawValue
    var coughLevelRaw: String = SymptomLevel.none.rawValue
    var appetiteLevelRaw: String = SymptomLevel.none.rawValue
    /// 任意: 計測時の体重（kg）
    var weightKg: Double?
    /// 任意: 当日の飲水量（mL）
    var waterIntakeMl: Double?
    var note: String = ""
    var createdAt: Date = Date()

    init(
        pet: Pet?,
        measuredAt: Date = Date(),
        tapCount: Int,
        durationSeconds: Double,
        bpm: Double,
        state: MeasurementState = .sleeping,
        coughLevel: SymptomLevel = .none,
        appetiteLevel: SymptomLevel = .none,
        weightKg: Double? = nil,
        waterIntakeMl: Double? = nil,
        note: String = ""
    ) {
        self.id = UUID()
        self.pet = pet
        self.measuredAt = measuredAt
        self.tapCount = tapCount
        self.durationSeconds = durationSeconds
        self.bpm = bpm
        self.stateRaw = state.rawValue
        self.coughLevelRaw = coughLevel.rawValue
        self.appetiteLevelRaw = appetiteLevel.rawValue
        self.weightKg = weightKg
        self.waterIntakeMl = waterIntakeMl
        self.note = note
        self.createdAt = Date()
    }

    var state: MeasurementState {
        get { MeasurementState(rawValue: stateRaw) ?? .sleeping }
        set { stateRaw = newValue.rawValue }
    }

    var coughLevel: SymptomLevel {
        get { SymptomLevel(rawValue: coughLevelRaw) ?? .none }
        set { coughLevelRaw = newValue.rawValue }
    }

    var appetiteLevel: SymptomLevel {
        get { SymptomLevel(rawValue: appetiteLevelRaw) ?? .none }
        set { appetiteLevelRaw = newValue.rawValue }
    }
}
