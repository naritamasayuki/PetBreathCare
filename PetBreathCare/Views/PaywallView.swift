import SwiftUI
import StoreKit

/// Pro プラン案内・購入画面（月額・年額サブスク＋買い切り）
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 10) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.orange)

                        Text(String(localized: "paywall.title", defaultValue: "呼吸数ケア Pro"))
                            .font(.title.bold())

                        Text(String(localized: "paywall.subtitle", defaultValue: "大切な子の毎日の心臓ケアを、もっと安心・快適に。"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)

                    VStack(alignment: .leading, spacing: 12) {
                        benefitRow(icon: "pawprint.fill", text: String(localized: "paywall.benefit.pets", defaultValue: "多頭登録が無制限（犬・猫をまとめて管理）"))
                        benefitRow(icon: "chart.line.uptrend.xyaxis", text: String(localized: "paywall.benefit.history", defaultValue: "全期間の履歴とグラフを閲覧"))
                        benefitRow(icon: "doc.richtext.fill", text: String(localized: "paywall.benefit.pdf", defaultValue: "獣医師共有用の長期PDFレポート出力"))
                        benefitRow(icon: "nosign", text: String(localized: "paywall.benefit.noads", defaultValue: "アプリ内の広告をすべて非表示"))
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))

                    if storeManager.products.isEmpty {
                        VStack(spacing: 8) {
                            if storeManager.isLoading {
                                ProgressView()
                            } else {
                                Text(String(localized: "paywall.products.unavailable", defaultValue: "現在プラン情報を読み込めません。App Store 設定後に購入できます。"))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                Button(String(localized: "common.retry", defaultValue: "再読み込み")) {
                                    Task { await storeManager.loadProducts() }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 12)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(storeManager.products, id: \.id) { product in
                                productButton(product)
                            }
                        }
                    }

                    if let errorMessage = storeManager.errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    Button(String(localized: "paywall.restore", defaultValue: "購入を復元する")) {
                        Task {
                            await storeManager.restorePurchases()
                            if storeManager.isPro {
                                dismiss()
                            }
                        }
                    }
                    .font(.footnote)
                    .disabled(storeManager.isLoading)

                    Text(String(localized: "paywall.legal.note", defaultValue: "サブスクリプションは期間終了の24時間前までに解約しない限り自動更新されます。購入後は設定アプリのサブスクリプション画面からいつでも管理・解約できます。"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.close", defaultValue: "閉じる")) {
                        dismiss()
                    }
                }
            }
            .task {
                if storeManager.products.isEmpty {
                    await storeManager.loadProducts()
                }
            }
        }
    }

    private func benefitRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
            Spacer()
        }
    }

    private func productButton(_ product: Product) -> some View {
        let isYearly = product.id == StoreManager.yearlyProductID
        return Button {
            Task {
                let success = await storeManager.purchase(product)
                if success {
                    dismiss()
                }
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(product.displayName)
                            .font(.headline)
                        if isYearly {
                            Text(String(localized: "paywall.badge.bestValue", defaultValue: "おすすめ"))
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.orange, in: Capsule())
                                .foregroundStyle(.white)
                        }
                    }
                    Text(product.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(product.displayPrice)
                    .font(.headline.monospacedDigit())
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isYearly ? Color.accentColor : Color(.separator), lineWidth: isYearly ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(storeManager.isLoading)
    }
}
