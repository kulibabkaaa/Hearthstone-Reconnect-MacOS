import Foundation
import Testing
@testable import AppCore

/// Guards `Resources/Localizable.xcstrings`: every text the code asks for is there in every language, nothing is left
/// over, and placeholders match. Reads the catalogue and the Swift sources from the checkout.
@Suite("Localization")
struct LocalizationTests {
  private static let languages = ["ru", "zh-Hans"]
  private static let root = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private struct Entry {
    let comment: String
    /// Language code → text. English is listed only where it differs from the key.
    let texts: [String: String]
  }

  private static func catalogue(_ name: String) throws -> [String: Entry] {
    let data = try Data(contentsOf: root.appendingPathComponent("Resources/\(name).xcstrings"))
    let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(json["sourceLanguage"] as? String == "en")
    let strings = try #require(json["strings"] as? [String: [String: Any]])
    return strings.mapValues { value in
      let localizations = value["localizations"] as? [String: [String: Any]] ?? [:]
      return Entry(
        comment: value["comment"] as? String ?? "",
        texts: localizations.compactMapValues { ($0["stringUnit"] as? [String: Any])?["value"] as? String })
    }
  }

  private struct Use {
    let key: String
    let defaultValue: String?
    let place: String
  }

  /// Every `String(localized: …)` in the app's own sources.
  private static func uses() throws -> [Use] {
    var uses: [Use] = []
    for folder in ["App", "Shared/AppCore"] {
      let directory = root.appendingPathComponent(folder)
      for file in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
      where file.pathExtension == "swift" {
        let source = try String(contentsOf: file, encoding: .utf8)
        var rest = Substring(source)
        while let call = rest.range(of: "String(localized:") {
          rest = rest[call.upperBound...]
          let literal = try #require(SwiftStringLiteral(at: rest), "unreadable text in \(file.lastPathComponent)")
          rest = literal.rest
          var defaultValue: String?
          if let label = rest.range(of: #"^\s*,\s*defaultValue:"#, options: .regularExpression) {
            let value = try #require(
              SwiftStringLiteral(at: rest[label.upperBound...]), "unreadable default in \(file.lastPathComponent)")
            defaultValue = value.text
            rest = value.rest
          }
          uses.append(Use(key: literal.text, defaultValue: defaultValue, place: file.lastPathComponent))
        }
      }
    }
    return uses
  }

  /// A key as the source has it, with every placeholder reduced to one sign: the source doesn't say whether an
  /// interpolated value is a number or a text.
  private static func shape(_ text: String) -> String {
    text.replacingOccurrences(of: #"%(\d+\$)?(@|lld)"#, with: "\u{FFFC}", options: .regularExpression)
  }

  /// Each placeholder with the number of the value it stands for, like "2@", in the order of the values.
  private static func placeholders(_ text: String) throws -> [String] {
    let pattern = try NSRegularExpression(pattern: #"%(?:(\d+)\$)?(@|lld)"#)
    var next = 0
    let found = pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { match -> (Int, String) in
      next += 1
      let position = Range(match.range(at: 1), in: text).flatMap { Int(text[$0]) } ?? next
      return (position, Range(match.range(at: 2), in: text).map { String(text[$0]) } ?? "")
    }
    return found.sorted { $0.0 < $1.0 }.map { "\($0.0)\($0.1)" }
  }

  @Test("Every text in the code is in the catalogue, and the catalogue has nothing else")
  func codeAndCatalogueAgree() throws {
    let uses = try Self.uses()
    #expect(uses.count > 200)
    let used = Set(uses.map { Self.shape($0.key) })
    let listed = Set(try Self.catalogue("Localizable").keys.map(Self.shape))
    #expect(used.subtracting(listed).sorted() == [], "add these to Resources/Localizable.xcstrings")
    #expect(listed.subtracting(used).sorted() == [], "no code shows these any more")
  }

  @Test("Every text has a Russian and a Chinese version and a note for translators")
  func everyLanguageIsComplete() throws {
    for name in ["Localizable", "InfoPlist"] {
      for (key, entry) in try Self.catalogue(name) {
        #expect(!entry.comment.isEmpty, "no comment: \(key)")
        for language in Self.languages {
          let text = entry.texts[language] ?? ""
          #expect(!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "no \(language): \(key)")
        }
      }
    }
  }

  @Test("No translation is the English text left as it was")
  func nothingIsLeftInEnglish() throws {
    for name in ["Localizable", "InfoPlist"] {
      for (key, entry) in try Self.catalogue(name) {
        for language in Self.languages {
          #expect(entry.texts[language] != entry.texts["en"] ?? key, "\(language): \(key)")
        }
      }
    }
  }

  @Test("Translations take the same values as the English text")
  func placeholdersMatch() throws {
    for (key, entry) in try Self.catalogue("Localizable") {
      let expected = try Self.placeholders(entry.texts["en"] ?? key)
      for (language, text) in entry.texts {
        #expect(try Self.placeholders(text) == expected, "\(language): \(key)")
        // A lone percent sign would be read as the start of a placeholder.
        let plain = Self.shape(text)
        #expect(!plain.contains("%"), "\(language): \(key)")
      }
    }
  }

  @Test("English in the catalogue is the English in the code")
  func englishMatchesTheCode() throws {
    let catalogue = try Self.catalogue("Localizable")
    let english = Dictionary(uniqueKeysWithValues: catalogue.map { (Self.shape($0.key), $0.value.texts["en"]) })
    for use in try Self.uses() {
      let listed = english[use.key].flatMap { $0 }.map(Self.shape)
      if let defaultValue = use.defaultValue {
        #expect(listed == defaultValue, "\(use.place): \(use.key)")
      } else if let listed {
        // Here the key is the English text, so a second one may only number its placeholders.
        #expect(listed == use.key, "\(use.place): \(use.key)")
      }
    }
    // Without any English entry the app would have no English folder, and a Mac set to English with Russian or
    // Chinese second in its language list would get that one.
    #expect(catalogue.values.contains { $0.texts["en"] != nil })
  }

  @Test("Text handed to a label, button, tooltip or VoiceOver goes through the catalogue")
  func noPlainTextInTheInterface() throws {
    let calls = #"(labelWithString|wrappingLabelWithString|checkboxWithTitle|[^a-zA-Z]title|toolTip|stringValue|"#
      + #"messageText|informativeText|setAccessibilityLabel|setAccessibilityHelp|accessibilityDescription|prompt|"#
      + #"withTitle|showError)(:|\(|\s*=)\s*"([^"\\]*)""#
    let pattern = try NSRegularExpression(pattern: calls)
    // Without letters ("100%") there is nothing to translate; "HS" stands in for a missing menu bar icon.
    func needsTranslation(_ text: String) -> Bool { text.contains(where: \.isLetter) && text != "HS" }
    let directory = Self.root.appendingPathComponent("App")
    for file in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
    where file.pathExtension == "swift" && !file.lastPathComponent.contains("Diagnostics") {
      let source = try String(contentsOf: file, encoding: .utf8)
      for match in pattern.matches(in: source, range: NSRange(source.startIndex..., in: source)) {
        let text = Range(match.range(at: 3), in: source).map { String(source[$0]) } ?? ""
        #expect(!needsTranslation(text), "\(file.lastPathComponent): \"\(text)\" isn't localized")
      }
    }
  }
}

/// The text of a Swift string literal at the start of `source` (after spaces), with each interpolated value reduced
/// to one sign. Reads what this project writes: one-line literals, and multi-line ones with `\` at line ends.
private struct SwiftStringLiteral {
  let text: String
  let rest: Substring

  init?(at source: Substring) {
    let start = source.drop { $0.isWhitespace }
    let isMultiline = start.hasPrefix("\"\"\"")
    guard isMultiline || start.hasPrefix("\"") else { return nil }
    var rest = start.dropFirst(isMultiline ? 3 : 1)
    var text = ""
    while let character = rest.first {
      if isMultiline ? rest.hasPrefix("\"\"\"") : character == "\"" {
        self.rest = rest.dropFirst(isMultiline ? 3 : 1)
        self.text = isMultiline ? Self.unindented(text) : text
        return
      }
      rest = rest.dropFirst()
      guard character == "\\" else { text.append(character); continue }
      guard let escaped = rest.popFirst() else { return nil }
      switch escaped {
      case "(":
        var depth = 1
        while depth > 0 {
          guard let next = rest.popFirst() else { return nil }
          if next == "(" { depth += 1 } else if next == ")" { depth -= 1 }
        }
        text.append("\u{FFFC}")
      case "\n":
        // A continued line: its break and the next line's indentation aren't part of the text.
        text.append("\u{2028}")
      default:
        text.append(escaped)
      }
    }
    return nil
  }

  private static func unindented(_ text: String) -> String {
    text.split(omittingEmptySubsequences: true) { $0 == "\n" || $0 == "\u{2028}" }
      .map { $0.drop { $0 == " " } }
      .filter { !$0.isEmpty }
      .joined()
  }
}

@Suite("Typed status lines")
struct StatusLineTests {
  @Test("Only the two lobby states that gave up offer a retry")
  func lobbyRetry() {
    #expect(LobbyStatus.allCases.filter(\.canRetry) == [.needsApproval, .couldNotAttach])
    // The same words to a reader, but the second one retries by itself.
    #expect(!LobbyStatus.couldNotLaunch.canRetry)
    #expect(LobbyStatus.allCases.allSatisfy { !$0.text.isEmpty })
  }

  @Test("Reconnect messages keep their own text and colour in the main window")
  func reconnectMessages() {
    #expect(MainWindowStatus.reconnect(.missingGame).text == ReconnectStatusMessage.missingGame.text)
    #expect(MainWindowStatus.reconnect(.missingGame).isError)
    #expect(!MainWindowStatus.reconnect(.triggered).isError)
    #expect(MainWindowStatus.reconnect(.missingGame) != .ready)
    #expect(!MainWindowStatus.ready.isError)
    #expect(MainWindowStatus.activationFailed.isError)
    #expect(MainWindowStatus.extensionOff.text.hasSuffix(
      "If the list opens instead, choose By Category, then Network Extensions."))
  }

  @Test("Cancelling a shortcut is no error, a refused one is")
  func shortcutFeedback() {
    #expect(!ShortcutFeedback.cancelled.isError)
    #expect(!ShortcutFeedback.reconnectChanged(display: "Cmd+Shift+W").isError)
    for problem in [ShortcutFeedback.alreadyInUse, .needsModifier, .unusableKey, .reservedForQuit] {
      #expect(problem.isError)
    }
    #expect(ShortcutFeedback.reconnectChanged(display: "Cmd+Shift+W").text == "Shortcut changed to Cmd+Shift+W.")
    #expect(ShortcutFeedback.positionChanged(display: "Cmd+Shift+L").text
      == "Position shortcut changed to Cmd+Shift+L.")
  }

  @Test("A saved shortcut is shown as it is, whatever its key", arguments: [
    "Cmd+Shift+W", "Cmd+Shift+Space", "Ctrl+Key 122", "Cmd++", "Cmd+Shift+Ц", "W", "",
  ])
  func shortcutDisplay(stored: String) {
    // No translations are loaded here, so the English names come back unchanged.
    #expect(ShortcutDisplay.localized(stored) == stored)
  }

  @Test("Saved key names match what the display looks for")
  func savedKeyNames() {
    #expect(ShortcutDisplay.spaceKeyName == "Space")
    #expect(ShortcutDisplay.numberedKeyName(122) == "Key 122")
  }

  @Test("An error in a log line is its domain and code, never macOS's translated description")
  func errorLogText() {
    let underlying = NSError(domain: "Inner", code: 7, userInfo: [NSLocalizedDescriptionKey: "Файл не существует."])
    let error = NSError(domain: "Outer", code: -3, userInfo: [
      NSLocalizedDescriptionKey: "Не удалось", NSUnderlyingErrorKey: underlying,
    ])
    #expect(ErrorLogText.describe(underlying) == "Inner 7")
    #expect(ErrorLogText.describe(error) == "Outer -3 (underlying: Inner 7)")
  }

  @Test("The macOS version in reports stays in English")
  func macOSVersion() {
    #expect(MacOSVersionText.text(
      version: OperatingSystemVersion(majorVersion: 15, minorVersion: 1, patchVersion: 0), build: "24B83")
      == "Version 15.1 (Build 24B83)")
    #expect(MacOSVersionText.text(
      version: OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 1), build: nil)
      == "Version 27.0.1")
    #expect(MacOSVersionText.current.hasPrefix("Version "))
    #expect(MacOSVersionText.current.contains("(Build "))
  }
}
