import SwiftUI

enum PaceTypography {
    enum Role {
        case hero, heading, body, detail, caption, button, metric, goalValue, widgetEmpty
        case widgetTitle, widgetValue, widgetValueWide, widgetDifference, widgetCaption, widgetStatus, symbol
    }

    static func font(_ role: Role, family: PaceFont) -> Font {
        switch role {
        case .hero: return .system(.largeTitle, design: family.design).weight(.bold)
        case .goalValue: return .system(size: 64, weight: .semibold, design: family.design)
        case .widgetEmpty: return .system(size: 17, weight: .semibold, design: family.design)
        case .metric: return .system(.title2, design: family.design).weight(.semibold)
        case .heading: return .system(.headline, design: family.design)
        case .body: return .system(.body, design: family.design)
        case .detail: return .system(.subheadline, design: family.design)
        case .caption: return .system(.caption, design: family.design)
        case .button: return .system(.body, design: family.design).weight(.semibold)
        case .widgetTitle: return .system(size: 11, weight: .bold, design: family.design)
        case .widgetValue: return .system(size: 34, weight: .semibold, design: family.design)
        case .widgetValueWide: return .system(size: 40, weight: .semibold, design: family.design)
        case .widgetDifference: return .system(size: 30, weight: .semibold, design: family.design)
        case .widgetCaption: return .system(size: 10, weight: .medium, design: family.design)
        case .widgetStatus: return .system(size: 10, weight: .bold, design: family.design)
        case .symbol: return .system(.title, design: family.design)
        }
    }
}
