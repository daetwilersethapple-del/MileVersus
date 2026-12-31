import SwiftUI
import WidgetKit

enum PaceMetric: String, CaseIterable, Codable, Identifiable, Sendable {
    case classic, bank, projection, remaining
    var id: String { rawValue }
    var name: Copy {
        switch self {
        case .classic: return .classicMetric
        case .bank: return .mileageBank
        case .projection: return .projection
        case .remaining: return .remaining
        }
    }

    func meters(in insights: RunningInsights) -> Double {
        switch self {
        case .classic: return insights.total
        case .bank: return insights.bank
        case .projection: return insights.projection
        case .remaining: return insights.remaining
        }
    }
}

struct PaceCard: View {
    let insights: RunningInsights?
    var wide = false
    var appearance: PaceAppearance = .standard
    var metric: PaceMetric = .classic
    var isSample = false
    var inApp = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Label(isSample ? Copy.sampleData.text : Copy.appName.text, systemImage: isSample ? "hammer" : "figure.run")
                    .textCase(.uppercase)
                    .font(appearance.type(.widgetTitle))
                    .foregroundStyle(appearance.highlightColor)
                    .widgetAccentable()
                if let insights {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(mainValue(insights)).foregroundStyle(appearance.primaryColor)
                        if metric == .classic {
                            Text(Copy.dayDenominator.format(YearProgress.formatted(insights.goals.unit.value(insights.expected))))
                                .foregroundStyle(appearance.secondaryColor)
                        }
                    }
                    .font(appearance.type(wide ? .widgetValueWide : .widgetValue))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.4)
                    Text(metric == .classic ? Copy.distanceTarget.format(insights.goals.unit.symbol.text) : Copy.metricUnit.format(metric.name.text, insights.goals.unit.symbol.text))
                        .font(appearance.type(.widgetCaption)).foregroundStyle(appearance.secondaryColor)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(Copy.noRunningData.text)
                        .font(appearance.type(.widgetEmpty)).foregroundStyle(appearance.primaryColor)
                        .fixedSize(horizontal: false, vertical: true)
                    Text((inApp ? Copy.healthInGoals : .emptyWidgetDetail).text)
                        .font(appearance.type(.widgetCaption)).foregroundStyle(appearance.secondaryColor)
                }
            }
            if wide, let insights {
                Spacer(minLength: 0)
                Rectangle().fill(appearance.secondaryColor.opacity(0.3)).frame(width: 1, height: 64)
                VStack(alignment: .trailing, spacing: 6) {
                    Text(YearProgress.formatted(insights.goals.unit.value(abs(insights.bank))))
                        .font(appearance.type(.widgetDifference))
                        .foregroundStyle(appearance.highlightColor)
                        .widgetAccentable()
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                    Text(insights.goals.unit.symbol.text)
                        .font(appearance.type(.widgetCaption))
                    Text((abs(insights.goals.unit.value(insights.bank)) < 0.05 ? Copy.onPace : insights.bank >= 0 ? .surplus : .deficit).text)
                        .font(appearance.type(.widgetStatus))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(appearance.secondaryColor)
                .frame(maxWidth: 100, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary)
    }

    private func mainValue(_ insights: RunningInsights) -> String {
        let value = insights.goals.unit.value(metric.meters(in: insights))
        return YearProgress.formatted(abs(value) < 0.05 ? 0 : value)
    }

    private var summary: String {
        guard let insights else { return Copy.accessibleConnect.text }
        return Copy.metricSummary.format(metric.name.text, mainValue(insights), insights.goals.unit.symbol.text,
                                         insights.goals.unit.display(insights.expected))
    }
}
