import Foundation

/// The short answer to recording a shortcut, shown for a few seconds. Typed, so "cancelled" is told from a real
/// problem by its meaning and never by its words, which are translated.
public enum ShortcutFeedback: Equatable, Sendable {
  /// `display` is the stored form (see `ShortcutDisplay`).
  case reconnectChanged(display: String)
  case positionChanged(display: String)
  case alreadyInUse
  case needsModifier
  case unusableKey
  case reservedForQuit
  case cancelled

  public var text: String {
    switch self {
    case .reconnectChanged(let display):
      String(localized: "Shortcut changed to \(ShortcutDisplay.localized(display)).")
    case .positionChanged(let display):
      String(localized: "Position shortcut changed to \(ShortcutDisplay.localized(display)).")
    case .alreadyInUse: String(localized: "That shortcut is already in use. Choose another one.")
    case .needsModifier: String(localized: "Add Command, Shift, Option, or Control.")
    case .unusableKey: String(localized: "That key can't be used. Choose another one.")
    case .reservedForQuit: String(localized: "Choose a shortcut other than Command-Q.")
    case .cancelled: String(localized: "Shortcut change cancelled.")
    }
  }

  public var isError: Bool {
    switch self {
    case .reconnectChanged, .positionChanged, .cancelled: false
    case .alreadyInUse, .needsModifier, .unusableKey, .reservedForQuit: true
    }
  }
}

/// How a saved shortcut is shown. What is saved stays in English ("Cmd+Shift+Space"), so it still reads right after
/// the app's language changes; only a key's name is translated, and only when it is shown.
public enum ShortcutDisplay {
  public static let spaceKeyName = "Space"
  private static let numberedKeyPrefix = "Key "

  /// The saved name of a key that has no character of its own.
  public static func numberedKeyName(_ keyCode: Int) -> String { "\(numberedKeyPrefix)\(keyCode)" }

  public static func localized(_ stored: String) -> String {
    guard let separator = stored.lastIndex(of: "+") else { return stored }
    let modifiers = stored[...separator]
    let key = stored[stored.index(after: separator)...]
    if key == spaceKeyName { return modifiers + String(localized: "Space") }
    if key.hasPrefix(numberedKeyPrefix), let keyCode = Int(key.dropFirst(numberedKeyPrefix.count)) {
      return modifiers + String(localized: "Key \(keyCode)")
    }
    return stored
  }
}
