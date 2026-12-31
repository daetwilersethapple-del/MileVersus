import XCTest

final class YearProgressTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    func testFebruarySecondExample() {
        let date = date(2026, 2, 2)
        let progress = YearProgress(miles: 4, measuredAt: date)
        XCTAssertEqual(YearProgress.dayNumber(on: date, calendar: calendar), 33)
        XCTAssertEqual(progress.miles(in: date, calendar: calendar), 4)
        XCTAssertEqual(progress.difference(on: date, calendar: calendar), 29)
    }

    func testLeapYearAndYearEnd() {
        XCTAssertEqual(YearProgress.dayNumber(on: date(2024, 2, 29), calendar: calendar), 60)
        XCTAssertEqual(YearProgress.dayNumber(on: date(2024, 12, 31), calendar: calendar), 366)
        XCTAssertEqual(YearProgress.dayNumber(on: date(2025, 12, 31), calendar: calendar), 365)
        XCTAssertEqual(YearProgress.dayNumber(on: date(2026, 1, 1), calendar: calendar), 1)
    }

    func testNewYearDiscardsCachedMileage() {
        let progress = YearProgress(miles: 400, measuredAt: date(2025, 12, 31))
        XCTAssertEqual(progress.miles(in: date(2026, 1, 1), calendar: calendar), 0)
        XCTAssertEqual(progress.difference(on: date(2026, 1, 1), calendar: calendar), 1)
    }

    func testAheadAndExactlyOnPace() {
        let date = date(2026, 2, 2)
        XCTAssertEqual(YearProgress(miles: 40.5, measuredAt: date).difference(on: date, calendar: calendar), -7.5)
        XCTAssertEqual(YearProgress(miles: 33, measuredAt: date).difference(on: date, calendar: calendar), 0)
    }

    func testDayNumberAcrossDaylightSaving() {
        XCTAssertEqual(YearProgress.dayNumber(on: date(2026, 3, 8), calendar: calendar), 67)
        XCTAssertEqual(YearProgress.dayNumber(on: date(2026, 3, 9), calendar: calendar), 68)
    }

    func testSnapshotRoundTrip() throws {
        let progress = YearProgress(miles: 12.75, measuredAt: date(2026, 2, 2))
        XCTAssertEqual(try JSONDecoder().decode(YearProgress.self, from: JSONEncoder().encode(progress)), progress)
    }
}
