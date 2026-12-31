import XCTest

final class AppearanceTests: XCTestCase {
    func testExactlyFourFontChoices() {
        XCTAssertEqual(PaceFont.allCases.count, 4)
        XCTAssertEqual(Set(PaceFont.allCases.map(\.rawValue)).count, 4)
    }

    func testEveryPalettePairHasAccessibleTextContrast() {
        for theme in [PaceTheme.light, .dark] {
            for background in PaceBackground.allCases {
                for highlight in PaceHighlight.allCases {
                    let appearance = PaceAppearance(background: background, highlight: highlight, theme: theme).resolved(for: .dark)
                    XCTAssertGreaterThanOrEqual(appearance.highlightPalette.contrast(with: appearance.backgroundPalette), 4.5,
                                                "\(theme) / \(background) / \(highlight)")
                    XCTAssertGreaterThanOrEqual(appearance.highlightPalette.contrast(with: appearance.buttonPalette), 4.5)
                    XCTAssertGreaterThanOrEqual(appearance.primaryPalette.contrast(with: appearance.backgroundPalette), 4.5)
                    XCTAssertGreaterThanOrEqual(appearance.secondaryPalette.contrast(with: appearance.backgroundPalette), 4.5)
                }
            }
        }
    }

    func testContrastReferenceValues() {
        let white = PaletteColor(hex: 0xFFFFFF)
        let black = PaletteColor(hex: 0x000000)
        XCTAssertEqual(white.contrast(with: black), 21, accuracy: 0.001)
        XCTAssertEqual(white.contrast(with: white), 1, accuracy: 0.001)
    }

    func testAllAppearanceCombinationsRoundTrip() throws {
        for font in PaceFont.allCases {
            for background in PaceBackground.allCases {
                for highlight in PaceHighlight.allCases {
                    for theme in PaceTheme.allCases {
                        let appearance = PaceAppearance(font: font, background: background, highlight: highlight, theme: theme)
                        let data = try JSONEncoder().encode(appearance)
                        XCTAssertEqual(try JSONDecoder().decode(PaceAppearance.self, from: data), appearance)
                    }
                }
            }
        }
    }

    func testSystemThemeAndExplicitThemeResolution() throws {
        XCTAssertTrue(PaceAppearance.standard.resolved(for: .light).isLight)
        XCTAssertFalse(PaceAppearance.standard.resolved(for: .dark).isLight)
        XCTAssertTrue(PaceAppearance(theme: .light).resolved(for: .dark).isLight)
        XCTAssertFalse(PaceAppearance(theme: .dark).resolved(for: .light).isLight)
        let legacy = Data("{\"font\":\"serif\",\"background\":\"slate\",\"highlight\":\"blue\"}".utf8)
        let decoded = try JSONDecoder().decode(PaceAppearance.self, from: legacy)
        XCTAssertEqual(decoded.theme, .system)
        XCTAssertEqual(decoded.font, .serif)
        XCTAssertEqual(decoded.background, .slate)
    }

    func testPreferencesPersistAcrossStoreInstancesAndReset() throws {
        let suite = "MileVersusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let app = AppearanceStore(defaults: defaults)
        let widget = AppearanceStore(defaults: UserDefaults(suiteName: suite))
        XCTAssertEqual(app.load(), .standard)
        let selection = PaceAppearance(font: .serif, background: .slate, highlight: .mauve)
        app.save(selection)
        XCTAssertEqual(widget.load(), selection)
        app.save(.standard)
        XCTAssertEqual(widget.load(), .standard)
    }

    func testInvalidStoredPreferencesFallBackToDefaults() throws {
        let suite = "MileVersusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = AppearanceStore(defaults: defaults)
        for value in ["not-json", "{\"font\":\"custom\",\"background\":\"ink\",\"highlight\":\"green\"}", "{}"] {
            defaults.set(Data(value.utf8), forKey: AppearanceStore.storageKey)
            XCTAssertEqual(store.load(), .standard)
        }
        XCTAssertEqual(AppearanceStore(defaults: nil).load(), .standard)
    }
}
