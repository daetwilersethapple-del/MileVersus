import XCTest

final class LocalizationTests: XCTestCase {
    private func bundle(_ language: String) throws -> Bundle {
        let resources = Bundle(for: Self.self)
        let path = try XCTUnwrap(resources.path(forResource: language, ofType: "lproj"))
        return try XCTUnwrap(Bundle(path: path))
    }

    func testEveryCopyConstantHasEveryTranslation() throws {
        for language in ["en", "es", "fr"] {
            let localized = try bundle(language)
            for copy in Copy.allCases {
                let value = localized.localizedString(forKey: copy.rawValue, value: "__MISSING__", table: "Localizable")
                XCTAssertNotEqual(value, "__MISSING__", "\(language): \(copy.rawValue)")
                XCTAssertFalse(value.isEmpty)
            }
        }
    }

    func testTranslationsPreserveFormatArguments() throws {
        let expression = try NSRegularExpression(pattern: "%([0-9]+\\$)?@")
        func arguments(_ string: String) -> [String] {
            expression.matches(in: string, range: NSRange(string.startIndex..., in: string))
                .compactMap { Range($0.range, in: string).map { String(string[$0]) } }.sorted()
        }
        for language in ["en", "es", "fr"] {
            let localized = try bundle(language)
            for copy in Copy.allCases {
                XCTAssertEqual(arguments(copy.rawValue), arguments(copy.localized(bundle: localized)),
                               "\(language): \(copy.rawValue)")
            }
        }
    }

    func testSpanishAndFrenchAreLoadedFromCatalog() throws {
        XCTAssertEqual(Copy.appearance.localized(bundle: try bundle("es")), "Apariencia")
        XCTAssertEqual(Copy.appearance.localized(bundle: try bundle("fr")), "Apparence")
        XCTAssertEqual(Copy.accessibleProgress.format("4", "33", "Al día", bundle: try bundle("es")),
                       "Millas recorridas: 4. Día del año: 33. Al día")
        XCTAssertEqual(Copy.dayDenominator.format("33", bundle: try bundle("fr")), "/33")
    }
}
