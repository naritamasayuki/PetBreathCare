# 犬・猫の呼吸数＆心臓ケア記録 MVP設計書

最終更新日: 2026-12-28
対象プラットフォーム: iOS 17.0 以降（iPhone 優先 / iPad 互換対応）
技術スタック: Swift / SwiftUI / SwiftData / Swift Charts / StoreKit 2 / UserNotifications / PDFKit

---

## 1. プロダクトコンセプト・仮称

- **日本語名（仮）**: 犬・猫の呼吸数＆心臓ケア記録（サブタイトル: 安静時呼吸数・投薬リマインダー・PDF）
- **英語名（仮）**: Pet Heart & Breath Log
- **中国語簡体字（仮）**: 宠物呼吸与心脏护理记录
- **中国語繁体字（仮）**: 寵物呼吸與心臟照護紀錄
- **解決する課題**: 小型犬（僧帽弁閉鎖不全症など）や猫（肥大型心筋症など）の在宅ケアで最も重要な「安静時呼吸数（SRR）」の測定・記録・投薬管理・獣医師共有を、**毎晩片手で迷わず完了できる**ようにする。
- **医療免責（重要）**: 本アプリは獣医療機器ではなく、飼い主による日々の記録・管理を補助するツールである旨をオンボーディング・計測画面・PDF・設定画面に明記する。診断や投薬量の指示は行わず、異常時はかかりつけ獣医師への相談を案内する。

---

## 2. ターゲットユーザー・利用シーン

- 心疾患（心雑音・僧帽弁閉鎖不全症・肥大型心筋症・肺水腫予防など）を持つ犬・猫の飼い主
- シニア犬・シニア猫の健康変化を数値で見守りたい飼い主
- 複数のペットを管理している飼い主／動物保護ボランティア（Pro課金層）
- **利用タイミング**: 就寝前や安静時の1日1〜2回（お薬リマインダー通知がトリガー）

---

## 3. 画面構成（MVP: 4タブ + モーダル）

| タブ | 名称 | 主な機能 |
| --- | --- | --- |
| 1 | **ホーム（Today）** | 選択中のペット概要、最新の呼吸数・ステータス（正常／注意／要相談）、今日の服薬チェックリスト、「今すぐ計測」CTA、ワンポイントケア＆おすすめグッズ（PR表記付き Amazon 導線） |
| 2 | **計測（Measure）** | 静音・ダーク配慮のワンタップ呼吸数カウンター（30秒／60秒／任意時間自動換算）、ハプティクスフィードバック、誤タップ取り消し、測定状態タグ（睡眠中・安静時・食後・興奮後など）、メモ入力、保存 |
| 3 | **履歴・グラフ（History）** | Swift Charts による日／週／月／全期間の推移グラフ、獣医師設定しきい値ライン、記録一覧の編集・削除、期間指定 **獣医師提出用 PDF 出力** |
| 4 | **設定・管理（Settings）** | ペット登録・切替・編集（多頭は Pro）、お薬・通院リマインダー設定、しきい値設定、Pro プラン（Paywall・購入復元）、言語案内、**匿名フィードバック（FormSubmit）**、利用規約・プライバシーポリシー・医療免責 |

---

## 4. データモデル（SwiftData）

iCloud（CloudKit）同期の将来拡張を見据え、すべての属性はデフォルト値または Optional で設計し、リレーションは安全に扱う。

### `Pet`（ペット）
- `id: UUID`
- `name: String`
- `species: PetSpecies`（`dog` / `cat`）
- `breed: String`
- `birthDate: Date?`
- `weightKg: Double?`
- `thresholdWarningBpm: Int`（初期値: 30 — 獣医師の指示に合わせて変更可能）
- `thresholdAlertBpm: Int`（初期値: 40）
- `photoData: Data?`（将来対応可・軽量リサイズ保存）
- `createdAt: Date`
- `sortOrder: Int`

### `BreathingRecord`（呼吸数記録）
- `id: UUID`
- `pet: Pet?`
- `measuredAt: Date`
- `tapCount: Int`
- `durationSeconds: Double`
- `bpm: Double`（`tapCount / durationSeconds * 60`）
- `state: MeasurementState`（`sleeping` / `resting` / `awake` / `afterExercise`）
- `coughLevel: SymptomLevel`（`none` / `mild` / `frequent`）
- `appetiteLevel: SymptomLevel`（`normal` / `reduced` / `none`）
- `note: String`
- `createdAt: Date`

### `Medication`（お薬・サプリ）
- `id: UUID`
- `pet: Pet?`
- `name: String`
- `dosage: String`
- `scheduleTimes: [String]`（例: `["08:00", "20:00"]`）
- `isEnabled: Bool`
- `notes: String`
- `createdAt: Date`

### `MedicationLog`（服薬ログ）
- `id: UUID`
- `medication: Medication?`
- `petId: UUID`
- `scheduledDateKey: String`（例: `"2026-12-28_20:00"`）
- `takenAt: Date`
- `isSkipped: Bool`

---

## 5. 収益化（マネタイズ）設計

### 無料プラン vs Proプラン

| 機能 | 無料プラン | Proプラン |
| --- | --- | --- |
| ペット登録数 | 1頭 | 無制限（多頭登録） |
| 安静時呼吸数の計測・記録 | 無制限 | 無制限 |
| お薬・通院リマインダー | 無制限 | 無制限 |
| 履歴・グラフ表示 | 直近14日間 | 全期間 |
| 獣医師共有用 PDF 出力 | 直近7日分（サンプル／リワード広告視聴で月1回拡張検討） | 期間自由指定・無制限 |
| 広告表示 | あり（計測操作を妨げない位置のバナー等） | 完全非表示 |
| 将来: iCloud 同期 | なし | 対応 |

### 課金プラン（StoreKit 2・日本円は仮案、App Store Connect 側で価格ティア調整）
- **月額サブスクリプション**: ¥300 / 月（Product ID: `jp.antigravity.petbreath.pro.monthly`）
- **年額サブスクリプション**: ¥2,400 / 年・7日間無料トライアル付き（Product ID: `jp.antigravity.petbreath.pro.yearly`）※一番お得表示
- **買い切り（LifeTime）**: ¥4,800（Product ID: `jp.antigravity.petbreath.pro.lifetime`）

### 広告・アフィリエイト方針
- **AdMob**: 計測画面（タップ領域）にはバナーを置かず、誤タップ防止と低評価回避を徹底する。`Info.plist`（`GADApplicationIdentifier`・`SKAdNetworkItems`）と `PrivacyInfo.xcprivacy` を本番申請前に検証する。
- **Amazon アソシエイト（PR表記必須）**:
  - 日本（`ja`）: `https://www.amazon.co.jp/s?k=<keyword>&tag=shirokumacamp-22`
  - 海外ロケール: `https://www.amazon.com/s?k=<keyword>`
  - `URLComponents` で安全に生成し、リンク付近に必ず **`PR`** を明示する。
  - 紹介例: 投薬補助おやつ（ピルポケット）、デジタル体重計、ペット用温度・湿度計、介護マットなど。

---

## 6. 多言語対応（i18n / L10n）

- 初期対応言語: **日本語（`ja`）**、**英語（`en`）**、**中国語簡体字（`zh-Hans`）**、**中国語繁体字（`zh-Hant`）**
- フォールバック言語: 英語（`en`）
- 実装方式: `Localizable.xcstrings`（String Catalog）および `InfoPlist.xcstrings`
- 日付・時刻・数値フォーマットは固定書式を避け、`Date.FormatStyle` / `NumberFormatter` などロケール対応 API を使用する。
- `enum` の表示名も必ずローカライズヘルパー経由で返す。

---

## 7. 匿名フィードバック（FormSubmit）

- エンドポイント: `https://formsubmit.co/ajax/doronko.narunaru@gmail.com`
- 送信内容: カテゴリ（要望／不具合／その他）、メッセージ本文、アプリバージョン、OSバージョン、端末言語（氏名・メールアドレス・ペット情報・健康データ・位置情報などの個人情報は一切送信しない）
- プライバシーポリシーにも送信項目と匿名性を明記する。

---

## 8. 品質保証・開発運用

- **プロジェクト生成**: `xcodegen` があれば `project.yml` 管理で差分が追いやすく、`git` でのコンフリクトを最小化できる（未導入の場合は標準 Xcode プロジェクト構成で作成）。
- **ユニットテスト（XCTest）**:
  - 呼吸数（BPM）計算ロジック、ステータス判定、異常系（0秒・0タップ等）
  - 服薬スケジュール・日付キー生成
  - Amazon アソシエイト URL 生成（`ja` / 海外ロケール切替・エスケープ検証）
  - FormSubmit 送信ペイロード検証（個人情報が含まれないこと）
- **CI（GitHub Actions）**: macOS runner でのビルド・ユニットテスト自動実行
- **エラーハンドリング**: SwiftData 保存失敗、通知権限拒否、PDF生成失敗、StoreKit購入エラー、ネットワーク切断時にクラッシュさせず、ユーザー向け多言語メッセージ＋ログ出力を行う。

---

## 9. 実装マイルストーン

1. **Phase 1（MVPコア）**: プロジェクト初期化、`Localizable.xcstrings` 基盤、SwiftData モデル、4タブ画面、ワンタップ計測（ハプティクス・夜間配慮）、履歴・Swift Charts グラフ、お薬リマインダー通知
2. **Phase 2（マネタイズ・共有）**: PDF レポート生成＆共有シート、StoreKit 2 課金画面（月額・年額・買い切り＋復元）、Amazon アソシエイト導線（PR表記付き）、匿名フィードバック（FormSubmit）
3. **Phase 3（広告・品質・リリース準備）**: AdMob 組み込み（テストID→本番切替設計）、`PrivacyInfo.xcprivacy`・`InfoPlist.xcstrings`、ユニットテスト拡充、セルフレビュー、GitHub Actions CI、App Store 申請資料一式
