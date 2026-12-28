import Foundation
import SwiftData

/// 管理対象のペット情報
@Model
final class Pet {
    var id: UUID = UUID()
    var name: String = ""
    var speciesRaw: String = PetSpecies.dog.rawValue
    var breed: String = ""
    var birthDate: Date?
    var weightKg: Double?
    var thresholdWarningBpm: Int = 30
    var thresholdAlertBpm: Int = 40
    var note: String = ""
    var createdAt: Date = Date()
    var sortOrder: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \BreathingRecord.pet)
    var records: [BreathingRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \Medication.pet)
    var medications: [Medication]? = []

    init(
        name: String,
        species: PetSpecies = .dog,
        breed: String = "",
        birthDate: Date? = nil,
        weightKg: Double? = nil,
        thresholdWarningBpm: Int = 30,
        thresholdAlertBpm: Int = 40,
        note: String = "",
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.name = name
        self.speciesRaw = species.rawValue
        self.breed = breed
        self.birthDate = birthDate
        self.weightKg = weightKg
        self.thresholdWarningBpm = thresholdWarningBpm
        self.thresholdAlertBpm = thresholdAlertBpm
        self.note = note
        self.createdAt = Date()
        self.sortOrder = sortOrder
    }

    var species: PetSpecies {
        get { PetSpecies(rawValue: speciesRaw) ?? .dog }
        set { speciesRaw = newValue.rawValue }
    }

    /// 最新の呼吸数記録
    var latestRecord: BreathingRecord? {
        (records ?? []).max(by: { $0.measuredAt < $1.measuredAt })
    }
}
