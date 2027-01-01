import Foundation
import Testing

@testable import AppCore

@Suite("App language")
struct AppLanguageTests {
  @Test("without a choice for this app, it follows the Mac", arguments: [nil, [:], ["AppleLanguages": [String]()]])
  func noChoice(appDomain: [String: [String]]?) {
    #expect(AppLanguage(savedIn: appDomain) == .systemDefault)
  }

  @Test("a choice made here or in System Settings is recognised", arguments: [
    (["en"], AppLanguage.english), (["en-GB"], .english), (["ru"], .russian), (["ru-UA"], .russian),
    (["zh-Hans"], .chinese), (["zh-Hans-CN"], .chinese), (["ru-RU", "en-US"], .russian),
  ])
  func savedChoice(saved: [String], expected: AppLanguage) {
    #expect(AppLanguage(savedIn: [AppLanguage.defaultsKey: saved]) == expected)
  }

  @Test("what each choice shows depends on the Mac only for System Default", arguments: [
    (["en-US", "ru-GB", "uk-GB"], AppLanguage.english), (["uk-UA", "ru-UA"], .russian), (["uk-UA"], .english),
    (["zh-Hans-CN"], .chinese), (["zh-Hant-TW", "en-US"], .english), ([], .english),
  ])
  func shownTranslation(mac: [String], expected: AppLanguage) {
    #expect(AppLanguage.systemDefault.translation(macLanguages: mac) == expected)
    for choice in AppLanguage.translations {
      #expect(choice.translation(macLanguages: mac) == choice)
    }
  }

  @Test("the menu offers every translation the app has, in its own writing")
  func menu() throws {
    let root = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let data = try Data(contentsOf: root.appendingPathComponent("Resources/Localizable.xcstrings"))
    let catalogue = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    let strings = try #require(catalogue["strings"] as? [String: [String: Any]])
    let languages = Set(strings.values.flatMap { ($0["localizations"] as? [String: Any] ?? [:]).keys })
    #expect(Set(AppLanguage.translations.map(\.rawValue)) == languages.union(["en"]))
    #expect(AppLanguage.translations.map(\.ownName) == ["English", "简体中文", "Русский"])
    #expect(AppLanguage.systemDefault.ownName == nil)
  }
}
