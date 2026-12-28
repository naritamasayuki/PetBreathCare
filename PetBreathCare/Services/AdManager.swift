import Foundation
#if canImport(AppTrackingTransparency)
import AppTrackingTransparency
#endif

/// AdMob（テスト／本番切替）および ATT（トラッキング許可）管理
@MainActor
final class AdManager: ObservableObject {
    static let shared = AdManager()

    /// Google 公式テスト用 App ID / Banner Unit ID
    static let testAppID = "ca-app-pub-3940256099942544~1458002511"
    static let testBannerUnitID = "ca-app-pub-3940256099942544/2435281174"

    /// 本番用ユニット ID（App Store 申請前に AdMob 管理画面の発行値へ差し替える）
    static let productionBannerUnitID: String? = nil

    /// 現在のビルドで使用するバナーユニット ID
    static var activeBannerUnitID: String {
        #if DEBUG
        return testBannerUnitID
        #else
        return productionBannerUnitID ?? testBannerUnitID
        #endif
    }

    @Published private(set) var didRequestATT: Bool = false

    private init() {}

    /// 広告表示が可能か判定する（Pro プラン時は完全非表示）
    static func shouldShowAds(isPro: Bool) -> Bool {
        !isPro
    }

    /// 必要に応じて ATT（App Tracking Transparency）許可ダイアログを表示する
    func requestTrackingIfNeeded(isPro: Bool) async {
        guard !isPro, !didRequestATT else { return }
        #if canImport(AppTrackingTransparency)
        let current = ATTrackingManager.trackingAuthorizationStatus
        guard current == .notDetermined else {
            didRequestATT = true
            return
        }
        didRequestATT = true
        let status = await ATTrackingManager.requestTrackingAuthorization()
        AppLogger.store.info("ATT authorization status updated: \(status.rawValue)")
        #endif
    }
}
