import XCTest
import SwiftUI

final class WidgetMetricTests: XCTestCase {
    private var insights: RunningInsights {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 2, day: 2, hour: 12))!
        let record = RunRecord(id: UUID(), start: now.addingTimeInterval(-3600), meters: 4 * 1609.344, duration: 1800, source: "Tests")
        return RunningInsights(archive: RunningArchive(runs: [record], updatedAt: now), goals: .standard, now: now, calendar: calendar)
    }

    func testConfiguredMetricsUseTheSameInsightsAsApp() {
        let result = insights
        XCTAssertEqual(PaceMetric.classic.meters(in: result), result.total)
        XCTAssertEqual(PaceMetric.bank.meters(in: result), result.bank)
        XCTAssertEqual(PaceMetric.projection.meters(in: result), result.projection)
        XCTAssertEqual(PaceMetric.remaining.meters(in: result), result.remaining)
    }

    @MainActor
    func testSmallAndWideCardsRenderAcrossFontsThemesAndMetrics() {
        let result = insights
        for theme in [PaceTheme.light, .dark] {
            for font in PaceFont.allCases {
                for metric in PaceMetric.allCases {
                    for wide in [false, true] {
                        let appearance = PaceAppearance(font: font, theme: theme).resolved(for: .light)
                        let card = PaceCard(insights: result, wide: wide, appearance: appearance, metric: metric)
                            .padding(16)
                            .frame(width: wide ? 338 : 158, height: 158)
                            .background(appearance.backgroundColor)
                        let renderer = ImageRenderer(content: card)
                        XCTAssertNotNil(renderer.uiImage, "\(theme) / \(font) / \(metric) / \(wide)")
                    }
                }
            }
        }
    }
}
