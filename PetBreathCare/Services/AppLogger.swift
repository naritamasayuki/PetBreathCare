import Foundation
import OSLog

/// アプリ全体で使用するロガー定義
enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "jp.antigravity.petbreath"

    static let data = Logger(subsystem: subsystem, category: "data")
    static let notifications = Logger(subsystem: subsystem, category: "notifications")
    static let store = Logger(subsystem: subsystem, category: "store")
    static let pdf = Logger(subsystem: subsystem, category: "pdf")
    static let network = Logger(subsystem: subsystem, category: "network")
}
