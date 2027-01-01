import AppKit

/// Settings > General > Language. macOS reads an app's language only when the app starts, so a change needs a restart.
enum LanguageController {
  private static let bundleIdentifier = Bundle.main.bundleIdentifier ?? AppConfiguration.bundleIdentifier

  static var choice: AppLanguage {
    AppLanguage(savedIn: UserDefaults.standard.persistentDomain(forName: bundleIdentifier))
  }

  /// Saves the choice. Returns the language to restart into, or nil when the app is already shown in it.
  static func choose(_ language: AppLanguage) -> AppLanguage? {
    if language == .systemDefault {
      UserDefaults.standard.removeObject(forKey: AppLanguage.defaultsKey)
    } else {
      UserDefaults.standard.set([language.rawValue], forKey: AppLanguage.defaultsKey)
    }
    let mac = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)
    let wanted = language.translation(macLanguages: mac?[AppLanguage.defaultsKey] as? [String] ?? [])
    return wanted.rawValue == Bundle.main.preferredLocalizations.first ? nil : wanted
  }

  /// Closes the app and opens it again. The shell waits until this copy is gone: two copies at once would fight over
  /// the shortcut, the menu bar icon and the overlays. Comes back only when the app stays open.
  static func restart() {
    let reopen = Process()
    reopen.executableURL = URL(fileURLWithPath: "/bin/sh")
    reopen.arguments = [
      "-c",
      #"for _ in $(/usr/bin/seq 100); do /bin/kill -0 "$0" 2>/dev/null || exec /usr/bin/open "$1"; /bin/sleep 0.1; done"#,
      String(ProcessInfo.processInfo.processIdentifier),
      Bundle.main.bundlePath,
    ]
    do { try reopen.run() } catch { return }
    NSApp.terminate(nil)
    // Still here: macOS refuses to quit an app while another of its windows has a sheet open.
    reopen.terminate()
  }
}
