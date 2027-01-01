import AppKit

/// The app menu, the menu bar menu and the uninstall question: the texts that have no window of their own. Built
/// here rather than in `AppDelegate`, so the UI harness can show and capture them in every language.
enum AppMenus {
  /// What the menu items do. Items have no target, so each action reaches the app delegate.
  struct Actions {
    let reconnect: Selector
    let openWindow: Selector
    let checkForUpdates: Selector
    let quit: Selector
  }

  static func makeMainMenu(_ actions: Actions) -> NSMenu {
    let mainMenu = NSMenu()
    let appMenuItem = NSMenuItem()
    mainMenu.addItem(appMenuItem)
    let appMenu = NSMenu()
    appMenu.addItem(
      NSMenuItem(
        title: String(localized: "Check for Updates…"),
        action: actions.checkForUpdates,
        keyEquivalent: ""
      )
    )
    appMenu.addItem(.separator())
    appMenu.addItem(
      NSMenuItem(
        title: String(localized: "Quit HS Reconnect"),
        action: actions.quit,
        keyEquivalent: "q"
      )
    )
    appMenuItem.submenu = appMenu
    return mainMenu
  }

  /// Returns the Reconnect item too, because the app enables and disables it.
  static func makeMenuBarMenu(_ actions: Actions) -> (menu: NSMenu, reconnectItem: NSMenuItem) {
    let menu = NSMenu()
    let reconnectItem = NSMenuItem(
      title: String(localized: "menu.reconnect", defaultValue: "Reconnect"),
      action: actions.reconnect,
      keyEquivalent: ""
    )
    menu.addItem(reconnectItem)
    menu.addItem(
      NSMenuItem(
        title: String(localized: "Open Window"),
        action: actions.openWindow,
        keyEquivalent: ""
      )
    )
    menu.addItem(
      NSMenuItem(
        title: String(localized: "Check for Updates…"),
        action: actions.checkForUpdates,
        keyEquivalent: ""
      )
    )
    menu.addItem(.separator())
    menu.addItem(
      NSMenuItem(
        title: String(localized: "Quit"),
        action: actions.quit,
        keyEquivalent: "q"
      )
    )
    return (menu, reconnectItem)
  }

  /// In the language that was just chosen: whoever picks it may not read the current one. The first button restarts,
  /// the second one waits.
  static func makeLanguageAlert(in language: AppLanguage) -> NSAlert {
    let folder = Bundle.main.path(forResource: language.rawValue, ofType: "lproj")
    let bundle = folder.flatMap(Bundle.init(path:)) ?? .main
    let alert = NSAlert()
    alert.messageText = String(localized: "Restart HS Reconnect to change the language?", bundle: bundle)
    alert.addButton(withTitle: String(localized: "Restart Now", bundle: bundle))
    alert.addButton(withTitle: String(localized: "Later", bundle: bundle))
    return alert
  }

  /// The first button uninstalls, the second one cancels.
  static func makeUninstallAlert() -> NSAlert {
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = String(localized: "Uninstall HS Reconnect?")
    alert.informativeText = String(localized: """
      This removes the app, reconnect extension, settings, and Desktop shortcut. To reinstall or update, run the \
      installer instead. macOS may require a restart after full removal.
      """)
    alert.addButton(withTitle: String(localized: "Uninstall"))
    alert.addButton(withTitle: String(localized: "Cancel"))
    alert.buttons.first?.hasDestructiveAction = true
    return alert
  }
}
