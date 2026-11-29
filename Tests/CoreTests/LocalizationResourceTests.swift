import Foundation
import XCTest
@testable import EBook

final class LocalizationResourceTests: XCTestCase {
    private func localized(_ language: String) throws -> Bundle {
        let url = try XCTUnwrap(Bundle.main.url(forResource: language, withExtension: "lproj"))
        return try XCTUnwrap(Bundle(url: url))
    }

    func testEnglishAndChineseTablesAreActuallyBundled() throws {
        XCTAssertTrue(Set(Bundle.main.localizations).isSuperset(of: ["en", "zh-Hans"]))
        for language in ["en", "zh-Hans"] {
            let bundle = try localized(language)
            XCTAssertNotNil(bundle.url(forResource: "Localizable", withExtension: "strings"))
            XCTAssertNotNil(bundle.url(forResource: "InfoPlist", withExtension: "strings"))
            XCTAssertEqual(bundle.localizedString(forKey: "CFBundleDisplayName", value: nil, table: "InfoPlist"), "eBOOK")
        }
        XCTAssertEqual(try localized("en").localizedString(forKey: "书架", value: nil, table: nil), "Library")
        XCTAssertEqual(try localized("zh-Hans").localizedString(forKey: "书架", value: nil, table: nil), "书架")
    }

    func testUnsupportedLanguageHasEnglishResourceFallback() throws {
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "CFBundleDevelopmentRegion") as? String, "en")
        XCTAssertEqual(Set(Bundle.main.object(forInfoDictionaryKey: "CFBundleLocalizations") as? [String] ?? []), ["en", "zh-Hans"])
        XCTAssertEqual(Bundle.preferredLocalizations(from: ["en", "zh-Hans"], forPreferences: ["fr"]).first, "en")
        XCTAssertEqual(try localized("en").localizedString(forKey: "阅读设置", value: nil, table: nil), "Reading Settings")
    }

    func testLocalizedProgressFormatsPreserveNumericArgument() throws {
        let en = try localized("en").localizedString(forKey: "已读 %d%%", value: nil, table: nil)
        let zh = try localized("zh-Hans").localizedString(forKey: "已读 %d%%", value: nil, table: nil)
        XCTAssertEqual(String(format: en, 42), "42% read")
        XCTAssertEqual(String(format: zh, 42), "已读 42%")
    }
}
