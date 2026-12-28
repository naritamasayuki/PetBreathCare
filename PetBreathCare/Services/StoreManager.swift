import Foundation
import StoreKit

/// StoreKit 2 を用いたサブスクリプション（月額・年額）＋ 買い切りプラン管理
@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    /// App Store Connect で登録する Product ID 一覧
    static let monthlyProductID = "jp.antigravity.petbreath.pro.monthly"
    static let yearlyProductID = "jp.antigravity.petbreath.pro.yearly"
    static let lifetimeProductID = "jp.antigravity.petbreath.pro.lifetime"

    static let allProductIDs: [String] = [
        yearlyProductID,
        monthlyProductID,
        lifetimeProductID
    ]

    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs: Set<String> = []
    @Published private(set) var isLoading: Bool = false
    @Published var errorMessage: String?

    /// 現在の Pro プラン有効状態
    var isPro: Bool {
        !purchasedProductIDs.isEmpty
    }

    private var updatesTask: Task<Void, Never>?

    private init() {
        updatesTask = listenForTransactions()
    }

    deinit {
        updatesTask?.cancel()
    }

    /// 起動時の商品情報・購入状態取得
    func bootstrap() async {
        await loadProducts()
        await refreshEntitlements()
    }

    /// StoreKit から商品情報を取得する
    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: Self.allProductIDs)
            // 年額 → 月額 → 買い切りの順で整列
            let order = Dictionary(uniqueKeysWithValues: Self.allProductIDs.enumerated().map { ($1, $0) })
            products = loaded.sorted { (order[$0.id] ?? 99) < (order[$1.id] ?? 99) }
        } catch {
            AppLogger.store.error("Failed to load StoreKit products: \(error.localizedDescription)")
            errorMessage = String(localized: "store.error.load", defaultValue: "プラン情報の取得に失敗しました。通信環境を確認してください。")
        }
    }

    /// 購入を実行する
    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                AppLogger.store.info("Purchase succeeded: \(product.id)")
                return true
            case .userCancelled:
                return false
            case .pending:
                errorMessage = String(localized: "store.message.pending", defaultValue: "承認待ちです。完了後に自動的に反映されます。")
                return false
            @unknown default:
                return false
            }
        } catch {
            AppLogger.store.error("Purchase failed for \(product.id): \(error.localizedDescription)")
            errorMessage = String(localized: "store.error.purchase", defaultValue: "購入処理を完了できませんでした。")
            return false
        }
    }

    /// 購入を復元する
    func restorePurchases() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            AppLogger.store.info("Purchases restored successfully.")
        } catch {
            AppLogger.store.error("Restore purchases failed: \(error.localizedDescription)")
            errorMessage = String(localized: "store.error.restore", defaultValue: "購入の復元に失敗しました。")
        }
    }

    /// 現在の権利（Entitlement）を再評価する
    func refreshEntitlements() async {
        var activeIDs = Set<String>()
        for await result in Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                if transaction.revocationDate == nil {
                    activeIDs.insert(transaction.productID)
                }
            } catch {
                AppLogger.store.warning("Unverified transaction skipped: \(error.localizedDescription)")
            }
        }
        purchasedProductIDs = activeIDs
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached(priority: .background) { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                do {
                    let transaction = try self.checkVerified(result)
                    await transaction.finish()
                    await self.refreshEntitlements()
                } catch {
                    AppLogger.store.warning("Transaction update verification failed: \(error.localizedDescription)")
                }
            }
        }
    }

    nonisolated private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let signedType):
            return signedType
        }
    }
}
