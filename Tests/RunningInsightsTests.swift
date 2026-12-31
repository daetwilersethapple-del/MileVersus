import XCTest

final class RunningInsightsTests: XCTestCase {
    private var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return result
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func run(_ date: Date, miles: Double) -> RunRecord {
        RunRecord(id: UUID(), start: date, meters: miles * 1609.344, duration: 1800, source: "Tests")
    }

    private func insights(_ runs: [RunRecord], now: Date, goals: GoalSettings = .standard) -> RunningInsights {
        RunningInsights(archive: RunningArchive(runs: runs, updatedAt: now), goals: goals, now: now, calendar: calendar)
    }

    func testOriginalFourMilesOnFebruarySecond() {
        let now = date(2026, 2, 2)
        let result = insights([run(date(2026, 2, 1), miles: 4)], now: now)
        XCTAssertEqual(result.total / 1609.344, 4, accuracy: 0.0001)
        XCTAssertEqual(result.expected / 1609.344, 33, accuracy: 0.0001)
        XCTAssertEqual(result.bank / 1609.344, -29, accuracy: 0.0001)
    }

    func testBankOffsetsRestDaysWithoutLosingSurplus() {
        let runs = [run(date(2026, 1, 1), miles: 10)]
        XCTAssertEqual(insights(runs, now: date(2026, 1, 3)).bankedDays, 7, accuracy: 0.0001)
        XCTAssertEqual(insights(runs, now: date(2026, 1, 10)).bank, 0, accuracy: 0.0001)
        XCTAssertEqual(insights(runs, now: date(2026, 1, 11)).bank / 1609.344, -1, accuracy: 0.0001)
    }

    func testRestCreditCannotCarryBeyondCalendarYear() {
        let runs = [run(date(2026, 1, 1), miles: 500)]
        XCTAssertEqual(insights(runs, now: date(2026, 12, 30)).bankedDays, 1)
        XCTAssertEqual(insights(runs, now: date(2026, 12, 31)).bankedDays, 0)
    }

    func testAnnualGoalRespectsLeapYears() {
        let goals = GoalSettings(unit: .kilometers, period: .annual, targetMeters: 366_000)
        XCTAssertEqual(goals.dailyMeters(in: date(2024, 2, 29), calendar: calendar), 1000, accuracy: 0.001)
        XCTAssertEqual(goals.expected(on: date(2024, 12, 31), calendar: calendar), 366_000, accuracy: 0.001)
        XCTAssertEqual(goals.annualMeters(in: date(2025, 1, 1), calendar: calendar), 366_000, accuracy: 0.001)
    }

    func testWeeklyGoalAccruesEvenly() {
        let goals = GoalSettings(unit: .kilometers, period: .weekly, targetMeters: 35_000)
        XCTAssertEqual(goals.expected(on: date(2026, 1, 7), calendar: calendar), 35_000, accuracy: 0.001)
    }

    func testChangingUnitsDoesNotChangePhysicalGoalOrBank() {
        var goals = GoalSettings.standard
        let before = insights([], now: date(2026, 2, 2), goals: goals)
        goals.unit = .kilometers
        let after = insights([], now: date(2026, 2, 2), goals: goals)
        XCTAssertEqual(before.expected, after.expected)
        XCTAssertEqual(before.bank, after.bank)
        XCTAssertEqual(DistanceUnit.kilometers.value(1609.344), 1.609344, accuracy: 0.000001)
    }

    func testCatchUpIncludesTodayAndDeadlineAndFutureTargets() throws {
        let result = insights([run(date(2026, 2, 1), miles: 4)], now: date(2026, 2, 2))
        let plan = try XCTUnwrap(result.catchUp(by: date(2026, 2, 9)))
        XCTAssertEqual(plan.daily / 1609.344, 4.5, accuracy: 0.0001)
        XCTAssertEqual(plan.weekly / 1609.344, 31.5, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(result.catchUp(by: date(2026, 2, 2))).daily / 1609.344, 29, accuracy: 0.0001)
        XCTAssertNil(result.catchUp(by: date(2026, 2, 1)))
        XCTAssertNil(result.catchUp(by: date(2027, 1, 1)))
    }

    func testCatchUpNeverNegativeAndYearEndHasOneDay() throws {
        let now = date(2026, 12, 31)
        let result = insights([run(now.addingTimeInterval(-60), miles: 500)], now: now)
        XCTAssertEqual(try XCTUnwrap(result.catchUp(by: now)).daily, 0)
        XCTAssertEqual(result.remaining, 0)
    }

    func testProjectionUsesElapsedCalendarDays() {
        let now = date(2026, 1, 10)
        let result = insights([run(date(2026, 1, 9), miles: 20)], now: now)
        XCTAssertEqual(result.projection / 1609.344, 730, accuracy: 0.0001)
    }

    func testNewYearAndFutureRunsDoNotContaminateCurrentTotal() {
        let now = date(2026, 1, 1)
        let result = insights([run(date(2025, 12, 31), miles: 100), run(date(2026, 1, 2), miles: 10)], now: now)
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.expected / 1609.344, 1, accuracy: 0.0001)
        XCTAssertEqual(result.projection, 0)
    }

    func testHeatmapHasAllDaysAndAggregatesMultipleRuns() throws {
        let now = date(2024, 12, 31)
        let day = date(2024, 3, 10)
        let result = insights([run(day, miles: 3), run(day.addingTimeInterval(3600), miles: 2)], now: now)
        let points = result.dailyProgress()
        XCTAssertEqual(points.count, 366)
        XCTAssertEqual(Set(points.map(\.date)).count, 366)
        XCTAssertEqual(try XCTUnwrap(points.first { calendar.isDate($0.date, inSameDayAs: day) }).meters / 1609.344, 5, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(points.last).cumulative / 1609.344, 5, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(points.last).expected, result.annualTarget, accuracy: 0.001)
    }

    func testHistoricalComparisonCutsOffAtEquivalentDay() {
        let result = insights([run(date(2025, 2, 2), miles: 4), run(date(2025, 2, 3), miles: 8)], now: date(2026, 2, 2))
        XCTAssertEqual(result.total(in: 2025, throughEquivalentDay: true) / 1609.344, 4, accuracy: 0.0001)
        XCTAssertEqual(result.total(in: 2025, throughEquivalentDay: false) / 1609.344, 12, accuracy: 0.0001)
        XCTAssertEqual(result.years, [2026, 2025])
    }

    func testInvalidGoalsAreRejectedAndValidGoalsPersist() throws {
        let suite = "MileVersusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = GoalStore(defaults: defaults)
        let goal = GoalSettings(unit: .kilometers, period: .annual, targetMeters: 500_000)
        store.save(goal)
        XCTAssertEqual(GoalStore(defaults: UserDefaults(suiteName: suite)).load(), goal)
        for amount in [0.0, -10, .infinity, .nan, 1e20] {
            XCTAssertFalse(GoalSettings(targetMeters: amount).isValid)
            store.save(GoalSettings(targetMeters: amount))
            XCTAssertEqual(store.load(), goal)
        }
    }

    #if DEBUG
    func testDeveloperSamplesHaveMultipleYearsAndNoFutureRuns() {
        let now = date(2026, 2, 2)
        let archive = SampleData.archive(now: now, calendar: calendar)
        XCTAssertFalse(archive.runs.isEmpty)
        XCTAssertTrue(archive.runs.allSatisfy { $0.start <= now && $0.meters >= 0 })
        XCTAssertEqual(Set(archive.runs.map { calendar.component(.year, from: $0.start) }).count, 3)
    }
    #endif
}
