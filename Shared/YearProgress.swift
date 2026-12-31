import Foundation

struct YearProgress: Codable, Equatable {
    let miles: Double
    let measuredAt: Date

    func miles(in date: Date, calendar: Calendar = .current) -> Double {
        calendar.isDate(measuredAt, equalTo: date, toGranularity: .year) ? miles : 0
    }

    static func dayNumber(on date: Date, calendar: Calendar = .current) -> Int {
        calendar.ordinality(of: .day, in: .year, for: date) ?? 1
    }

    func difference(on date: Date, calendar: Calendar = .current) -> Double {
        Double(Self.dayNumber(on: date, calendar: calendar)) - miles(in: date, calendar: calendar)
    }

    static func formatted(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}

struct ProgressStore {
    static let appGroup = "group.com.twomuch.mileversus"
    let defaults: UserDefaults?

    init(defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) { self.defaults = defaults }

    var hasRequestedAccess: Bool {
        get { defaults?.bool(forKey: "hasRequestedAccess") ?? false }
        nonmutating set { defaults?.set(newValue, forKey: "hasRequestedAccess") }
    }

    func migrateLegacySnapshot(to directory: URL? = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)) throws {
        guard let data = defaults?.data(forKey: "yearProgress") else { return }
        guard let directory else { throw CocoaError(.fileNoSuchFile) }
        var url = directory.appendingPathComponent("legacy-year-progress.json")
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
        defaults?.removeObject(forKey: "yearProgress")
    }
}
