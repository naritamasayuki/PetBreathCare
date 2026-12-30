import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

/// Google AdMob バナー広告枠コンポーネント
/// Pro プラン契約時は完全に非表示となる。
struct BannerAdContainer: View {
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        if AdManager.shouldShowAds(isPro: storeManager.isPro) {
            #if canImport(GoogleMobileAds) && canImport(UIKit)
            AdMobBannerRepresentable(adUnitID: AdManager.activeBannerUnitID)
                .frame(width: 320, height: 50)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(String(localized: "ad.banner.accessibility", defaultValue: "広告"))
            #else
            EmptyView()
            #endif
        }
    }
}

#if canImport(GoogleMobileAds) && canImport(UIKit)
private struct AdMobBannerRepresentable: UIViewRepresentable {
    let adUnitID: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.delegate = context.coordinator
        banner.rootViewController = Self.topViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        if uiView.rootViewController == nil {
            uiView.rootViewController = Self.topViewController()
        }
    }

    private static func topViewController() -> UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            return nil
        }
        var current = root
        while let presented = current.presentedViewController {
            current = presented
        }
        return current
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            AppLogger.store.info("AdMob banner did receive ad.")
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            AppLogger.store.warning("AdMob banner failed to load: \(error.localizedDescription)")
        }
    }
}
#endif
