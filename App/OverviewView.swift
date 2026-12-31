import SwiftUI
import Charts

struct OverviewView: View {
    @ObservedObject var model: PaceModel
    let appearance: PaceAppearance
    let openInfo: () -> Void
    @State private var deadline = Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let insights = model.insights(now: context.date)
            PaceSplitLayout(appearance: appearance) {
                summary(insights)
            } trailing: {
                if model.displayedArchive != nil { details(insights) }
            }
            .refreshable { await model.refresh() }
        }
    }

    @ViewBuilder
    private func summary(_ insights: RunningInsights) -> some View {
        HStack(alignment: .top) {
            Text(Copy.hero.text).font(appearance.type(.hero))
            Spacer(minLength: 0)
            if model.sampleMode {
                Image(systemName: "hammer.circle.fill")
                    .foregroundStyle(appearance.highlightColor)
                    .accessibilityLabel(Copy.sampleData.text)
                    .accessibilityIdentifier("overview.samples")
            }
        }
        if model.displayedArchive == nil {
            HealthConnectButton(appearance: appearance, action: openInfo)
        }
        PacePanel(appearance: appearance) {
            PaceCard(insights: model.displayedArchive == nil ? nil : insights, wide: true, appearance: appearance, inApp: true)
                .frame(minHeight: 128)
        }
        if model.displayedArchive != nil {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                metric(.mileageBank, value: insights.goals.unit.display(insights.bank))
                metric(.projection, value: insights.goals.unit.display(insights.projection))
                metric(.remaining, value: insights.goals.unit.display(insights.remaining))
                metric(.restCredit, value: YearProgress.formatted(insights.bankedDays))
            }
        }
        if model.isLoading { ProgressView().frame(maxWidth: .infinity) }
        if let error = model.errorMessage {
            Text(error).font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
        }
    }

    @ViewBuilder
    private func details(_ insights: RunningInsights) -> some View {
        PacePanel(appearance: appearance) {
            Text(Copy.cumulativeProgress.text).font(appearance.type(.heading))
            ProgressChart(insights: insights, appearance: appearance)
            Text(Copy.goalExplanation.text)
                .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
        }
        PacePanel(appearance: appearance) {
            Text(Copy.catchUpCalculator.text).font(appearance.type(.heading))
            Text(Copy.catchUpExplanation.text).font(appearance.type(.detail))
            DatePicker(Copy.catchUpBy.text, selection: Binding(
                get: { clampedDeadline(insights) }, set: { deadline = $0 }),
                in: Calendar.current.startOfDay(for: insights.now)...lastDay(insights), displayedComponents: .date)
            if let catchUp = insights.catchUp(by: clampedDeadline(insights)) {
                HStack {
                    metricValue(.perDay, value: insights.goals.unit.display(catchUp.daily))
                    Spacer()
                    metricValue(.perWeek, value: insights.goals.unit.display(catchUp.weekly))
                }
            }
        }
        DisclosureGroup(Copy.calculationNotes.text) {
            VStack(alignment: .leading, spacing: 12) {
                Text(Copy.bankExplanation.text)
                Text(Copy.projectionExplanation.text)
                Text(Copy.restCreditExplanation.text)
            }
            .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
            .padding(.top, 10)
        }
    }

    private func lastDay(_ insights: RunningInsights) -> Date {
        Calendar.current.startOfDay(for: insights.year.end.addingTimeInterval(-1))
    }

    private func clampedDeadline(_ insights: RunningInsights) -> Date {
        min(max(deadline, Calendar.current.startOfDay(for: insights.now)), lastDay(insights))
    }

    private func metric(_ title: Copy, value: String) -> some View {
        PacePanel(appearance: appearance) { metricValue(title, value: value) }
    }

    private func metricValue(_ title: Copy, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.text).font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
            Text(value).font(appearance.type(.metric)).foregroundStyle(appearance.highlightColor)
                .monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
        }
    }
}

struct ProgressChart: View {
    let insights: RunningInsights
    let appearance: PaceAppearance

    var body: some View {
        let points = insights.dailyProgress()
        Chart {
            ForEach(points) { point in
                LineMark(x: .value(Copy.date.text, point.date), y: .value(Copy.distance.text, insights.goals.unit.value(point.expected)))
                    .foregroundStyle(by: .value(Copy.series.text, Copy.expected.text))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                if point.date <= insights.now {
                    LineMark(x: .value(Copy.date.text, point.date), y: .value(Copy.distance.text, insights.goals.unit.value(point.cumulative)))
                        .foregroundStyle(by: .value(Copy.series.text, Copy.actual.text))
                        .lineStyle(StrokeStyle(lineWidth: 3))
                }
            }
        }
        .chartForegroundStyleScale([Copy.actual.text: appearance.highlightColor, Copy.expected.text: appearance.secondaryColor])
        .chartXAxis { AxisMarks(values: .stride(by: .month, count: 3)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated)) } }
        .chartYAxisLabel(insights.goals.unit.symbol.text)
        .frame(height: 210)
        .accessibilityLabel(Copy.chartSummary.format(insights.goals.unit.display(insights.total), insights.goals.unit.display(insights.expected)))
    }
}
