import Foundation

/// Everything the main window's "Reconnect status" line can say. Typed, so the app decides by what a status means
/// and never by its words, which are translated (`Resources/Localizable.xcstrings`).
public enum MainWindowStatus: Equatable, Sendable {
  // Setting up
  case preparingProxy
  case gettingReady
  case ready
  case setupNeeded
  case proxyNeedsApproval
  case extensionOff
  case extensionApprovalCancelled
  case proxyPermissionDenied
  case setupUnfinished
  case activationFailed
  case notInApplications
  case restartToFinishUpdate
  case stateCheckFailed
  /// What a reconnect request is doing, or why it was refused.
  case reconnect(ReconnectStatusMessage)
  case shortcutInUse
  // Settings
  case opensWithHearthstone
  case automaticOpeningOff
  case automaticOpeningSetupFailed
  case automaticOpeningChangeFailed
  case shownInDock
  case hiddenFromDock
  case dockChangeFailed
  /// A new language was chosen and the restart put off.
  case languageChangesOnNextOpen
  // Uninstalling
  case preparingUninstall
  case uninstalling
  case uninstallNeedsApproval
  case uninstallStartFailed
  case uninstallNeedsInstalledCopy
  case uninstallFailed

  public var text: String {
    switch self {
    case .preparingProxy: String(localized: "Preparing the local proxy…")
    case .gettingReady: String(localized: "Getting ready…")
    case .ready: String(localized: "Ready. Start a Battlegrounds game.")
    case .setupNeeded:
      String(localized: """
        Reconnect needs approval for its network extension and proxy. Choose Set Up Reconnect to begin.
        """)
    case .proxyNeedsApproval:
      String(localized: "Reconnect needs proxy approval. Choose Set Up Reconnect to continue.")
    case .extensionOff:
      String(localized: """
        Reconnect is off. Open Network Extension Settings and turn on HS Reconnect. If the list opens instead, \
        choose By Category, then Network Extensions.
        """)
    case .extensionApprovalCancelled:
      String(localized: "Extension approval was cancelled. Click below, then approve the macOS prompt.")
    case .proxyPermissionDenied:
      String(localized: "Proxy permission was denied. Click below, then choose Allow.")
    case .setupUnfinished: String(localized: "Reconnect setup didn't finish. Click below to try again.")
    case .activationFailed:
      String(localized: """
        macOS couldn’t activate the reconnect extension. Reinstall the latest verified installer. If this \
        continues, report a bug.
        """)
    case .notInApplications: String(localized: "Move HS Reconnect to Applications, then open it again.")
    case .restartToFinishUpdate:
      String(localized: "Restart your Mac to finish updating the reconnect extension.")
    case .stateCheckFailed:
      String(localized: "Reconnect status couldn't be checked. If this keeps happening, restart your Mac.")
    case .reconnect(let message): message.text
    case .shortcutInUse: ShortcutFeedback.alreadyInUse.text
    case .opensWithHearthstone: String(localized: "HS Reconnect will open with Hearthstone.")
    case .automaticOpeningOff: String(localized: "Automatic opening is off.")
    case .automaticOpeningSetupFailed:
      String(localized: "Automatic opening couldn't be set up. Try again in Settings.")
    case .automaticOpeningChangeFailed:
      String(localized: "Automatic opening couldn't be changed. Please try again.")
    case .shownInDock: String(localized: "HS Reconnect is shown in the Dock.")
    case .hiddenFromDock:
      String(localized: "HS Reconnect is hidden from the Dock. Use the menu bar icon to open it.")
    case .dockChangeFailed: String(localized: "Dock visibility couldn't be changed. Please try again.")
    case .languageChangesOnNextOpen:
      String(localized: "The language changes when you open HS Reconnect again.")
    case .preparingUninstall: String(localized: "Preparing to uninstall HS Reconnect…")
    case .uninstalling: String(localized: "Uninstalling HS Reconnect…")
    case .uninstallNeedsApproval:
      String(localized: "Approve removing HS Reconnect in System Settings, then return here.")
    case .uninstallStartFailed:
      String(localized: "HS Reconnect couldn't begin uninstalling. Please try again.")
    case .uninstallNeedsInstalledCopy:
      String(localized: "Open the installed copy from Applications, then try again.")
    case .uninstallFailed: String(localized: "HS Reconnect couldn't be uninstalled. Please try again.")
    }
  }

  public var isError: Bool {
    switch self {
    case .reconnect(let message): message.isError
    case .setupUnfinished, .activationFailed, .notInApplications, .restartToFinishUpdate, .stateCheckFailed,
      .shortcutInUse, .automaticOpeningSetupFailed, .automaticOpeningChangeFailed, .dockChangeFailed,
      .uninstallStartFailed, .uninstallNeedsInstalledCopy, .uninstallFailed:
      true
    case .preparingProxy, .gettingReady, .ready, .setupNeeded, .proxyNeedsApproval, .extensionOff,
      .extensionApprovalCancelled, .proxyPermissionDenied, .opensWithHearthstone, .automaticOpeningOff,
      .shownInDock, .hiddenFromDock, .languageChangesOnNextOpen, .preparingUninstall, .uninstalling,
      .uninstallNeedsApproval:
      false
    }
  }
}
