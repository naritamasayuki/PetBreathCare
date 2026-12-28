import Foundation

/// Amazon アソシエイト（物販アフィリエイト）の安全な URL 生成ヘルパー
enum AffiliateLinkBuilder {
    /// 共通 Amazon アソシエイト ID（日本・Amazon.co.jp）
    static let japanAssociateTag = "shirokumacamp-22"

    /// ロケールに応じて Amazon の検索リンクを生成する
    /// - Parameters:
    ///   - keyword: 検索キーワード
    ///   - locale: 対象ロケール（デフォルトは端末設定）
    static func amazonSearchURL(keyword: String, locale: Locale = .current) -> URL? {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let isJapanese = isJapanLocale(locale)
        var components = URLComponents()
        components.scheme = "https"
        components.host = isJapanese ? "www.amazon.co.jp" : "www.amazon.com"
        components.path = "/s"

        var items = [URLQueryItem(name: "k", value: trimmed)]
        if isJapanese {
            items.append(URLQueryItem(name: "tag", value: japanAssociateTag))
        }
        components.queryItems = items
        return components.url
    }

    /// 日本向けロケールかどうかを判定する
    static func isJapanLocale(_ locale: Locale) -> Bool {
        if locale.region?.identifier.uppercased() == "JP" {
            return true
        }
        return locale.language.languageCode?.identifier.lowercased() == "ja"
    }

    /// おすすめグッズの項目定義（PR表記とともに表示する）
    struct CareItem: Identifiable {
        let id: String
        let titleKey: String
        let defaultTitle: String
        let searchKeywordJa: String
        let searchKeywordEn: String
        let systemImageName: String

        func localizedTitle() -> String {
            switch id {
            case "pill_pocket":
                return String(localized: "care.item.pillPocket", defaultValue: "投薬補助おやつ")
            case "pet_scale":
                return String(localized: "care.item.scale", defaultValue: "ペット用デジタル体重計")
            case "thermo_hygrometer":
                return String(localized: "care.item.hygrometer", defaultValue: "室温・湿度計")
            default:
                return defaultTitle
            }
        }

        func url(locale: Locale = .current) -> URL? {
            let keyword = AffiliateLinkBuilder.isJapanLocale(locale) ? searchKeywordJa : searchKeywordEn
            return AffiliateLinkBuilder.amazonSearchURL(keyword: keyword, locale: locale)
        }
    }

    static let recommendedItems: [CareItem] = [
        CareItem(
            id: "pill_pocket",
            titleKey: "care.item.pillPocket",
            defaultTitle: "投薬補助おやつ",
            searchKeywordJa: "犬 猫 投薬補助 おやつ",
            searchKeywordEn: "pet pill pocket treats",
            systemImageName: "pills.fill"
        ),
        CareItem(
            id: "pet_scale",
            titleKey: "care.item.scale",
            defaultTitle: "ペット用デジタル体重計",
            searchKeywordJa: "ペット 体重計 デジタル 小型犬 猫",
            searchKeywordEn: "digital pet scale small dog cat",
            systemImageName: "scalemass.fill"
        ),
        CareItem(
            id: "thermo_hygrometer",
            titleKey: "care.item.hygrometer",
            defaultTitle: "室温・湿度計",
            searchKeywordJa: "デジタル 温湿度計 ペット",
            searchKeywordEn: "digital thermometer hygrometer pet room",
            systemImageName: "thermometer.medium"
        )
    ]
}
