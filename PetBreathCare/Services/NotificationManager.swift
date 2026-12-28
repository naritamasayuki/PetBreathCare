import Foundation
import UserNotifications

/// お薬・通院リマインダーのローカル通知管理
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    private init() {}

    /// 現在の通知権限ステータスを更新する
    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    /// 通知権限をリクエストする
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            AppLogger.notifications.error("Notification permission request failed: \(error.localizedDescription)")
            return false
        }
    }

    /// 指定されたお薬の通知スケジュールをすべて再登録する
    func syncNotifications(for medication: Medication) async {
        cancelNotifications(for: medication.id)

        guard medication.isEnabled else { return }
        let petName = medication.pet?.name ?? ""

        for time in medication.scheduleTimes {
            guard let (hour, minute) = BreathingCalculator.parseTimeComponents(time) else {
                AppLogger.notifications.warning("Invalid schedule time skipped: \(time)")
                continue
            }

            let content = UNMutableNotificationContent()
            if petName.isEmpty {
                content.title = String(localized: "notification.med.title.noPet", defaultValue: "お薬の時間です")
            } else {
                content.title = String(
                    format: String(localized: "notification.med.title", defaultValue: "%@のお薬の時間です"),
                    petName
                )
            }
            if medication.dosage.isEmpty {
                content.body = String(
                    format: String(localized: "notification.med.body.noDosage", defaultValue: "%@ の服薬と、安静時の呼吸数チェックを行いましょう。"),
                    medication.name
                )
            } else {
                content.body = String(
                    format: String(localized: "notification.med.body", defaultValue: "%@（%@）の服薬と、安静時の呼吸数チェックを行いましょう。"),
                    medication.name,
                    medication.dosage
                )
            }
            content.sound = .default

            var dateComponents = DateComponents()
            dateComponents.hour = hour
            dateComponents.minute = minute

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            let identifier = notificationIdentifier(medicationId: medication.id, time: time)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            do {
                try await center.add(request)
                AppLogger.notifications.info("Scheduled notification: \(identifier)")
            } catch {
                AppLogger.notifications.error("Failed to schedule notification \(identifier): \(error.localizedDescription)")
            }
        }
    }

    /// 指定されたお薬の通知をすべてキャンセルする
    func cancelNotifications(for medicationId: UUID) {
        let prefix = "med_\(medicationId.uuidString)_"
        Task {
            let requests = await center.pendingNotificationRequests()
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            if !ids.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: ids)
                AppLogger.notifications.info("Cancelled \(ids.count) notifications for medication \(medicationId.uuidString)")
            }
        }
    }

    private func notificationIdentifier(medicationId: UUID, time: String) -> String {
        "med_\(medicationId.uuidString)_\(time)"
    }
}
