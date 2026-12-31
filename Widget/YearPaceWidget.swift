import SwiftUI
import WidgetKit
import AppIntents

extension PaceMetric: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { TypeDisplayRepresentation(name: "Widget metric") }
    static var caseDisplayRepresentations: [PaceMetric: DisplayRepresentation] {
        [.classic: DisplayRepresentation(title: "Mileage versus target"),
         .bank: DisplayRepresentation(title: "Mileage bank"),
         .projection: DisplayRepresentation(title: "Year-end projection"),
         .remaining: DisplayRepresentation(title: "Remaining this year")]
    }
}

struct PaceWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "MileVersus"
    @Parameter(title: "Widget metric", default: .classic) var metric: PaceMetric
}

struct PaceEntry: TimelineEntry {
    let date: Date
    let archive: RunningArchive?
    var goals = GoalStore().load()
    var appearance = AppearanceStore().load()
    var metric: PaceMetric = .classic
    var isSample = false

    var insights: RunningInsights? {
        archive.map { RunningInsights(archive: $0, goals: goals, now: date) }
    }
}

struct PaceProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PaceEntry {
        PaceEntry(date: .now, archive: nil)
    }

    func snapshot(for configuration: PaceWidgetIntent, in context: Context) async -> PaceEntry {
        entry(date: .now, archive: ProtectedArchiveStore().load(), metric: configuration.metric)
    }

    func timeline(for configuration: PaceWidgetIntent, in context: Context) async -> Timeline<PaceEntry> {
        var archive = ProtectedArchiveStore().load()
        var samples = false
        #if DEBUG
        samples = SampleData.isEnabled
        #endif
        if !samples, ProgressStore().hasRequestedAccess, RunningHealthStore.isAvailable {
            do {
                let latest = try await RunningHealthStore().archive()
                try? ProtectedArchiveStore().save(latest)
                archive = latest
            } catch {}
        }
        let now = Date.now
        let tomorrow = Calendar.current.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(86400)
        return Timeline(entries: [entry(date: now, archive: archive, metric: configuration.metric),
                                  entry(date: tomorrow, archive: archive, metric: configuration.metric)],
                        policy: .after(now.addingTimeInterval(1800)))
    }

    private func entry(date: Date, archive: RunningArchive?, metric: PaceMetric) -> PaceEntry {
        #if DEBUG
        if SampleData.isEnabled {
            return PaceEntry(date: date, archive: SampleData.archive(), metric: metric, isSample: true)
        }
        #endif
        return PaceEntry(date: date, archive: archive, metric: metric)
    }
}

struct PaceWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.redactionReasons) private var redactionReasons
    let entry: PaceEntry

    private var appearance: PaceAppearance { entry.appearance.resolved(for: colorScheme) }

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                Gauge(value: min(1, max(0, (entry.insights?.total ?? 0) / (entry.insights?.annualTarget ?? 1)))) {
                    Image(systemName: "figure.run")
                } currentValueLabel: {
                    Text(entry.insights.map { YearProgress.formatted($0.goals.unit.value($0.total)) } ?? YearProgress.formatted(0))
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .accessibilityLabel(entry.archive == nil ? Copy.noRunningData.text : Copy.annualGoal.text)
            case .accessoryInline, .accessoryRectangular:
                if let insights = entry.insights {
                    Text(entry.metric == .classic
                         ? Copy.inlineProgress.format(insights.goals.unit.display(insights.total), insights.goals.unit.display(insights.expected))
                         : Copy.metricUnit.format(entry.metric.name.text, insights.goals.unit.display(entry.metric.meters(in: insights))))
                        .font(appearance.type(.caption))
                        .minimumScaleFactor(0.5)
                } else {
                    Text(Copy.noRunningData.text)
                }
            default:
                PaceCard(insights: entry.insights, wide: family == .systemMedium, appearance: appearance,
                         metric: entry.metric, isSample: entry.isSample)
            }
        }
        .containerBackground(appearance.backgroundColor, for: .widget)
        .privacySensitive()
        .environment(\.redactionReasons, (entry.archive?.runs.isEmpty ?? true) ? redactionReasons.subtracting(.placeholder) : redactionReasons)
    }
}

@main
struct MileVersusWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MileVersusWidget", intent: PaceWidgetIntent.self, provider: PaceProvider()) { entry in
            PaceWidgetView(entry: entry)
        }
        .configurationDisplayName(Text(Copy.appName.text))
        .description(Text(Copy.widgetDescription.text))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

#Preview(as: .systemMedium) {
    MileVersusWidget()
} timeline: {
    PaceEntry(date: .now, archive: nil)
}
