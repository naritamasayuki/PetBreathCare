import Foundation
import SwiftData

/// お薬・サプリメントの登録情報
@Model
final class Medication {
    var id: UUID = UUID()
    var pet: Pet?
    var name: String = ""
    var dosage: String = ""
    /// "HH:mm" 形式の通知時刻（カンマ区切りまたは配列）
    var scheduleTimesCSV: String = "20:00"
    var isEnabled: Bool = true
    var notes: String = ""
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \MedicationLog.medication)
    var logs: [MedicationLog]? = []

    init(
        pet: Pet?,
        name: String,
        dosage: String = "",
        scheduleTimes: [String] = ["20:00"],
        isEnabled: Bool = true,
        notes: String = ""
    ) {
        self.id = UUID()
        self.pet = pet
        self.name = name
        self.dosage = dosage
        self.scheduleTimesCSV = scheduleTimes.joined(separator: ",")
        self.isEnabled = isEnabled
        self.notes = notes
        self.createdAt = Date()
    }

    var scheduleTimes: [String] {
        get {
            scheduleTimesCSV
                .split(separator: ",")
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .sorted()
        }
        set {
            scheduleTimesCSV = newValue
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .sorted()
                .joined(separator: ",")
        }
    }
}

/// 服薬チェックログ
@Model
final class MedicationLog {
    var id: UUID = UUID()
    var medication: Medication?
    var petId: UUID = UUID()
    /// 例: "2026-12-28_20:00"
    var scheduledKey: String = ""
    var takenAt: Date = Date()
    var isSkipped: Bool = false

    init(
        medication: Medication?,
        petId: UUID,
        scheduledKey: String,
        takenAt: Date = Date(),
        isSkipped: Bool = false
    ) {
        self.id = UUID()
        self.medication = medication
        self.petId = petId
        self.scheduledKey = scheduledKey
        self.takenAt = takenAt
        self.isSkipped = isSkipped
    }
}
