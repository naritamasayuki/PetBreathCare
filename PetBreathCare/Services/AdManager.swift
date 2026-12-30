import Foundation
#if canImport(AppTrackingTransparency)
import AppTrackingTransparency
#endif
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

/// AdMob（テスト／本番切替）および ATT（トラッキング許可）管理
@MainActor
final class AdManager: ObservableObject {
    static let shared = AdManager()

    /// Google 公式テスト用 App ID / Banner Unit ID
    static let testAppID = "ca-app-pub-3940256099942544~1458002511"
    static let testBannerUnitID = "ca-app-pub-3940256099942544/2435281174"

    /// 本番用ユニット ID（AdMob 発行済み）
    static let productionAppID = "ca-app-pub-4261439423960578~6930950715"
    static let productionBannerUnitID: String? = "ca-app-pub-4261439423960578/2378984692"

    /// 現在のビルドで使用するバナーユニット ID
    static var activeBannerUnitID: String {
        #if DEBUG
        return testBannerUnitID
        #else
        return productionBannerUnitID ?? testBannerUnitID
        #endif
    }

    @Published private(set) var didRequestATT: Bool = false
    @Published private(set) var didStartSDK: Bool = false

    private init() {}

    /// 広告表示が可能か判定する（Pro プラン時は完全非表示）
    static func shouldShowAds(isPro: Bool) -> Bool {
        !isPro
    }

    /// 必要に応じて ATT（App Tracking Transparency）許可ダイアログを表示したうえで AdMob SDK を起動する
    func startIfNeeded(isPro: Bool) async {
        guard !isPro else { return }
        await requestTrackingIfNeeded(isPro: isPro)
        guard !didStartSDK else { return }
        #if canImport(GoogleMobileAds)
        didStartSDK = true
        let status = await MobileAds.shared.start()
        AppLogger.store.info("GoogleMobileAds SDK started with \(status.adapterStatusesByClassName.count) adapters.")
        #endif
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
