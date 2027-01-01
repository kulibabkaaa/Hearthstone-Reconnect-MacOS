import Foundation

/// The language the app is shown in: the Mac's own choice, or one the app is translated into.
public enum AppLanguage: String, CaseIterable, Sendable {
  case systemDefault = ""
  case english = "en"
  case chinese = "zh-Hans"
  case russian = "ru"

  /// Where macOS keeps an app's own language, in the app's own settings. System Settings > Language & Region >
  /// Applications writes the same key, so both places always agree.
  public static let defaultsKey = "AppleLanguages"

  public static let translations: [AppLanguage] = [.english, .chinese, .russian]

  /// The language's name as its speakers write it, the same whatever language the app is in. Nil: the Mac's choice.
  public var ownName: String? {
    switch self {
    case .systemDefault: nil
    case .english: "English"
    case .chinese: "简体中文"
    case .russian: "Русский"
    }
  }

  /// The choice saved for this app. `appDomain` holds only what this app saved: the Mac's own list is under the same
  /// key in every app's defaults, and it isn't a choice made for this app.
  public init(savedIn appDomain: [String: Any]?) {
    let saved = appDomain?[Self.defaultsKey] as? [String] ?? []
    self = saved.isEmpty ? .systemDefault : Self.shown(for: saved)
  }

  /// The translation macOS picks for a list of languages, best first.
  public static func shown(for preferred: [String]) -> AppLanguage {
    let codes = Bundle.preferredLocalizations(from: translations.map(\.rawValue), forPreferences: preferred)
    return codes.first.flatMap(AppLanguage.init(rawValue:)) ?? .english
  }

  /// The translation this choice shows on a Mac with these languages.
  public func translation(macLanguages: [String]) -> AppLanguage {
    self == .systemDefault ? Self.shown(for: macLanguages) : self
  }
}
