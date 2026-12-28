import SwiftUI

/// バナー広告枠コンポーネント
/// Google Mobile Ads SDK を SPM で追加後、内部実装を `GADBannerView` ラッパーへ差し替えるだけで本番稼働する。
/// Pro プラン契約時は完全に非表示となる。
struct BannerAdContainer: View {
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        if AdManager.shouldShowAds(isPro: storeManager.isPro) {
            #if DEBUG
            HStack(spacing: 8) {
                Image(systemName: "megaphone.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(String(localized: "ad.banner.placeholder", defaultValue: "広告枠（テストモード / Proで非表示）"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
            .accessibilityLabel(String(localized: "ad.banner.accessibility", defaultValue: "広告"))
            #else
            // 本番 SDK 組み込み前は空領域を出さない
            EmptyView()
            #endif
        }
    }
}
