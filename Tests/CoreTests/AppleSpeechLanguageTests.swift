import XCTest
@testable import EBook

@MainActor final class AppleSpeechLanguageTests: XCTestCase {
    func testAutomaticEnglishUsesEnglishSystemVoice() {
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for:
            "The rain had stopped before dawn. Clara opened the bookshop and put the kettle on."), "en-US")
    }

    func testAutomaticChineseKeepsChineseSystemVoice() {
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for:
            "雨在清晨停了。许禾打开书店，把一封蓝色的信放在桌上。"), "zh-CN")
    }

    func testMixedTextFollowsItsDominantLanguage() {
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for:
            "她在书店里打开一本讲述海边生活的书，扉页上写着 Hello。窗外的雨已经停了。"), "zh-CN")
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for:
            "Clara found a postcard from the old harbour. Someone had written the word 海 on the back, beside a little drawing of a lighthouse."), "en-US")
    }

    func testUnknownTextRetainsChineseFallback() {
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for: ""), "zh-CN")
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for: "12345…!?"), "zh-CN")
    }

    func testExplicitVoiceLanguageTakesPriorityOverText() {
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for: "雨停了。", explicitLanguage: "en-GB"), "en-GB")
        XCTAssertEqual(AppleSpeechProvider.preferredVoiceLanguage(for: "The rain stopped.", explicitLanguage: "zh-CN"), "zh-CN")
    }
}
