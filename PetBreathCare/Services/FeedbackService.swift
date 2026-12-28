import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// FormSubmit を利用した完全匿名フィードバック送信サービス
/// 氏名・メールアドレス・ペット情報・健康データ・位置情報などの個人情報は一切送信しない
struct FeedbackPayload: Encodable, Equatable {
    let _subject: String
    let category: String
    let message: String
    let appVersion: String
    let osVersion: String
    let locale: String
    let _captcha: String = "false"
}

enum FeedbackError: LocalizedError {
    case emptyMessage
    case invalidURL
    case serverError(statusCode: Int)
    case networkFailure(Error)

    var errorDescription: String? {
        switch self {
        case .emptyMessage:
            return String(localized: "feedback.error.empty", defaultValue: "内容を入力してください。")
        case .invalidURL:
            return String(localized: "feedback.error.invalidURL", defaultValue: "送信先の設定に問題があります。")
        case .serverError(let code):
            return String(
                format: String(localized: "feedback.error.server", defaultValue: "送信に失敗しました（コード: %d）。時間をおいて再度お試しください。"),
                code
            )
        case .networkFailure:
            return String(localized: "feedback.error.network", defaultValue: "ネットワーク接続を確認して、もう一度お試しください。")
        }
    }
}

enum FeedbackService {
    static let endpointString = "https://formsubmit.co/ajax/doronko.narunaru@gmail.com"

    /// 個人情報を含まない送信ペイロードを生成する
    static func makePayload(
        category: FeedbackCategory,
        message: String,
        appVersion: String? = nil,
        osVersion: String? = nil,
        locale: Locale = .current
    ) -> FeedbackPayload {
        let version = appVersion ?? (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let resolvedAppVersion = appVersion ?? "\(version) (\(build))"
        #if canImport(UIKit)
        let resolvedOS = osVersion ?? "iOS \(UIDevice.current.systemVersion)"
        #else
        let resolvedOS = osVersion ?? ProcessInfo.processInfo.operatingSystemVersionString
        #endif
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return FeedbackPayload(
            _subject: "[PetBreathCare] \(category.rawValue)",
            category: category.rawValue,
            message: trimmed,
            appVersion: resolvedAppVersion,
            osVersion: resolvedOS,
            locale: locale.identifier
        )
    }

    /// FormSubmit へ匿名フィードバックを送信する
    static func submit(
        category: FeedbackCategory,
        message: String,
        session: URLSession = .shared
    ) async throws {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw FeedbackError.emptyMessage
        }
        guard let url = URL(string: endpointString) else {
            throw FeedbackError.invalidURL
        }

        let payload = makePayload(category: category, message: trimmed)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15
        request.httpBody = try JSONEncoder().encode(payload)

        do {
            let (_, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw FeedbackError.serverError(statusCode: -1)
            }
            guard (200...299).contains(httpResponse.statusCode) else {
                AppLogger.network.error("Feedback submission failed with status: \(httpResponse.statusCode)")
                throw FeedbackError.serverError(statusCode: httpResponse.statusCode)
            }
            AppLogger.network.info("Anonymous feedback submitted successfully.")
        } catch let error as FeedbackError {
            throw error
        } catch {
            AppLogger.network.error("Feedback network failure: \(error.localizedDescription)")
            throw FeedbackError.networkFailure(error)
        }
    }
}
