import SwiftUI

struct PaletteColor: Equatable {
    let hex: UInt32

    private var channels: [Double] {
        [Double((hex >> 16) & 255), Double((hex >> 8) & 255), Double(hex & 255)].map { $0 / 255 }
    }

    var color: Color {
        let rgb = channels
        return Color(.sRGB, red: rgb[0], green: rgb[1], blue: rgb[2], opacity: 1)
    }

    var luminance: Double {
        let linear = channels.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return linear[0] * 0.2126 + linear[1] * 0.7152 + linear[2] * 0.0722
    }

    func contrast(with other: PaletteColor) -> Double {
        (max(luminance, other.luminance) + 0.05) / (min(luminance, other.luminance) + 0.05)
    }

    static let primaryText = PaletteColor(hex: 0xCDD6F4)
    static let secondaryText = PaletteColor(hex: 0xBAC2DE)
}

enum PaceFont: String, CaseIterable, Codable, Identifiable {
    case classic, rounded, serif, mono

    var id: String { rawValue }

    var name: Copy {
        switch self {
        case .classic: return .fontClassic
        case .rounded: return .fontRounded
        case .serif: return .fontSerif
        case .mono: return .fontMono
        }
    }

    var design: Font.Design {
        switch self {
        case .classic: return .default
        case .rounded: return .rounded
        case .serif: return .serif
        case .mono: return .monospaced
        }
    }
}

enum PaceBackground: String, CaseIterable, Codable, Identifiable {
    case ink, midnight, dusk, slate

    var id: String { rawValue }

    var name: Copy {
        switch self {
        case .ink: return .backgroundInk
        case .midnight: return .backgroundMidnight
        case .dusk: return .backgroundDusk
        case .slate: return .backgroundSlate
        }
    }

    var paletteColor: PaletteColor {
        switch self {
        case .ink: return PaletteColor(hex: 0x11111B)
        case .midnight: return PaletteColor(hex: 0x1E1E2E)
        case .dusk: return PaletteColor(hex: 0x24273A)
        case .slate: return PaletteColor(hex: 0x2E3440)
        }
    }
}

enum PaceHighlight: String, CaseIterable, Codable, Identifiable {
    case green, teal, blue, mauve, peach, yellow

    var id: String { rawValue }

    var name: Copy {
        switch self {
        case .green: return .highlightGreen
        case .teal: return .highlightTeal
        case .blue: return .highlightBlue
        case .mauve: return .highlightMauve
        case .peach: return .highlightPeach
        case .yellow: return .highlightYellow
        }
    }

    var paletteColor: PaletteColor {
        switch self {
        case .green: return PaletteColor(hex: 0xA6E3A1)
        case .teal: return PaletteColor(hex: 0x94E2D5)
        case .blue: return PaletteColor(hex: 0x89B4FA)
        case .mauve: return PaletteColor(hex: 0xCBA6F7)
        case .peach: return PaletteColor(hex: 0xFAB387)
        case .yellow: return PaletteColor(hex: 0xF9E2AF)
        }
    }
}

enum PaceTheme: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var name: Copy {
        switch self {
        case .system: return .themeSystem
        case .light: return .themeLight
        case .dark: return .themeDark
        }
    }
    var preferredScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

extension PaceBackground {
    var lightName: Copy {
        switch self {
        case .ink: return .backgroundPaper
        case .midnight: return .backgroundCream
        case .dusk: return .backgroundLilac
        case .slate: return .backgroundSeafoam
        }
    }

    var lightPaletteColor: PaletteColor {
        switch self {
        case .ink: return PaletteColor(hex: 0xEFF1F5)
        case .midnight: return PaletteColor(hex: 0xFAF8F3)
        case .dusk: return PaletteColor(hex: 0xDFCEF5)
        case .slate: return PaletteColor(hex: 0xC8E6D5)
        }
    }
}

extension PaceHighlight {
    var lightPaletteColor: PaletteColor {
        switch self {
        case .green: return PaletteColor(hex: 0x27613A)
        case .teal: return PaletteColor(hex: 0x00666A)
        case .blue: return PaletteColor(hex: 0x1E4B99)
        case .mauve: return PaletteColor(hex: 0x6D3DAA)
        case .peach: return PaletteColor(hex: 0x9A3C16)
        case .yellow: return PaletteColor(hex: 0x745000)
        }
    }
}

struct PaceAppearance: Codable, Equatable {
    var font: PaceFont
    var background: PaceBackground
    var highlight: PaceHighlight
    var theme: PaceTheme
    private(set) var isLight = false

    enum CodingKeys: String, CodingKey { case font, background, highlight, theme }

    init(font: PaceFont = .rounded, background: PaceBackground = .ink,
         highlight: PaceHighlight = .green, theme: PaceTheme = .system) {
        self.font = font
        self.background = background
        self.highlight = highlight
        self.theme = theme
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        font = try values.decode(PaceFont.self, forKey: .font)
        background = try values.decode(PaceBackground.self, forKey: .background)
        highlight = try values.decode(PaceHighlight.self, forKey: .highlight)
        theme = try values.decodeIfPresent(PaceTheme.self, forKey: .theme) ?? .system
    }

    static let standard = PaceAppearance()
    var backgroundPalette: PaletteColor { isLight ? background.lightPaletteColor : background.paletteColor }
    var highlightPalette: PaletteColor { isLight ? highlight.lightPaletteColor : highlight.paletteColor }
    var primaryPalette: PaletteColor { isLight ? PaletteColor(hex: 0x24273A) : .primaryText }
    var secondaryPalette: PaletteColor { isLight ? PaletteColor(hex: 0x4C4F69) : .secondaryText }
    var buttonPalette: PaletteColor { isLight ? PaletteColor(hex: 0xEFF1F5) : PaceBackground.ink.paletteColor }
    var surfaceColor: Color { isLight ? Color.white.opacity(0.48) : Color.white.opacity(0.035) }
    var backgroundColor: Color { backgroundPalette.color }
    var highlightColor: Color { highlightPalette.color }
    var primaryColor: Color { primaryPalette.color }
    var secondaryColor: Color { secondaryPalette.color }
    var buttonTextColor: Color { buttonPalette.color }

    func resolved(for scheme: ColorScheme) -> PaceAppearance {
        var result = self
        result.isLight = (theme.preferredScheme ?? scheme) == .light
        return result
    }

    func type(_ role: PaceTypography.Role) -> Font {
        PaceTypography.font(role, family: font)
    }
}

struct AppearanceStore {
    static let storageKey = "appearance.v1"
    let defaults: UserDefaults?

    init(defaults: UserDefaults? = UserDefaults(suiteName: ProgressStore.appGroup)) {
        self.defaults = defaults
    }

    func load() -> PaceAppearance {
        guard let data = defaults?.data(forKey: Self.storageKey),
              let appearance = try? JSONDecoder().decode(PaceAppearance.self, from: data) else {
            return .standard
        }
        return appearance
    }

    func save(_ appearance: PaceAppearance) {
        guard let data = try? JSONEncoder().encode(appearance) else { return }
        defaults?.set(data, forKey: Self.storageKey)
    }
}
