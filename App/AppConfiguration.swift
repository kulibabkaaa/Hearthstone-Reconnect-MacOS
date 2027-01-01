import Carbon
import Foundation

enum AppConfiguration {
  static let appName = AppIdentity.appName
  static let bundleIdentifier =
    AppIdentity.bundleIdentifier
  static let extensionBundleIdentifier =
    AppIdentity.extensionBundleIdentifier
  static let watcherBundleIdentifier =
    AppIdentity.watcherBundleIdentifier
  static let defaultShortcutKeyCode = UInt32(kVK_ANSI_W)
  static let defaultShortcutDisplay = "Cmd+Shift+W"
  static let defaultLobbyShortcutKeyCode = UInt32(kVK_ANSI_L)
  static let defaultLobbyShortcutDisplay = "Cmd+Shift+L"
  static let openWithHearthstoneByDefault = true
  static let showInDockByDefault = true
  static let supportEmail = "hsreconnect@gmail.com"
}

enum DefaultsKey {
  static let keyCode = "hotkey.keyCode"
  static let modifiers = "hotkey.modifiers"
  static let hotkeyDisplay = "hotkey.display"
  static let openWithHearthstone =
    "openWithHearthstone"
  static let showInDock = "appearance.showInDock"
  static let didConfigureDefaultLoginItem =
    "loginItem.didConfigureDefault"
  static let loginItemRepairInProgress =
    "loginItem.repairInProgress"
  static let hasSeenSystemExtensionApprovalPrompt =
    "systemExtension.hasSeenApprovalPrompt"
  static let systemExtensionApprovalWasDenied =
    "systemExtension.approvalWasDenied"
  static let proxyConfigurationPermissionWasDenied =
    "proxyConfiguration.permissionWasDenied"
  static let lastReconnectAt = "reconnect.lastAt"
  /// Reconnects not reported to analytics yet (see `ReconnectTally`).
  static let reconnectTally = "reconnect.tally"
  static let lobbyEnabled = "lobby.enabled"
  static let lobbyAccessVerified = "lobby.accessVerified"
  static let lobbyOpacity = "lobby.opacity"
  static let lobbyShortcutKeyCode = "lobby.shortcut.keyCode"
  static let lobbyShortcutModifiers = "lobby.shortcut.modifiers"
  static let lobbyShortcutDisplay = "lobby.shortcut.display"
  static let lobbyOriginX = "lobby.layout.originX"
  static let lobbyOriginY = "lobby.layout.originY"
  static let lobbyScale = "lobby.layout.scale"
  static let reconnectButtonEnabled = "reconnectButton.enabled"
  static let reconnectButtonOriginX = "reconnectButton.layout.originX"
  static let reconnectButtonOriginY = "reconnectButton.layout.originY"
  static let reconnectButtonScale = "reconnectButton.layout.scale"
  static let lobbyResumeCapture = "lobby.resume.capture"
  static let whatsNewSeenVersion = "whatsNew.seenVersion"
  /// "Keep HSTracker working": off unless the user turns it on.
  static let trackerRecoveryEnabled = "trackerRecovery.enabled"
  /// The HSTracker build that gets one unconfirmed line per reconnect (see `TrackerRecoveryHealth`).
  static let trackerRecoverySingleShotBuild = "trackerRecovery.singleShotBuild"
  /// A newer HSTracker build that was given time to recover by itself and didn't (see `TrackerRecoveryHealth`).
  static let trackerRecoveryConfirmedBuild = "trackerRecovery.confirmedBuild"
}

func defaultCarbonModifiers() -> UInt32 {
  UInt32(cmdKey) | UInt32(shiftKey)
}
