import Foundation

struct RunRecord: Codable, Equatable, Identifiable {
    let id: UUID
    let start: Date
    let meters: Double
    let duration: TimeInterval
    let source: String
}

struct RunningArchive: Codable, Equatable {
    let runs: [RunRecord]
    let updatedAt: Date
}

enum DistanceUnit: String, Codable, CaseIterable, Identifiable {
    case miles, kilometers
    var id: String { rawValue }
    var metersPerUnit: Double { self == .miles ? 1609.344 : 1000 }
    var name: Copy { self == .miles ? .unitMiles : .unitKilometers }
    var symbol: Copy { self == .miles ? .unitMi : .unitKm }
    func value(_ meters: Double) -> Double { meters / metersPerUnit }
    func display(_ meters: Double) -> String {
        Copy.distanceValue.format(YearProgress.formatted(value(meters)), symbol.text)
    }
}

enum GoalPeriod: String, Codable, CaseIterable, Identifiable {
    case daily, weekly, annual
    var id: String { rawValue }
    var name: Copy {
        switch self {
        case .daily: return .daily
        case .weekly: return .weekly
        case .annual: return .annual
        }
    }
}

struct GoalSettings: Codable, Equatable {
    var unit: DistanceUnit = .miles
    var period: GoalPeriod = .daily
    var targetMeters: Double = 1609.344

    static let standard = GoalSettings()
    var isValid: Bool { targetMeters.isFinite && targetMeters > 0 && targetMeters <= 1_000_000_000 }

    func dailyMeters(in year: Date, calendar: Calendar = .current) -> Double {
        switch period {
        case .daily: return targetMeters
        case .weekly: return targetMeters / 7
        case .annual: return targetMeters / Double(calendar.range(of: .day, in: .year, for: year)?.count ?? 365)
        }
    }

    func expected(on date: Date, calendar: Calendar = .current) -> Double {
        dailyMeters(in: date, calendar: calendar) * Double(YearProgress.dayNumber(on: date, calendar: calendar))
    }

    func annualMeters(in date: Date, calendar: Calendar = .current) -> Double {
        dailyMeters(in: date, calendar: calendar) * Double(calendar.range(of: .day, in: .year, for: date)?.count ?? 365)
    }
}

struct GoalStore {
    static let key = "goals.v1"
    let defaults: UserDefaults?
    init(defaults: UserDefaults? = UserDefaults(suiteName: ProgressStore.appGroup)) { self.defaults = defaults }

    func load() -> GoalSettings {
        guard let data = defaults?.data(forKey: Self.key),
              let settings = try? JSONDecoder().decode(GoalSettings.self, from: data), settings.isValid else { return .standard }
        return settings
    }

    func save(_ settings: GoalSettings) {
        guard settings.isValid, let data = try? JSONEncoder().encode(settings) else { return }
        defaults?.set(data, forKey: Self.key)
    }
}

struct ProtectedArchiveStore {
    let directory: URL?

    init(directory: URL? = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: ProgressStore.appGroup)) {
        self.directory = directory
    }

    func load() -> RunningArchive? {
        guard let url = directory?.appendingPathComponent("running-history.json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(RunningArchive.self, from: data)
    }

    func save(_ archive: RunningArchive) throws {
        guard let directory else { throw CocoaError(.fileNoSuchFile) }
        let url = directory.appendingPathComponent("running-history.json")
        let data = try JSONEncoder().encode(archive)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        var protectedURL = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try protectedURL.setResourceValues(values)
    }
}

struct DailyProgress: Identifiable {
    let date: Date
    let meters: Double
    let cumulative: Double
    let expected: Double
    var id: Date { date }
}

struct RunningInsights {
    let archive: RunningArchive
    let goals: GoalSettings
    var now: Date = .now
    var calendar: Calendar = .current

    var year: DateInterval { calendar.dateInterval(of: .year, for: now)! }
    var daysInYear: Int { calendar.range(of: .day, in: .year, for: now)?.count ?? 365 }
    var elapsedDays: Int { YearProgress.dayNumber(on: now, calendar: calendar) }
    var currentRuns: [RunRecord] { archive.runs.filter { $0.start >= year.start && $0.start <= now } }
    var total: Double { currentRuns.reduce(0) { $0 + $1.meters } }
    var expected: Double { goals.expected(on: now, calendar: calendar) }
    var bank: Double { total - expected }
    var annualTarget: Double { goals.annualMeters(in: now, calendar: calendar) }
    var projection: Double { total / Double(elapsedDays) * Double(daysInYear) }
    var remaining: Double { max(0, annualTarget - total) }
    var bankedDays: Double { min(Double(daysInYear - elapsedDays), max(0, bank) / goals.dailyMeters(in: now, calendar: calendar)) }

    func catchUp(by date: Date) -> (daily: Double, weekly: Double)? {
        let today = calendar.startOfDay(for: now)
        let deadline = calendar.startOfDay(for: date)
        guard deadline >= today, deadline < year.end else { return nil }
        let days = (calendar.dateComponents([.day], from: today, to: deadline).day ?? 0) + 1
        let required = max(0, goals.expected(on: deadline, calendar: calendar) - total)
        return (required / Double(days), required / Double(days) * 7)
    }

    func dailyProgress(in selectedYear: Int? = nil) -> [DailyProgress] {
        let yearNumber = selectedYear ?? calendar.component(.year, from: now)
        guard let start = calendar.date(from: DateComponents(year: yearNumber, month: 1, day: 1)),
              let interval = calendar.dateInterval(of: .year, for: start),
              let dayCount = calendar.range(of: .day, in: .year, for: start)?.count else { return [] }
        let grouped = Dictionary(grouping: archive.runs.filter { $0.start >= interval.start && $0.start < interval.end && $0.start <= now }) {
            calendar.startOfDay(for: $0.start)
        }.mapValues { $0.reduce(0) { $0 + $1.meters } }
        var cumulative = 0.0
        return (0..<dayCount).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let meters = grouped[date] ?? 0
            cumulative += meters
            return DailyProgress(date: date, meters: meters, cumulative: cumulative, expected: goals.expected(on: date, calendar: calendar))
        }
    }

    var years: [Int] {
        Array(Set(archive.runs.filter { $0.start <= now }.map { calendar.component(.year, from: $0.start) })
            .union([calendar.component(.year, from: now)])).sorted(by: >)
    }

    func total(in selectedYear: Int, throughEquivalentDay: Bool) -> Double {
        let reference = calendar.date(from: DateComponents(year: selectedYear, month: 1, day: 1))!
        let maxDay = calendar.range(of: .day, in: .year, for: reference)?.count ?? 365
        let cutoff = throughEquivalentDay ? min(elapsedDays, maxDay) : maxDay
        return archive.runs.filter {
            calendar.component(.year, from: $0.start) == selectedYear && $0.start <= now &&
            YearProgress.dayNumber(on: $0.start, calendar: calendar) <= cutoff
        }.reduce(0) { $0 + $1.meters }
    }
}
