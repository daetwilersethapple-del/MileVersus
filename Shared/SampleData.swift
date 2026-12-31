#if DEBUG
import Foundation

enum SampleData {
    static let preferenceKey = "developer.samples"

    static var isEnabled: Bool {
        get { UserDefaults(suiteName: ProgressStore.appGroup)?.bool(forKey: preferenceKey) ?? false }
        set { UserDefaults(suiteName: ProgressStore.appGroup)?.set(newValue, forKey: preferenceKey) }
    }

    static func archive(now: Date = .now, calendar: Calendar = .current) -> RunningArchive {
        let year = calendar.component(.year, from: now)
        let start = calendar.date(from: DateComponents(year: year - 2, month: 1, day: 1, hour: 9))!
        var day = start
        var records: [RunRecord] = []
        var index = 0
        while day <= now {
            let weekday = calendar.component(.weekday, from: day)
            if weekday != 2 && weekday != 5 && index % 11 != 0 {
                let meters = Double(3 + (index * 7 % 65)) / 10 * 1609.344
                records.append(RunRecord(id: UUID(), start: day, meters: meters, duration: meters / 2.8, source: Copy.sampleData.text))
            }
            index += 1
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        }
        return RunningArchive(runs: records.reversed(), updatedAt: now)
    }
}
#endif
