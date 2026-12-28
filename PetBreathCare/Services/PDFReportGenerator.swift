import Foundation
#if canImport(UIKit)
import UIKit
#endif

enum PDFExportError: LocalizedError {
    case noRecords
    case renderingFailed(Error)

    var errorDescription: String? {
        switch self {
        case .noRecords:
            return String(localized: "pdf.error.noRecords", defaultValue: "出力できる記録がありません。")
        case .renderingFailed:
            return String(localized: "pdf.error.failed", defaultValue: "PDFの作成に失敗しました。もう一度お試しください。")
        }
    }
}

/// 獣医師提出用 PDF レポート生成サービス
enum PDFReportGenerator {
    #if canImport(UIKit)
    /// A4 サイズの PDF ファイルを一時ディレクトリに生成して URL を返す
    static func generateReport(
        pet: Pet,
        records: [BreathingRecord],
        rangeLabel: String,
        locale: Locale = .current
    ) throws -> URL {
        guard !records.isEmpty else {
            throw PDFExportError.noRecords
        }

        let sorted = records.sorted { $0.measuredAt > $1.measuredAt }
        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4 pt
        let margin: CGFloat = 40
        let contentWidth = pageRect.width - margin * 2

        let safeName = pet.name.replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: " ", with: "_")
        let fileName = "SRR_Report_\(safeName.isEmpty ? "Pet" : safeName)_\(Int(Date().timeIntervalSince1970)).pdf"
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        let titleFont = UIFont.boldSystemFont(ofSize: 18)
        let headingFont = UIFont.boldSystemFont(ofSize: 13)
        let bodyFont = UIFont.systemFont(ofSize: 10.5)
        let smallFont = UIFont.systemFont(ofSize: 9)

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        do {
            try renderer.writePDF(to: outputURL) { context in
                var currentY: CGFloat = 0

                func beginNewPage() {
                    context.beginPage()
                    currentY = margin
                }

                beginNewPage()

                // タイトル
                let title = String(localized: "pdf.title", defaultValue: "安静時呼吸数（SRR）記録レポート")
                let titleAttrs: [NSAttributedString.Key: Any] = [.font: titleFont, .foregroundColor: UIColor.label]
                title.draw(in: CGRect(x: margin, y: currentY, width: contentWidth, height: 28), withAttributes: titleAttrs)
                currentY += 32

                // ペット基本情報・出力期間
                let generatedAt = Date().formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale))
                let speciesLabel = pet.species.localizedName
                let weightPart = pet.weightKg.map { String(format: " / %.1f kg", $0) } ?? ""
                let breedPart = pet.breed.isEmpty ? "" : " (\(pet.breed))"
                let infoLines = [
                    "\(String(localized: "pdf.label.pet", defaultValue: "ペット")): \(pet.name) — \(speciesLabel)\(breedPart)\(weightPart)",
                    "\(String(localized: "pdf.label.period", defaultValue: "対象期間")): \(rangeLabel)  |  \(String(localized: "pdf.label.threshold", defaultValue: "目安しきい値")): \(pet.thresholdWarningBpm) / \(pet.thresholdAlertBpm) bpm",
                    "\(String(localized: "pdf.label.generatedAt", defaultValue: "作成日時")): \(generatedAt)"
                ]
                let infoAttrs: [NSAttributedString.Key: Any] = [.font: bodyFont, .foregroundColor: UIColor.darkGray]
                for line in infoLines {
                    line.draw(in: CGRect(x: margin, y: currentY, width: contentWidth, height: 18), withAttributes: infoAttrs)
                    currentY += 16
                }

                currentY += 8

                // サマリー
                if let summary = BreathingCalculator.summary(records: sorted) {
                    let summaryBox = CGRect(x: margin, y: currentY, width: contentWidth, height: 42)
                    UIColor(white: 0.95, alpha: 1.0).setFill()
                    UIBezierPath(roundedRect: summaryBox, cornerRadius: 6).fill()

                    let summaryText = String(
                        format: String(localized: "pdf.summary.line", defaultValue: "記録数: %d回   |   平均: %.1f bpm   |   最小: %.1f bpm   |   最大: %.1f bpm"),
                        sorted.count,
                        summary.average,
                        summary.min,
                        summary.max
                    )
                    let summaryAttrs: [NSAttributedString.Key: Any] = [.font: headingFont, .foregroundColor: UIColor.black]
                    summaryText.draw(
                        in: CGRect(x: margin + 12, y: currentY + 12, width: contentWidth - 24, height: 22),
                        withAttributes: summaryAttrs
                    )
                    currentY += 58
                }

                // テーブルヘッダー
                let columns: [(title: String, x: CGFloat, width: CGFloat)] = [
                    (String(localized: "pdf.col.date", defaultValue: "日時"), margin, 118),
                    (String(localized: "pdf.col.bpm", defaultValue: "BPM"), margin + 120, 56),
                    (String(localized: "pdf.col.state", defaultValue: "状態"), margin + 178, 76),
                    (String(localized: "pdf.col.symptoms", defaultValue: "咳 / 食欲"), margin + 256, 108),
                    (String(localized: "pdf.col.note", defaultValue: "メモ"), margin + 366, contentWidth - 366)
                ]

                func drawTableHeader() {
                    let headerRect = CGRect(x: margin, y: currentY, width: contentWidth, height: 22)
                    UIColor.systemTeal.withAlphaComponent(0.15).setFill()
                    UIBezierPath(rect: headerRect).fill()

                    let headerAttrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.boldSystemFont(ofSize: 9.5),
                        .foregroundColor: UIColor.black
                    ]
                    for col in columns {
                        col.title.draw(in: CGRect(x: col.x + 4, y: currentY + 5, width: col.width - 8, height: 15), withAttributes: headerAttrs)
                    }
                    currentY += 24
                }

                drawTableHeader()

                // レコード行（メモ欄の長さに応じて行高を動的計算し、複数行に折り返す）
                let footerReserve: CGFloat = 54
                let minRowHeight: CGFloat = 22
                let noteWidth = columns[4].width - 8
                let noteParagraphStyle = NSMutableParagraphStyle()
                noteParagraphStyle.lineBreakMode = .byWordWrapping
                let cellAttrs: [NSAttributedString.Key: Any] = [.font: smallFont, .foregroundColor: UIColor.black]
                let noteAttrs: [NSAttributedString.Key: Any] = [
                    .font: smallFont,
                    .foregroundColor: UIColor.black,
                    .paragraphStyle: noteParagraphStyle
                ]

                for (index, record) in sorted.enumerated() {
                    let noteText = record.note
                    let noteBounding = (noteText as NSString).boundingRect(
                        with: CGSize(width: noteWidth, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: noteAttrs,
                        context: nil
                    )
                    let rowHeight = max(minRowHeight, ceil(noteBounding.height) + 10)

                    if currentY + rowHeight + 4 > pageRect.height - footerReserve {
                        beginNewPage()
                        drawTableHeader()
                    }

                    if index % 2 == 1 {
                        UIColor(white: 0.97, alpha: 1.0).setFill()
                        UIBezierPath(rect: CGRect(x: margin, y: currentY, width: contentWidth, height: rowHeight)).fill()
                    }

                    let dateStr = record.measuredAt.formatted(Date.FormatStyle(date: .numeric, time: .shortened).locale(locale))
                    let bpmStr = String(format: "%.1f", record.bpm)
                    let stateStr = record.state.localizedName
                    let symptomsStr = "\(record.coughLevel.localizedCoughLabel()) / \(record.appetiteLevel.localizedAppetiteLabel())"
                    let status = BreathingCalculator.evaluateStatus(
                        bpm: record.bpm,
                        warningThreshold: pet.thresholdWarningBpm,
                        alertThreshold: pet.thresholdAlertBpm
                    )
                    let bpmColor: UIColor
                    switch status {
                    case .normal: bpmColor = .systemGreen
                    case .warning: bpmColor = .systemOrange
                    case .alert: bpmColor = .systemRed
                    }

                    let bpmAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 9.5), .foregroundColor: bpmColor]

                    dateStr.draw(in: CGRect(x: columns[0].x + 4, y: currentY + 5, width: columns[0].width - 8, height: 15), withAttributes: cellAttrs)
                    bpmStr.draw(in: CGRect(x: columns[1].x + 4, y: currentY + 5, width: columns[1].width - 8, height: 15), withAttributes: bpmAttrs)
                    stateStr.draw(in: CGRect(x: columns[2].x + 4, y: currentY + 5, width: columns[2].width - 8, height: 15), withAttributes: cellAttrs)
                    symptomsStr.draw(in: CGRect(x: columns[3].x + 4, y: currentY + 5, width: columns[3].width - 8, height: 15), withAttributes: cellAttrs)
                    noteText.draw(in: CGRect(x: columns[4].x + 4, y: currentY + 5, width: noteWidth, height: rowHeight - 8), withAttributes: noteAttrs)

                    currentY += rowHeight
                }

                // 医療免責フッター（最終ページ下部）
                let disclaimer = String(
                    localized: "medical.disclaimer.short",
                    defaultValue: "※ 本レポートは飼い主による日々の記録を補助するものであり、獣医療上の診断を代替するものではありません。"
                )
                let disclaimerAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 8.5), .foregroundColor: UIColor.gray]
                disclaimer.draw(
                    in: CGRect(x: margin, y: pageRect.height - 36, width: contentWidth, height: 24),
                    withAttributes: disclaimerAttrs
                )
            }

            AppLogger.pdf.info("PDF report generated at \(outputURL.lastPathComponent)")
            return outputURL
        } catch {
            AppLogger.pdf.error("PDF generation failed: \(error.localizedDescription)")
            throw PDFExportError.renderingFailed(error)
        }
    }
    #endif
}
