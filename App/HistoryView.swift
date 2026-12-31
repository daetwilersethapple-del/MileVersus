import SwiftUI

struct HistoryView: View {
    @ObservedObject var model: PaceModel
    let appearance: PaceAppearance
    @State private var selectedYear = Calendar.current.component(.year, from: Date.now)
    @State private var selectedMonth: Int?
    @State private var workoutScrollRequest = 0
    @Namespace private var yearSelection

    var body: some View {
        let insights = model.insights()
        let days = insights.dailyProgress(in: selectedYear)
        ScrollViewReader { scroll in
            PaceSplitLayout(appearance: appearance) {
                Text(Copy.history.text).font(appearance.type(.hero))
                if model.displayedArchive == nil {
                    ContentUnavailableView {
                        Label(Copy.workoutHistory.text, systemImage: "figure.run.circle")
                    } description: {
                        Text(Copy.historyEmpty.text)
                    }
                } else {
                    comparisons(insights)
                }
            } trailing: {
                if model.displayedArchive != nil {
                    yearSelector(insights)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Copy.runningHeatmap.text).font(appearance.type(.heading))
                        Text(Copy.heatmapExplanation.text).font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(1...12, id: \.self) { month in
                            monthTile(month, days: days, insights: insights)
                        }
                    }
                    HStack {
                        Text(Copy.less.text)
                        ForEach(1...4, id: \.self) { level in
                            RoundedRectangle(cornerRadius: 3).fill(appearance.highlightColor.opacity(Double(level) / 4))
                                .frame(width: 16, height: 16).accessibilityHidden(true)
                        }
                        Text(Copy.more.text)
                    }
                    .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(Copy.workoutHistory.text).font(appearance.type(.heading))
                            Spacer()
                            if selectedMonth != nil {
                                Button(Copy.allMonths.text) { selectedMonth = nil }
                                    .font(appearance.type(.caption))
                                    .buttonStyle(.bordered)
                            }
                        }
                        if let selectedMonth,
                           let date = Calendar.current.date(from: DateComponents(year: selectedYear, month: selectedMonth, day: 1)) {
                            Text(date.formatted(.dateTime.month(.wide).year()))
                                .font(appearance.type(.caption)).foregroundStyle(appearance.highlightColor)
                        }
                    }
                    .id("workout-log")
                    let runs = insights.archive.runs.filter {
                        Calendar.current.component(.year, from: $0.start) == selectedYear && $0.start <= insights.now &&
                        (selectedMonth == nil || Calendar.current.component(.month, from: $0.start) == selectedMonth)
                    }.sorted { $0.start > $1.start }
                    if runs.isEmpty { Text(Copy.noRuns.text).foregroundStyle(appearance.secondaryColor) }
                    ForEach(runs) { run in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: "figure.run")
                                .foregroundStyle(appearance.highlightColor)
                                .frame(width: 40, height: 40)
                                .background(appearance.highlightColor.opacity(0.1), in: Circle())
                            VStack(alignment: .leading, spacing: 6) {
                                Text(run.start.formatted(date: .abbreviated, time: .shortened)).font(appearance.type(.detail))
                                Text(run.source).font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                            }
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 6) {
                                Text(insights.goals.unit.display(run.meters)).font(appearance.type(.heading))
                                Text(Duration.seconds(run.duration).formatted(.time(pattern: .hourMinuteSecond)))
                                    .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                            }
                        }
                        .padding(16)
                        .background(appearance.surfaceColor, in: RoundedRectangle(cornerRadius: 22))
                    }
                }
            }
            .refreshable { await model.refresh() }
            .onChange(of: workoutScrollRequest) { _, _ in
                Task { @MainActor in
                    await Task.yield()
                    withAnimation(.smooth(duration: 0.55)) { scroll.scrollTo("workout-log", anchor: .top) }
                }
            }
        }
        .onChange(of: selectedYear) { _, _ in selectedMonth = nil }
        .sensoryFeedback(.selection, trigger: selectedYear)
    }

    private func comparisons(_ insights: RunningInsights) -> some View {
        let peak = max(1, insights.years.map { insights.total(in: $0, throughEquivalentDay: true) }.max() ?? 1)
        return PacePanel(appearance: appearance) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(Copy.historicalComparisons.text).font(appearance.type(.heading))
                    Text(insights.now.formatted(.dateTime.month(.wide).day()))
                        .font(appearance.type(.caption)).foregroundStyle(appearance.highlightColor)
                }
                Spacer()
                Image(systemName: "clock.arrow.circlepath").foregroundStyle(appearance.highlightColor)
            }
            ForEach(insights.years, id: \.self) { year in
                let distance = insights.total(in: year, throughEquivalentDay: true)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(String(year)).font(appearance.type(.heading))
                        Spacer()
                        Text(insights.goals.unit.display(distance))
                            .font(appearance.type(.metric)).foregroundStyle(appearance.highlightColor)
                            .monospacedDigit()
                    }
                    GeometryReader { geometry in
                        Capsule().fill(appearance.highlightColor.opacity(0.1))
                            .overlay(alignment: .leading) {
                                Capsule().fill(appearance.highlightColor.opacity(year == insights.years.first ? 1 : 0.5))
                                    .frame(width: geometry.size.width * min(1, distance / peak))
                            }
                    }
                    .frame(height: 5).accessibilityHidden(true)
                    Text(Copy.fullYearValue.format(insights.goals.unit.display(insights.total(in: year, throughEquivalentDay: false))))
                        .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
                }
                .padding(.vertical, 6)
            }
            DisclosureGroup(Copy.calculationNotes.text) {
                Text(Copy.comparisonExplanation.text).padding(.top, 8)
            }
            .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
        }
    }

    private func yearSelector(_ insights: RunningInsights) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(Copy.exploreYear.text).font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
            ScrollViewReader { years in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(insights.years, id: \.self) { year in
                            Button {
                                withAnimation(.snappy) { selectedYear = year }
                            } label: {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack(spacing: 18) {
                                        Text(String(year)).font(appearance.type(.hero)).monospacedDigit()
                                        Image(systemName: selectedYear == year ? "arrow.down.right" : "arrow.up.right")
                                            .font(appearance.type(.caption))
                                    }
                                    Text(insights.goals.unit.display(insights.total(in: year, throughEquivalentDay: false)))
                                        .font(appearance.type(.caption))
                                }
                                .padding(18)
                                .foregroundStyle(selectedYear == year ? appearance.buttonTextColor : appearance.primaryColor)
                                .background {
                                    if selectedYear == year {
                                        RoundedRectangle(cornerRadius: 24).fill(appearance.highlightColor.gradient)
                                            .matchedGeometryEffect(id: "year", in: yearSelection)
                                    } else {
                                        RoundedRectangle(cornerRadius: 24).fill(appearance.surfaceColor)
                                    }
                                }
                                .contentShape(RoundedRectangle(cornerRadius: 24))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Copy.selectYear.format(String(year)))
                            .accessibilityAddTraits(selectedYear == year ? [.isSelected] : [])
                            .id(year)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .scrollClipDisabled()
                .onChange(of: selectedYear) { _, year in
                    withAnimation(.snappy) { years.scrollTo(year, anchor: .center) }
                }
            }
        }
    }

    private func monthTile(_ month: Int, days: [DailyProgress], insights: RunningInsights) -> some View {
        let calendar = Calendar.current
        let monthDays = days.filter { calendar.component(.month, from: $0.date) == month }
        let first = monthDays.first?.date ?? insights.now
        let offset = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let total = monthDays.reduce(0) { $0 + $1.meters }
        let peak = max(insights.goals.dailyMeters(in: first) * 3, monthDays.map(\.meters).max() ?? 1)
        let title = first.formatted(.dateTime.month(.abbreviated))
        return Button {
            selectedMonth = month
            workoutScrollRequest += 1
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title).font(appearance.type(.heading))
                    Spacer(minLength: 0)
                    Image(systemName: selectedMonth == month ? "checkmark.circle.fill" : "arrow.down.right")
                        .foregroundStyle(appearance.highlightColor)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
                    ForEach(0..<42, id: \.self) { index in
                        let day = index - offset
                        if monthDays.indices.contains(day) {
                            let point = monthDays[day]
                            RoundedRectangle(cornerRadius: 3)
                                .fill(point.date > insights.now ? appearance.secondaryColor.opacity(0.05)
                                      : point.meters == 0 ? appearance.secondaryColor.opacity(0.1)
                                      : appearance.highlightColor.opacity(0.3 + 0.7 * min(1, point.meters / peak)))
                                .frame(height: 12)
                        } else {
                            Color.clear.frame(height: 12)
                        }
                    }
                }
                .accessibilityHidden(true)
                Text(insights.goals.unit.display(total))
                    .font(appearance.type(.caption)).foregroundStyle(appearance.secondaryColor)
            }
            .foregroundStyle(appearance.primaryColor)
            .padding(16)
            .background(appearance.surfaceColor, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .strokeBorder(selectedMonth == month ? appearance.highlightColor : appearance.primaryColor.opacity(0.08)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Copy.monthSummary.format(title, insights.goals.unit.display(total)))
        .accessibilityAddTraits(selectedMonth == month ? [.isSelected] : [])
    }
}
