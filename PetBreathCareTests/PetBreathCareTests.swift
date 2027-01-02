import XCTest
@testable import PetBreathCare

final class PetBreathCareTests: XCTestCase {
    func testCalculateBPMNormalAndRounding() {
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: 12, durationSeconds: 30), 24.0)
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: 15, durationSeconds: 60), 15.0)
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: 10, durationSeconds: 23), 26.1)
    }

    func testCalculateBPMEdgeCases() {
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: 0, durationSeconds: 30), 0.0)
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: 10, durationSeconds: 0), 0.0)
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: -3, durationSeconds: 30), 0.0)
        XCTAssertEqual(BreathingCalculator.calculateBPM(tapCount: 5, durationSeconds: -10), 0.0)
    }

    func testEvaluateStatusThresholds() {
        XCTAssertEqual(BreathingCalculator.evaluateStatus(bpm: 24, warningThreshold: 30, alertThreshold: 40), .normal)
        XCTAssertEqual(BreathingCalculator.evaluateStatus(bpm: 30, warningThreshold: 30, alertThreshold: 40), .warning)
        XCTAssertEqual(BreathingCalculator.evaluateStatus(bpm: 39.9, warningThreshold: 30, alertThreshold: 40), .warning)
        XCTAssertEqual(BreathingCalculator.evaluateStatus(bpm: 40, warningThreshold: 30, alertThreshold: 40), .alert)
        // alert が warning 以下に設定された異常値でも安全に補正されること
        XCTAssertEqual(BreathingCalculator.evaluateStatus(bpm: 31, warningThreshold: 30, alertThreshold: 20), .alert)
    }

    func testScheduledKeyAndTimeParsing() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 12))!
        XCTAssertEqual(
            BreathingCalculator.scheduledKey(date: date, timeString: "20:00", calendar: calendar),
            "2026-12-28_20:00"
        )

        let parsed = BreathingCalculator.parseTimeComponents("08:30")
        XCTAssertEqual(parsed?.hour, 8)
        XCTAssertEqual(parsed?.minute, 30)
        XCTAssertNil(BreathingCalculator.parseTimeComponents("25:00"))
        XCTAssertNil(BreathingCalculator.parseTimeComponents("invalid"))
    }

    func testSummaryStatistics() {
        XCTAssertNil(BreathingCalculator.summary(records: []))
        let records = [
            BreathingRecord(pet: nil, tapCount: 10, durationSeconds: 30, bpm: 20),
            BreathingRecord(pet: nil, tapCount: 15, durationSeconds: 30, bpm: 30),
            BreathingRecord(pet: nil, tapCount: 14, durationSeconds: 30, bpm: 28)
        ]
        let summary = BreathingCalculator.summary(records: records)
        XCTAssertNotNil(summary)
        XCTAssertEqual(summary?.average, 26.0)
        XCTAssertEqual(summary?.min, 20.0)
        XCTAssertEqual(summary?.max, 30.0)
    }

    func testAmazonAffiliateURLForJapanAndGlobal() {
        let jpURL = AffiliateLinkBuilder.amazonSearchURL(keyword: "犬 投薬 おやつ", locale: Locale(identifier: "ja_JP"))
        XCTAssertNotNil(jpURL)
        XCTAssertEqual(jpURL?.host, "www.amazon.co.jp")
        XCTAssertTrue(jpURL?.absoluteString.contains("tag=shirokumacamp-22") == true)

        let usURL = AffiliateLinkBuilder.amazonSearchURL(keyword: "pet pill pocket", locale: Locale(identifier: "en_US"))
        XCTAssertNotNil(usURL)
        XCTAssertEqual(usURL?.host, "www.amazon.com")
        XCTAssertFalse(usURL?.absoluteString.contains("shirokumacamp-22") == true)

        XCTAssertNil(AffiliateLinkBuilder.amazonSearchURL(keyword: "   ", locale: Locale(identifier: "ja_JP")))
    }

    func testFeedbackPayloadExcludesPersonalData() throws {
        let payload = FeedbackService.makePayload(
            category: .featureRequest,
            message: "グラフの色を増やしてほしい",
            appVersion: "1.0.0",
            osVersion: "iOS 27.0",
            locale: Locale(identifier: "ja_JP")
        )
        let data = try JSONEncoder().encode(payload)
        let jsonObject = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertNotNil(jsonObject)
        XCTAssertNil(jsonObject?["email"])
        XCTAssertNil(jsonObject?["name"])
        XCTAssertNil(jsonObject?["petName"])
        XCTAssertNil(jsonObject?["location"])
        XCTAssertEqual(jsonObject?["category"] as? String, "featureRequest")
    }

    func testPDFReportGenerationWithLongNoteAndEmptyCase() throws {
        let pet = Pet(name: "ココア", species: .dog, breed: "チワワ", weightKg: 2.8)

        XCTAssertThrowsError(
            try PDFReportGenerator.generateReport(pet: pet, records: [], rangeLabel: "14日", locale: Locale(identifier: "ja_JP"))
        )

        let longNote = String(repeating: "お薬の後によく眠っており、呼吸は落ち着いています。", count: 5)
        let records = [
            BreathingRecord(pet: pet, tapCount: 12, durationSeconds: 30, bpm: 24.0, state: .sleeping, coughLevel: .none, appetiteLevel: .none, note: longNote),
            BreathingRecord(pet: pet, tapCount: 16, durationSeconds: 30, bpm: 32.0, state: .resting, coughLevel: .mild, appetiteLevel: .none, note: "少し咳あり")
        ]
        let url = try PDFReportGenerator.generateReport(pet: pet, records: records, rangeLabel: "14日", locale: Locale(identifier: "ja_JP"))
        defer { try? FileManager.default.removeItem(at: url) }

        let data = try Data(contentsOf: url)
        XCTAssertGreaterThan(data.count, 1000)
        XCTAssertTrue(data.starts(with: "%PDF".data(using: .ascii)!))
    }

    @MainActor
    func testAdManagerVisibilityByProStatus() {
        XCTAssertTrue(AdManager.shouldShowAds(isPro: false))
        XCTAssertFalse(AdManager.shouldShowAds(isPro: true))
    }

    func testParseOptionalPositiveDoubleAndAppetiteScore() {
        XCTAssertEqual(BreathingCalculator.parseOptionalPositiveDouble("3.15"), 3.15)
        XCTAssertEqual(BreathingCalculator.parseOptionalPositiveDouble(" 3,2 "), 3.2)
        XCTAssertEqual(BreathingCalculator.parseOptionalPositiveDouble("120"), 120.0)
        XCTAssertNil(BreathingCalculator.parseOptionalPositiveDouble(""))
        XCTAssertNil(BreathingCalculator.parseOptionalPositiveDouble("0"))
        XCTAssertNil(BreathingCalculator.parseOptionalPositiveDouble("-1.5"))
        XCTAssertNil(BreathingCalculator.parseOptionalPositiveDouble("abc"))

        XCTAssertEqual(BreathingCalculator.appetiteScore(for: .none), 2)
        XCTAssertEqual(BreathingCalculator.appetiteScore(for: .mild), 1)
        XCTAssertEqual(BreathingCalculator.appetiteScore(for: .frequent), 0)
    }
}
