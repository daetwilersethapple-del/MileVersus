import SwiftUI
import Charts

struct GoalsView: View {
    @ObservedObject var model: PaceModel
    let appearance: PaceAppearance
    let openInfo: () -> Void
    @State private var draft: GoalSettings

    init(model: PaceModel, appearance: PaceAppearance, openInfo: @escaping () -> Void) {
        self.model = model
        self.appearance = appearance
        self.openInfo = openInfo
        _draft = State(initialValue: model.goals)
    }

    var body: some View {
        NavigationStack {
            PaceSplitLayout(appearance: appearance) {
                Text(Copy.goals.text).font(appearance.type(.hero))
                GoalEditor(settings: $model.goals, draft: $draft, appearance: appearance)
                if model.sampleMode {
                    Label(Copy.sampleData.text, systemImage: "hammer")
                        .font(appearance.type(.caption)).foregroundStyle(appearance.highlightColor)
                }
            } trailing: {
                GoalOutlookView(goal: draft, appearance: appearance)
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Copy.settings.text, systemImage: "gearshape", action: openInfo)
                        .accessibilityIdentifier("goals.settings")
                }
            }
        }
        .onChange(of: model.goals) { _, goal in draft = goal }
    }
}

struct GoalEditor: View {
    @Binding var settings: GoalSettings
    @Binding var draft: GoalSettings
    let appearance: PaceAppearance
    @State private var saved = false
    @FocusState private var isEditing: Bool
    @Namespace private var selection

    private var amount: Binding<Double> {
        Binding(get: { draft.unit.value(draft.targetMeters) }, set: { draft.targetMeters = $0 * draft.unit.metersPerUnit })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 7) {
                    Label(Copy.mileageGoal.text, systemImage: "scope")
                        .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                    Text(Copy.setYourPace.text).font(appearance.type(.hero))
                }
                Spacer(minLength: 12)
                HStack(spacing: 2) {
                    ForEach(DistanceUnit.allCases) { unit in
                        Button {
                            withAnimation(.snappy) { draft.unit = unit }
                        } label: {
                            Text(unit.symbol.text)
                                .font(appearance.type(.button))
                                .padding(.horizontal, 12).padding(.vertical, 12)
                                .foregroundStyle(draft.unit == unit ? appearance.buttonTextColor : appearance.secondaryColor)
                                .background {
                                    if draft.unit == unit {
                                        Capsule().fill(appearance.highlightColor).matchedGeometryEffect(id: "unit", in: selection)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(unit.name.text)
                        .accessibilityAddTraits(draft.unit == unit ? [.isSelected] : [])
                    }
                }
                .padding(4)
                .background(appearance.primaryColor.opacity(0.045), in: Capsule())
                .accessibilityIdentifier("goals.units")
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                TextField(Copy.targetAmount.text, value: amount, format: .number.precision(.fractionLength(0...2)))
                    .font(appearance.type(.goalValue))
                    .monospacedDigit()
                    .keyboardType(.decimalPad)
                    .focused($isEditing)
                    .textFieldStyle(.plain)
                    .minimumScaleFactor(0.45)
                    .accessibilityIdentifier("goals.amount")
                Text(draft.unit.symbol.text)
                    .font(appearance.type(.metric)).foregroundStyle(appearance.secondaryColor)
            }
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) {
                Capsule().fill(appearance.highlightColor.opacity(isEditing ? 0.8 : 0.18)).frame(height: 2)
            }
            HStack(spacing: 6) {
                ForEach(GoalPeriod.allCases) { option in
                    Button {
                        withAnimation(.snappy) { draft.period = option }
                    } label: {
                        VStack(spacing: 9) {
                            Image(systemName: symbol(for: option)).font(appearance.type(.metric))
                            Text(option.name.text).font(appearance.type(.caption))
                        }
                        .frame(maxWidth: .infinity, minHeight: 78)
                        .foregroundStyle(draft.period == option ? appearance.highlightColor : appearance.secondaryColor)
                        .background {
                            if draft.period == option {
                                RoundedRectangle(cornerRadius: 20).fill(appearance.highlightColor.opacity(0.12))
                                    .matchedGeometryEffect(id: "period", in: selection)
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.name.text)
                    .accessibilityAddTraits(draft.period == option ? [.isSelected] : [])
                }
            }
            if draft.isValid {
                Label(Copy.annualEquivalent.format(draft.unit.display(draft.annualMeters(in: .now))), systemImage: "flag.checkered")
                    .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                    .contentTransition(.numericText())
            }
            Button {
                settings = draft
                isEditing = false
                withAnimation(.snappy) { saved = true }
            } label: {
                HStack {
                    Text((saved ? Copy.goalSaved : .saveGoal).text)
                    Spacer()
                    Image(systemName: saved ? "checkmark.circle.fill" : "arrow.up.right")
                }
            }
            .buttonStyle(PaceActionButtonStyle(appearance: appearance))
            .disabled(!draft.isValid)
            .accessibilityIdentifier("goals.save")
            DisclosureGroup(Copy.calculationNotes.text) {
                Text(Copy.goalExplanation.text)
                    .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                    .padding(.top, 10)
            }
            .font(appearance.type(.caption))
        }
        .padding(24)
        .background {
            RoundedRectangle(cornerRadius: 32)
                .fill(appearance.surfaceColor)
                .overlay(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 32)
                        .fill(LinearGradient(colors: [appearance.highlightColor.opacity(0.12), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
        }
        .overlay(RoundedRectangle(cornerRadius: 32).strokeBorder(appearance.highlightColor.opacity(0.16)))
        .sensoryFeedback(.success, trigger: saved) { _, new in new }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(Copy.done.text) { isEditing = false }
            }
        }
        .onChange(of: draft) { _, _ in saved = false }
    }

    private func symbol(for period: GoalPeriod) -> String {
        switch period {
        case .daily: return "sun.max"
        case .weekly: return "calendar"
        case .annual: return "flag.checkered"
        }
    }
}

private enum GoalHorizon: String, CaseIterable, Identifiable {
    case day, month, year
    var id: String { rawValue }
    var name: Copy {
        switch self {
        case .day: return .day
        case .month: return .month
        case .year: return .year
        }
    }
    var component: Calendar.Component {
        switch self {
        case .day: return .day
        case .month: return .month
        case .year: return .year
        }
    }
}

private struct GoalPlanPoint: Identifiable {
    let date: Date
    let meters: Double
    var id: Date { date }
}

struct GoalOutlookView: View {
    let goal: GoalSettings
    let appearance: PaceAppearance
    @State private var horizon: GoalHorizon = .month

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 10) {
                    Label(Copy.goalOutlook.text, systemImage: "sparkles").font(appearance.type(.hero))
                    Text(Copy.goalOutlookDetail.text).font(appearance.type(.detail)).foregroundStyle(appearance.secondaryColor)
                }
                if goal.isValid {
                    outlook(now: context.date)
                } else {
                    ContentUnavailableView {
                        Label(Copy.targetAmount.text, systemImage: "scope")
                    } description: {
                        Text(Copy.invalidGoalPreview.text)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func outlook(now: Date) -> some View {
        let calendar = Calendar.current
        let interval = calendar.dateInterval(of: horizon.component, for: now)!
        let month = calendar.dateInterval(of: .month, for: now)!
        let daily = goal.dailyMeters(in: now)
        let periodDays = max(1, calendar.dateComponents([.day], from: interval.start, to: interval.end).day ?? 1)
        let monthDays = calendar.dateComponents([.day], from: month.start, to: month.end).day ?? 30
        let total = daily * Double(periodDays)
        PacePanel(appearance: appearance) {
            Picker(Copy.goalHorizon.text, selection: $horizon) {
                ForEach(GoalHorizon.allCases) { scope in Text(scope.name.text).tag(scope) }
            }
            .pickerStyle(.segmented)
            Text(goal.unit.display(total))
                .font(appearance.type(.hero)).foregroundStyle(appearance.highlightColor)
                .contentTransition(.numericText()).monospacedDigit()
                .minimumScaleFactor(0.5).lineLimit(1)
            Text(now.formatted(horizon == .day ? .dateTime.month(.wide).day() : horizon == .month ? .dateTime.month(.wide).year() : .dateTime.year()))
                .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
            targetChart(points: points(in: interval, daily: daily, days: periodDays), total: total)
        }
        PacePanel(appearance: appearance) {
            equivalent(.perDay, value: goal.unit.display(daily), symbol: "sun.max")
            Divider().overlay(appearance.primaryColor.opacity(0.06))
            equivalent(.perMonth, value: goal.unit.display(daily * Double(monthDays)), symbol: "calendar")
            Divider().overlay(appearance.primaryColor.opacity(0.06))
            equivalent(.annualGoal, value: goal.unit.display(goal.annualMeters(in: now)), symbol: "flag.checkered")
        }
        PacePanel(appearance: appearance) {
            Text(Copy.monthlyTargets.text).font(appearance.type(.heading))
            Chart(months(in: now, daily: daily)) { point in
                BarMark(x: .value(Copy.month.text, point.date, unit: .month), y: .value(Copy.distance.text, goal.unit.value(point.meters)))
                    .foregroundStyle(appearance.highlightColor.gradient).cornerRadius(4)
            }
            .chartXAxis { AxisMarks(values: .stride(by: .month, count: 2)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated)) } }
            .chartYAxisLabel(goal.unit.symbol.text)
            .frame(height: 145)
            Text(Copy.goalPlanExplanation.text).font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
        }
    }

    private func equivalent(_ title: Copy, value: String, symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(appearance.highlightColor).frame(width: 24)
            Text(title.text).font(appearance.type(.detail)).foregroundStyle(appearance.secondaryColor)
            Spacer(minLength: 8)
            Text(value).font(appearance.type(.metric)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
        }
    }

    private func points(in interval: DateInterval, daily: Double, days: Int) -> [GoalPlanPoint] {
        if horizon == .day {
            return (0...24).map { step in
                GoalPlanPoint(date: interval.start.addingTimeInterval(interval.duration * Double(step) / 24), meters: daily * Double(step) / 24)
            }
        }
        return (0...days).compactMap { step in
            Calendar.current.date(byAdding: .day, value: step, to: interval.start).map {
                GoalPlanPoint(date: $0, meters: daily * Double(step))
            }
        }
    }

    private func months(in now: Date, daily: Double) -> [GoalPlanPoint] {
        let calendar = Calendar.current
        guard let year = calendar.dateInterval(of: .year, for: now),
              let range = calendar.range(of: .month, in: .year, for: now) else { return [] }
        return range.compactMap { month in
            guard let date = calendar.date(byAdding: .month, value: month - range.lowerBound, to: year.start),
                  let days = calendar.range(of: .day, in: .month, for: date) else { return nil }
            return GoalPlanPoint(date: date, meters: daily * Double(days.count))
        }
    }

    private func targetChart(points: [GoalPlanPoint], total: Double) -> some View {
        Chart(points) { point in
            AreaMark(x: .value(Copy.date.text, point.date), y: .value(Copy.distance.text, goal.unit.value(point.meters)))
                .foregroundStyle(LinearGradient(colors: [appearance.highlightColor.opacity(0.22), appearance.highlightColor.opacity(0.01)], startPoint: .top, endPoint: .bottom))
            LineMark(x: .value(Copy.date.text, point.date), y: .value(Copy.distance.text, goal.unit.value(point.meters)))
                .foregroundStyle(appearance.highlightColor).lineStyle(StrokeStyle(lineWidth: 3))
        }
        .chartXAxis {
            switch horizon {
            case .day:
                AxisMarks(values: .stride(by: .hour, count: 6)) { _ in AxisValueLabel(format: .dateTime.hour()) }
            case .month:
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in AxisValueLabel(format: .dateTime.day()) }
            case .year:
                AxisMarks(values: .stride(by: .month, count: 3)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated)) }
            }
        }
        .chartYAxisLabel(goal.unit.symbol.text)
        .frame(height: 190)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.goalChartSummary.format(goal.unit.display(total), horizon.name.text))
    }
}
