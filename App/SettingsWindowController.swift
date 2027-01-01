import AppKit

private final class SettingsCardView: NSView {
  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    updateAppearance()
  }

  required init?(coder: NSCoder) {
    nil
  }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    updateAppearance()
  }

  private func updateAppearance() {
    layer?.cornerRadius = 10
    layer?.cornerCurve = .continuous
    layer?.borderWidth = 1
    layer?.borderColor =
      NSColor.separatorColor.withAlphaComponent(0.24).cgColor
    layer?.backgroundColor =
      NSColor.controlBackgroundColor.withAlphaComponent(0.36).cgColor
  }
}

final class SettingsWindowController: NSWindowController {
  /// How What's New finds the "Keep HSTracker working" switch, whatever language its label is in.
  static let trackerRecoverySwitchIdentifier =
    NSUserInterfaceItemIdentifier("trackerRecoverySwitch")
  private let onReconnect: () -> Void
  private let onShortcutChanged: (UInt32, UInt32, String) -> Bool
  private let onShortcutRecordingChanged: (Bool) -> Void
  private let onOpenWithHearthstoneChanged:
    (Bool) -> Result<Void, Error>
  private let onShowInDockChanged:
    (Bool, @escaping (Bool) -> Void) -> Void
  private let onOpenSystemSettings: () -> Void
  private let onRetrySystemExtensionApproval: () -> Void
  private let onRetryProxySetup: () -> Void
  private let onBeginReconnectSetup: () -> Void
  private let onUninstall: () -> Void
  private let onLobbyEnabledChanged: (Bool) -> Void
  private let onLobbyOpacityChanged: (Double) -> Void
  private let onLobbyShortcutChanged:
    (UInt32, UInt32, String) -> Bool
  private let onResetLobby: () -> Void
  private let onRetryLobbySetup: () -> Void
  private let onReconnectButtonEnabledChanged: (Bool) -> Void
  private let onTrackerRecoveryEnabledChanged: (Bool) -> Void
  private let onReportBug: () -> Void
  private let onCheckForUpdates: () -> Void
  private let automaticUpdateChecksEnabled: () -> Bool
  private let onAutomaticUpdateChecksChanged: (Bool) -> Void
  private let language: () -> AppLanguage
  /// Hands back whether the new language waits for a restart.
  private let onLanguageChanged: (AppLanguage, @escaping (Bool) -> Void) -> Void

  private var reconnectIsEnabled = false
  private var statusIsError = false
  private var reconnectSetupAction: ReconnectSetupAction = .none
  private var mainPageView: NSView!
  private var settingsPageView: NSView!
  private var mainContentStack: NSStackView!
  private var resizeScheduled = false
  private weak var mainSettingsButton: NSButton?
  private weak var settingsBackButton: NSButton?
  private var resetLobbyFeedbackWorkItem: DispatchWorkItem?
  private var reconnectShortcutFeedbackWorkItem: DispatchWorkItem?
  private var lobbyShortcutFeedbackWorkItem: DispatchWorkItem?
  /// What the two status lines say once any short shortcut feedback over them is gone.
  private var reconnectStatus = MainWindowStatus.preparingProxy
  private var lobbyStatus = LobbyStatus.waitingForHearthstone

  private let statusLabel = NSTextField(
    wrappingLabelWithString: MainWindowStatus.preparingProxy.text
  )
  private let statusTitleLabel = NSTextField(
    labelWithString: String(localized: "Reconnect status")
  )
  private let settingsStatusLabel = NSTextField(
    wrappingLabelWithString: ""
  )
  private let statusIndicator = NSImageView()
  private let shortcutButton = RecorderButton(
    title: "",
    target: nil,
    action: nil
  )
  private let openWithHearthstoneCheckbox = NSButton(
    checkboxWithTitle: String(localized: "Open HS Reconnect with Hearthstone"),
    target: nil,
    action: nil
  )
  private let showInDockCheckbox = NSButton(
    checkboxWithTitle: String(localized: "Show HS Reconnect in Dock"),
    target: nil,
    action: nil
  )
  private let languageMenu = NSPopUpButton()
  private let reconnectButton = HoverButton(
    title: String(localized: "Reconnect Now"),
    target: nil,
    action: nil
  )
  /// Hidden, without a title, until `setReconnectSetupAction` has something to offer.
  private let systemExtensionSettingsButton = HoverButton(
    title: "",
    target: nil,
    action: nil
  )
  private let uninstallButton = HoverButton(
    title: String(localized: "Uninstall HS Reconnect…"),
    target: nil,
    action: nil
  )
  private let lobbySwitch = NSSwitch()
  private let reconnectOverlaySwitch = NSSwitch()
  private let trackerRecoverySwitch = NSSwitch()
  /// How the last reconnect went for HSTracker; hidden while the option is off.
  private let trackerRecoveryStatusLabel = NSTextField(
    wrappingLabelWithString: ""
  )
  private let lobbyShortcutButton = RecorderButton(
    title: "",
    target: nil,
    action: nil
  )
  private let opacitySlider = NSSlider(
    value: 100,
    minValue: 10,
    maxValue: 100,
    target: nil,
    action: nil
  )
  private let opacityLabel = NSTextField(labelWithString: "100%")
  private let lobbyStatusLabel = NSTextField(
    wrappingLabelWithString: LobbyStatus.waitingForHearthstone.text
  )
  private let resetLobbyButton = HoverButton(
    title: String(localized: "Reset Layout"),
    target: nil,
    action: nil
  )
  private let retryLobbySetupButton = HoverButton(
    title: String(localized: "Retry Setup"),
    target: nil,
    action: nil
  )
  private let checkForUpdatesButton = HoverButton(
    title: String(localized: "Check for Updates…"),
    target: nil,
    action: nil
  )
  private let reportBugButton = HoverButton(
    title: String(localized: "Report a Bug…"),
    target: nil,
    action: nil
  )
  private let automaticUpdateChecksCheckbox = NSButton(
    checkboxWithTitle: String(localized: "Automatically check for updates"),
    target: nil,
    action: nil
  )

  init(
    onReconnect: @escaping () -> Void,
    onShortcutChanged:
      @escaping (UInt32, UInt32, String) -> Bool,
    onShortcutRecordingChanged: @escaping (Bool) -> Void,
    onOpenWithHearthstoneChanged:
      @escaping (Bool) -> Result<Void, Error>,
    onShowInDockChanged:
      @escaping (Bool, @escaping (Bool) -> Void) -> Void,
    onOpenSystemSettings: @escaping () -> Void,
    onRetrySystemExtensionApproval: @escaping () -> Void,
    onRetryProxySetup: @escaping () -> Void,
    onBeginReconnectSetup: @escaping () -> Void,
    onUninstall: @escaping () -> Void,
    onLobbyEnabledChanged: @escaping (Bool) -> Void,
    onLobbyOpacityChanged: @escaping (Double) -> Void,
    onLobbyShortcutChanged:
      @escaping (UInt32, UInt32, String) -> Bool,
    onResetLobby: @escaping () -> Void,
    onRetryLobbySetup: @escaping () -> Void,
    onReconnectButtonEnabledChanged: @escaping (Bool) -> Void = { _ in },
    onTrackerRecoveryEnabledChanged: @escaping (Bool) -> Void = { _ in },
    onReportBug: @escaping () -> Void,
    onCheckForUpdates: @escaping () -> Void,
    automaticUpdateChecksEnabled: @escaping () -> Bool,
    onAutomaticUpdateChecksChanged: @escaping (Bool) -> Void,
    language: @escaping () -> AppLanguage = { .systemDefault },
    onLanguageChanged: @escaping (AppLanguage, @escaping (Bool) -> Void) -> Void = { _, done in done(false) }
  ) {
    self.onReconnect = onReconnect
    self.onShortcutChanged = onShortcutChanged
    self.onShortcutRecordingChanged =
      onShortcutRecordingChanged
    self.onOpenWithHearthstoneChanged =
      onOpenWithHearthstoneChanged
    self.onShowInDockChanged = onShowInDockChanged
    self.onOpenSystemSettings = onOpenSystemSettings
    self.onRetrySystemExtensionApproval =
      onRetrySystemExtensionApproval
    self.onRetryProxySetup = onRetryProxySetup
    self.onBeginReconnectSetup = onBeginReconnectSetup
    self.onUninstall = onUninstall
    self.onLobbyEnabledChanged = onLobbyEnabledChanged
    self.onLobbyOpacityChanged = onLobbyOpacityChanged
    self.onLobbyShortcutChanged = onLobbyShortcutChanged
    self.onResetLobby = onResetLobby
    self.onRetryLobbySetup = onRetryLobbySetup
    self.onReconnectButtonEnabledChanged =
      onReconnectButtonEnabledChanged
    self.onTrackerRecoveryEnabledChanged =
      onTrackerRecoveryEnabledChanged
    self.onReportBug = onReportBug
    self.onCheckForUpdates = onCheckForUpdates
    self.automaticUpdateChecksEnabled =
      automaticUpdateChecksEnabled
    self.onAutomaticUpdateChecksChanged =
      onAutomaticUpdateChecksChanged
    self.language = language
    self.onLanguageChanged = onLanguageChanged

    let window = NSWindow(
      contentRect: NSRect(
        x: 0,
        y: 0,
        width: 440,
        height: 485
      ),
      styleMask: [.titled, .closable, .miniaturizable],
      backing: .buffered,
      defer: false
    )
    window.title = AppConfiguration.appName
    window.center()
    window.isReleasedWhenClosed = false

    super.init(window: window)
    configureControls()
    buildInterface()
    refresh()
    showMainPage()
  }

  required init?(coder: NSCoder) {
    nil
  }

  override func showWindow(_ sender: Any?) {
    showMainPage()
    super.showWindow(sender)
  }

  func refresh() {
    shortcutButton.title = ShortcutDisplay.localized(
      UserDefaults.standard.string(
        forKey: DefaultsKey.hotkeyDisplay
      ) ?? AppConfiguration.defaultShortcutDisplay
    )
    openWithHearthstoneCheckbox.state =
      UserDefaults.standard.bool(
        forKey: DefaultsKey.openWithHearthstone
      ) ? .on : .off
    showInDockCheckbox.state =
      UserDefaults.standard.bool(
        forKey: DefaultsKey.showInDock
      ) ? .on : .off
    lobbySwitch.state =
      UserDefaults.standard.bool(
        forKey: DefaultsKey.lobbyEnabled
      ) ? .on : .off
    reconnectOverlaySwitch.state =
      UserDefaults.standard.bool(
        forKey: DefaultsKey.reconnectButtonEnabled
      ) ? .on : .off
    trackerRecoverySwitch.state =
      UserDefaults.standard.bool(
        forKey: DefaultsKey.trackerRecoveryEnabled
      ) ? .on : .off
    lobbyShortcutButton.title = ShortcutDisplay.localized(
      UserDefaults.standard.string(
        forKey: DefaultsKey.lobbyShortcutDisplay
      ) ?? AppConfiguration.defaultLobbyShortcutDisplay
    )
    let opacity = UserDefaults.standard.double(
      forKey: DefaultsKey.lobbyOpacity
    )
    opacitySlider.doubleValue = opacity == 0 ? 100 : opacity
    opacityLabel.stringValue =
      "\(Int(opacitySlider.doubleValue.rounded()))%"
    automaticUpdateChecksCheckbox.state =
      automaticUpdateChecksEnabled() ? .on : .off
    languageMenu.selectItem(
      at: languageMenu.indexOfItem(withRepresentedObject: language().rawValue)
    )
  }

  func setStatus(_ status: MainWindowStatus) {
    reconnectShortcutFeedbackWorkItem?.cancel()
    reconnectShortcutFeedbackWorkItem = nil
    reconnectStatus = status
    applyReconnectStatus(status.text, isError: status.isError)
    scheduleMainWindowResize()
  }

  private func applyReconnectStatus(
    _ message: String,
    isError: Bool
  ) {
    statusIsError = isError
    statusLabel.stringValue = message
    statusLabel.textColor =
      isError ? .systemRed : .secondaryLabelColor
    statusLabel.toolTip = message
    updateStatusIndicator()

    NSAccessibility.post(
      element: statusLabel,
      notification: .valueChanged
    )
  }

  /// Changes the status only if it is still `expected`. Shortcut feedback showing over it stays until its own time
  /// is up; the new status appears after it.
  func setStatus(
    _ status: MainWindowStatus,
    ifCurrent expected: MainWindowStatus
  ) {
    guard reconnectStatus == expected else { return }
    if reconnectShortcutFeedbackWorkItem == nil {
      setStatus(status)
    } else {
      reconnectStatus = status
    }
  }

  func setReconnectEnabled(_ enabled: Bool) {
    reconnectIsEnabled = enabled
    reconnectButton.isEnabled = enabled
    updateStatusIndicator()
  }

  func setLobbyStatus(_ status: LobbyStatus) {
    lobbyShortcutFeedbackWorkItem?.cancel()
    lobbyShortcutFeedbackWorkItem = nil
    lobbyStatus = status
    applyLobbyStatus(status.text, canRetry: status.canRetry)
    scheduleMainWindowResize()
  }

  /// The line under "Keep HSTracker working": how the last reconnect went, or why nothing will happen.
  func setTrackerRecoveryStatus(_ status: TrackerRecoveryStatus) {
    let text = status.text ?? ""
    guard trackerRecoveryStatusLabel.stringValue != text
      || trackerRecoveryStatusLabel.isHidden != text.isEmpty
    else { return }
    trackerRecoveryStatusLabel.stringValue = text
    trackerRecoveryStatusLabel.textColor =
      status.isProblem ? .systemOrange : .secondaryLabelColor
    trackerRecoveryStatusLabel.isHidden = text.isEmpty
    scheduleMainWindowResize()
    if !text.isEmpty {
      NSAccessibility.post(
        element: trackerRecoveryStatusLabel,
        notification: .valueChanged
      )
    }
  }

  private func applyLobbyStatus(
    _ message: String,
    canRetry: Bool
  ) {
    lobbyStatusLabel.stringValue = message
    lobbyStatusLabel.toolTip = message
    retryLobbySetupButton.isHidden = !canRetry
    NSAccessibility.post(
      element: lobbyStatusLabel,
      notification: .valueChanged
    )
  }

  func setReconnectSetupAction(
    _ action: ReconnectSetupAction
  ) {
    reconnectSetupAction = action
    systemExtensionSettingsButton.isHidden = action == .none
    let title: String
    let accessibilityLabel: String
    switch action {
    case .none:
      title = ""
      accessibilityLabel = ""
    case .beginReconnectSetup:
      title = String(localized: "Set Up Reconnect")
      accessibilityLabel =
        String(localized: "Start reconnect extension and proxy approval")
    case .openSystemExtensionSettings:
      title = String(localized: "Open Network Extension Settings")
      accessibilityLabel =
        String(localized: "Open Network Extensions to enable HS Reconnect")
    case .retrySystemExtensionApproval:
      title = String(localized: "Try Extension Approval Again")
      accessibilityLabel =
        String(localized: "Try reconnect extension approval again")
    case .retryProxyConfiguration:
      title = String(localized: "Allow Proxy Configuration")
      accessibilityLabel =
        String(localized: "Allow the reconnect proxy configuration")
    case .retryProxySetup:
      title = String(localized: "Try Again")
      accessibilityLabel = String(localized: "Try reconnect setup again")
    }
    systemExtensionSettingsButton.attributedTitle =
      NSAttributedString(
        string: title,
        attributes: [
          .foregroundColor: NSColor.white,
          .font: NSFont.systemFont(
            ofSize: NSFont.systemFontSize,
            weight: .medium
          ),
        ]
      )
    systemExtensionSettingsButton.setAccessibilityLabel(
      accessibilityLabel
    )
    updateStatusIndicator()
    scheduleMainWindowResize()
  }

  func setUninstalling(_ uninstalling: Bool) {
    uninstallButton.title =
      uninstalling
      ? String(localized: "Uninstalling…")
      : String(localized: "Uninstall HS Reconnect…")
    uninstallButton.isEnabled = !uninstalling
    shortcutButton.isEnabled = !uninstalling
    openWithHearthstoneCheckbox.isEnabled = !uninstalling
    showInDockCheckbox.isEnabled = !uninstalling
    languageMenu.isEnabled = !uninstalling
    reconnectButton.isEnabled =
      !uninstalling && reconnectIsEnabled
    systemExtensionSettingsButton.isEnabled = !uninstalling
    lobbySwitch.isEnabled = !uninstalling
    reconnectOverlaySwitch.isEnabled = !uninstalling
    lobbyShortcutButton.isEnabled = !uninstalling
    opacitySlider.isEnabled = !uninstalling
    resetLobbyButton.isEnabled = !uninstalling
    retryLobbySetupButton.isEnabled = !uninstalling
    reportBugButton.isEnabled = !uninstalling
    checkForUpdatesButton.isEnabled = !uninstalling
    automaticUpdateChecksCheckbox.isEnabled = !uninstalling
  }

  private func configureControls() {
    shortcutButton.bezelStyle = .rounded
    shortcutButton.setAccessibilityLabel(
      String(localized: "Change reconnect shortcut")
    )
    shortcutButton.onRecordingStateChanged = {
      [weak self] isRecording in
      self?.onShortcutRecordingChanged(isRecording)
    }
    shortcutButton.onValidationMessage = {
      [weak self] feedback in
      self?.showTemporaryReconnectShortcutStatus(feedback)
    }
    shortcutButton.onRecord = {
      [weak self] keyCode, modifiers, display in
      guard let self else { return false }
      let changed = self.onShortcutChanged(
        keyCode,
        modifiers,
        display
      )
      self.showTemporaryReconnectShortcutStatus(
        changed
          ? .reconnectChanged(display: display)
          : .alreadyInUse
      )
      return changed
    }

    reconnectButton.target = self
    reconnectButton.action = #selector(reconnectNow)
    reconnectButton.bezelStyle = .rounded
    reconnectButton.controlSize = .regular
    reconnectButton.keyEquivalent = "\r"
    reconnectButton.bezelColor = .controlAccentColor
    reconnectButton.contentTintColor = .white
    reconnectButton.attributedTitle = NSAttributedString(
      string: String(localized: "Reconnect Now"),
      attributes: [
        .foregroundColor: NSColor.white,
        .font: NSFont.systemFont(
          ofSize: NSFont.systemFontSize,
          weight: .medium
        ),
      ]
    )
    reconnectButton.setAccessibilityLabel(
      String(localized: "Reconnect now")
    )

    systemExtensionSettingsButton.target = self
    systemExtensionSettingsButton.action =
      #selector(performReconnectSetupAction)
    systemExtensionSettingsButton.bezelStyle = .rounded
    systemExtensionSettingsButton.bezelColor = .controlAccentColor
    systemExtensionSettingsButton.contentTintColor = .white
    systemExtensionSettingsButton.isHidden = true

    lobbySwitch.target = self
    lobbySwitch.action = #selector(lobbyEnabledChanged)
    lobbySwitch.setAccessibilityLabel(
      String(localized: "Show lobby info")
    )
    reconnectOverlaySwitch.target = self
    reconnectOverlaySwitch.action =
      #selector(reconnectOverlayEnabledChanged)
    reconnectOverlaySwitch.setAccessibilityLabel(
      String(localized: "Show Reconnect button over Hearthstone")
    )

    trackerRecoverySwitch.target = self
    trackerRecoverySwitch.action =
      #selector(trackerRecoveryEnabledChanged)
    trackerRecoverySwitch.identifier =
      Self.trackerRecoverySwitchIdentifier
    trackerRecoverySwitch.setAccessibilityLabel(
      String(localized: "Keep HSTracker working after a reconnect")
    )
    trackerRecoveryStatusLabel.font = .systemFont(
      ofSize: NSFont.smallSystemFontSize
    )
    trackerRecoveryStatusLabel.textColor = .secondaryLabelColor
    trackerRecoveryStatusLabel.isSelectable = false
    trackerRecoveryStatusLabel.isHidden = true
    trackerRecoveryStatusLabel.setAccessibilityLabel(
      String(localized: "HSTracker recovery status")
    )

    lobbyShortcutButton.bezelStyle = .rounded
    lobbyShortcutButton.setAccessibilityLabel(
      String(localized: "Change overlay positioning shortcut")
    )
    lobbyShortcutButton.toolTip = String(localized:
      "Moves and resizes lobby info and the Reconnect button over Hearthstone."
    )
    lobbyShortcutButton.onRecordingStateChanged = {
      [weak self] recording in
      self?.onShortcutRecordingChanged(recording)
    }
    lobbyShortcutButton.onValidationMessage = {
      [weak self] feedback in
      self?.showTemporaryLobbyLine(feedback.text)
    }
    lobbyShortcutButton.onRecord = {
      [weak self] key, modifiers, display in
      guard let self else { return false }
      let changed = self.onLobbyShortcutChanged(
        key,
        modifiers,
        display
      )
      let feedback: ShortcutFeedback =
        changed ? .positionChanged(display: display) : .alreadyInUse
      self.showTemporaryLobbyLine(feedback.text)
      return changed
    }

    opacitySlider.target = self
    opacitySlider.action = #selector(opacityChanged)
    opacitySlider.setAccessibilityLabel(
      String(localized: "Overlay opacity")
    )
    opacitySlider.toolTip = String(localized:
      "Applies to lobby info and the Reconnect button over Hearthstone."
    )
    resetLobbyButton.target = self
    resetLobbyButton.action = #selector(resetLobby)
    resetLobbyButton.setAccessibilityLabel(
      String(localized: "Reset overlay layout")
    )
    resetLobbyButton.toolTip = String(localized:
      "Puts lobby info and the Reconnect button back in their default spots."
    )
    retryLobbySetupButton.target = self
    retryLobbySetupButton.action =
      #selector(retryLobbySetup)
    retryLobbySetupButton.isHidden = true

    reportBugButton.target = self
    reportBugButton.action = #selector(reportBug)
    reportBugButton.image = NSImage(
      systemSymbolName: "ladybug",
      accessibilityDescription: nil
    )
    reportBugButton.imagePosition = .imageLeading

    openWithHearthstoneCheckbox.target = self
    openWithHearthstoneCheckbox.action =
      #selector(openWithHearthstoneChanged)
    showInDockCheckbox.target = self
    showInDockCheckbox.action =
      #selector(showInDockChanged)
    languageMenu.addItem(withTitle: String(localized: "System Default"))
    languageMenu.lastItem?.representedObject = AppLanguage.systemDefault.rawValue
    languageMenu.menu?.addItem(.separator())
    for language in AppLanguage.translations {
      languageMenu.addItem(withTitle: language.ownName ?? language.rawValue)
      languageMenu.lastItem?.representedObject = language.rawValue
    }
    languageMenu.target = self
    languageMenu.action = #selector(languageChanged)
    languageMenu.setAccessibilityLabel(String(localized: "Language"))

    checkForUpdatesButton.target = self
    checkForUpdatesButton.action = #selector(checkForUpdates)
    automaticUpdateChecksCheckbox.target = self
    automaticUpdateChecksCheckbox.action =
      #selector(automaticUpdateChecksChanged)

    uninstallButton.target = self
    uninstallButton.action = #selector(uninstall)
    uninstallButton.bezelStyle = .rounded
    uninstallButton.contentTintColor = .systemRed
    uninstallButton.hasDestructiveAction = true
    uninstallButton.setAccessibilityLabel(
      String(localized: "Uninstall HS Reconnect")
    )

    statusIndicator.image = NSImage(
      systemSymbolName: "circle.fill",
      accessibilityDescription: String(localized: "Reconnect status")
    )
    statusIndicator.symbolConfiguration =
      NSImage.SymbolConfiguration(
        pointSize: 12,
        weight: .medium
      )
    statusIndicator.setContentHuggingPriority(
      .required,
      for: .horizontal
    )

    statusLabel.textColor = .secondaryLabelColor
    statusLabel.maximumNumberOfLines = 0
    statusLabel.setAccessibilityLabel(
      String(localized: "Reconnect status")
    )
    statusLabel.setContentCompressionResistancePriority(
      .defaultLow,
      for: .horizontal
    )
    statusTitleLabel.font = .systemFont(
      ofSize: 14,
      weight: .semibold
    )
    settingsStatusLabel.textColor = .secondaryLabelColor
    settingsStatusLabel.maximumNumberOfLines = 2
    settingsStatusLabel.setAccessibilityLabel(
      String(localized: "Status")
    )
    settingsStatusLabel.isHidden = true

    lobbyStatusLabel.textColor = .secondaryLabelColor
    lobbyStatusLabel.maximumNumberOfLines = 0
    lobbyStatusLabel.setContentCompressionResistancePriority(
      .defaultLow,
      for: .horizontal
    )
  }

  private func buildInterface() {
    guard let contentView = window?.contentView else {
      return
    }

    mainPageView = makeMainPage()
    settingsPageView = makeSettingsPage()

    for page in [mainPageView, settingsPageView] {
      guard let page else { continue }
      page.translatesAutoresizingMaskIntoConstraints = false
      contentView.addSubview(page)
      NSLayoutConstraint.activate([
        page.leadingAnchor.constraint(
          equalTo: contentView.leadingAnchor
        ),
        page.trailingAnchor.constraint(
          equalTo: contentView.trailingAnchor
        ),
        page.topAnchor.constraint(
          equalTo: contentView.topAnchor
        ),
        page.bottomAnchor.constraint(
          equalTo: contentView.bottomAnchor
        ),
      ])
    }
  }

  private func makeMainPage() -> NSView {
    let page = NSView()

    let icon = NSImageView(image: NSApp.applicationIconImage)
    icon.imageScaling = .scaleProportionallyUpOrDown
    icon.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      icon.widthAnchor.constraint(equalToConstant: 42),
      icon.heightAnchor.constraint(equalToConstant: 42),
    ])

    let title = makeLabel(
      AppConfiguration.appName,
      size: 21,
      weight: .semibold
    )
    let subtitle = NSTextField(
      labelWithString: String(localized:
        "Command Center for Hearthstone Battlegrounds"
      )
    )
    subtitle.textColor = .secondaryLabelColor
    subtitle.font = .systemFont(ofSize: 13)
    let titleStack = makeVerticalStack(
      [title, subtitle],
      spacing: 2
    )
    let headerRow = makeHorizontalRow(
      [icon, titleStack],
      spacing: 12
    )

    let statusTitleRow = makeHorizontalRow(
      [
        statusTitleLabel,
        statusIndicator,
      ],
      spacing: 8
    )
    let statusTextStack = makeVerticalStack(
      [
        statusTitleRow,
        statusLabel,
        systemExtensionSettingsButton,
      ],
      spacing: 6
    )
    constrainFullWidth(
      [statusLabel, systemExtensionSettingsButton],
      in: statusTextStack
    )
    let statusCard = makeCard(containing: statusTextStack)

    let reconnectTitle = makeLabel(
      String(localized: "card.reconnect", defaultValue: "Reconnect"),
      size: 16,
      weight: .semibold
    )
    let reconnectHeader = makeHorizontalRow(
      [
        reconnectTitle,
        flexibleSpacer(),
        shortcutButton,
      ],
      spacing: 10
    )
    let reconnectDescription = NSTextField(
      labelWithString: String(localized:
        "Restart the current Battlegrounds connection."
      )
    )
    reconnectDescription.textColor = .secondaryLabelColor

    // For people who run HSTracker next to the game: what the option does and what it can't, in the window
    // itself, because it writes to a file that isn't ours.
    let trackerRecoveryLabel = NSTextField(
      labelWithString: String(localized: "Keep HSTracker working")
    )
    let trackerRecoveryRow = makeHorizontalRow(
      [
        trackerRecoveryLabel,
        flexibleSpacer(),
        trackerRecoverySwitch,
      ],
      spacing: 12
    )
    let trackerRecoveryDetail = NSTextField(
      wrappingLabelWithString: String(localized: """
        Brings HSTracker's panels and Bob's Buddy back after a reconnect by adding one line to Hearthstone's \
        loading log. Opponent boards from before the reconnect stay lost.
        """)
    )
    trackerRecoveryDetail.font = .systemFont(
      ofSize: NSFont.smallSystemFontSize
    )
    trackerRecoveryDetail.textColor = .secondaryLabelColor
    trackerRecoveryDetail.isSelectable = false
    let reconnectDivider = makeDivider()
    let reconnectStack = makeVerticalStack(
      [
        reconnectHeader,
        reconnectDescription,
        reconnectButton,
        reconnectDivider,
        trackerRecoveryRow,
        trackerRecoveryDetail,
        trackerRecoveryStatusLabel,
      ],
      spacing: 9
    )
    reconnectStack.setCustomSpacing(11, after: reconnectButton)
    reconnectStack.setCustomSpacing(4, after: trackerRecoveryRow)
    reconnectStack.setCustomSpacing(4, after: trackerRecoveryDetail)
    constrainFullWidth(
      [reconnectHeader, reconnectButton, reconnectDivider,
        trackerRecoveryRow, trackerRecoveryDetail,
        trackerRecoveryStatusLabel],
      in: reconnectStack
    )
    let reconnectCard = makeCard(
      containing: reconnectStack
    )

    // Everything that floats over Hearthstone: one switch per overlay, then the controls they share.
    let overlaysTitle = makeLabel(
      String(localized: "Overlays"),
      size: 16,
      weight: .semibold
    )
    let lobbyLabel = NSTextField(
      labelWithString: String(localized: "Lobby info")
    )
    let lobbyRow = makeHorizontalRow(
      [lobbyLabel, flexibleSpacer(), lobbySwitch],
      spacing: 12
    )
    let lobbyStatusRow = makeHorizontalRow(
      [lobbyStatusLabel, flexibleSpacer(), retryLobbySetupButton],
      spacing: 12
    )
    // Indented so the status reads as part of the lobby info row above it.
    lobbyStatusRow.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 0, right: 0)
    let reconnectOverlayLabel = NSTextField(
      labelWithString: String(localized: "Reconnect button")
    )
    let reconnectOverlayRow = makeHorizontalRow(
      [
        reconnectOverlayLabel,
        flexibleSpacer(),
        reconnectOverlaySwitch,
      ],
      spacing: 12
    )
    let lobbyShortcutLabel = NSTextField(
      labelWithString: String(localized: "Position shortcut")
    )
    let lobbyShortcutRow = makeHorizontalRow(
      [
        lobbyShortcutLabel,
        flexibleSpacer(),
        lobbyShortcutButton,
      ],
      spacing: 12
    )

    let opacityText = NSTextField(
      labelWithString: String(localized: "Opacity")
    )
    opacitySlider.translatesAutoresizingMaskIntoConstraints =
      false
    opacitySlider.widthAnchor.constraint(
      equalToConstant: 150
    ).isActive = true
    opacityLabel.alignment = .right
    opacityLabel.translatesAutoresizingMaskIntoConstraints =
      false
    opacityLabel.widthAnchor.constraint(
      equalToConstant: 46
    ).isActive = true
    let opacityRow = makeHorizontalRow(
      [
        opacityText,
        flexibleSpacer(),
        opacitySlider,
        opacityLabel,
      ],
      spacing: 10
    )

    let lobbyDivider = makeDivider()
    let lobbyStack = makeVerticalStack(
      [
        overlaysTitle,
        lobbyRow,
        lobbyStatusRow,
        reconnectOverlayRow,
        lobbyDivider,
        lobbyShortcutRow,
        opacityRow,
        resetLobbyButton,
      ],
      spacing: 9
    )
    constrainFullWidth(
      [lobbyRow, lobbyStatusRow, reconnectOverlayRow,
        lobbyDivider, lobbyShortcutRow, opacityRow],
      in: lobbyStack
    )
    let lobbyCard = makeCard(containing: lobbyStack)

    let settingsButton = HoverButton(
      title: String(localized: "Settings…"),
      target: self,
      action: #selector(showSettings)
    )
    settingsButton.image = NSImage(
      systemSymbolName: "gearshape",
      accessibilityDescription: nil
    )
    settingsButton.imagePosition = .imageLeading
    settingsButton.setAccessibilityLabel(
      String(localized: "Open settings")
    )
    mainSettingsButton = settingsButton
    let footerRow = makeHorizontalRow(
      [
        settingsButton,
        flexibleSpacer(),
        reportBugButton,
      ],
      spacing: 12
    )

    let footerDivider = makeDivider()
    let stack = makeVerticalStack(
      [
        headerRow,
        statusCard,
        reconnectCard,
        lobbyCard,
        footerDivider,
        footerRow,
      ],
      spacing: 10
    )
    mainContentStack = stack
    stack.translatesAutoresizingMaskIntoConstraints = false
    page.addSubview(stack)

    constrainFullWidth(
      [
        headerRow,
        statusCard,
        reconnectCard,
        lobbyCard,
        footerDivider,
        footerRow,
      ],
      in: stack
    )
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(
        equalTo: page.leadingAnchor,
        constant: 18
      ),
      stack.trailingAnchor.constraint(
        equalTo: page.trailingAnchor,
        constant: -18
      ),
      stack.topAnchor.constraint(
        equalTo: page.topAnchor,
        constant: 16
      ),
      stack.bottomAnchor.constraint(
        lessThanOrEqualTo: page.bottomAnchor,
        constant: -16
      ),
    ])
    return page
  }

  private func makeSettingsPage() -> NSView {
    let page = NSView()

    let backButton = HoverButton(
      title: String(localized: "Back"),
      target: self,
      action: #selector(showMain)
    )
    backButton.image = NSImage(
      systemSymbolName: "chevron.left",
      accessibilityDescription: nil
    )
    backButton.imagePosition = .imageLeading
    backButton.bezelStyle = .rounded
    backButton.setAccessibilityLabel(
      String(localized: "Back to main view")
    )
    settingsBackButton = backButton

    let headerRow = makeHorizontalRow(
      [backButton, flexibleSpacer()],
      spacing: 12
    )

    let generalTitle = makeLabel(
      String(localized: "General"),
      size: 17,
      weight: .semibold
    )
    // The globe says "language" to someone who can't read the label.
    let globe = NSImageView()
    globe.image = NSImage(systemSymbolName: "globe", accessibilityDescription: nil)
    globe.contentTintColor = .secondaryLabelColor
    let languageRow = makeHorizontalRow(
      [
        globe,
        NSTextField(labelWithString: String(localized: "Language")),
        flexibleSpacer(),
        languageMenu,
      ],
      spacing: 6
    )
    let generalContent = makeVerticalStack(
      [
        openWithHearthstoneCheckbox,
        showInDockCheckbox,
        languageRow,
      ],
      spacing: 10
    )
    constrainFullWidth([languageRow], in: generalContent)
    let generalCard = makeCard(containing: generalContent)

    let updatesTitle = makeLabel(
      String(localized: "Updates"),
      size: 17,
      weight: .semibold
    )
    let updateActionRow = makeHorizontalRow(
      [
        automaticUpdateChecksCheckbox,
        flexibleSpacer(),
        checkForUpdatesButton,
      ],
      spacing: 12
    )
    let updatesCard = makeCard(containing: updateActionRow)

    let uninstallTitle = makeLabel(
      String(localized: "Remove HS Reconnect"),
      size: 17,
      weight: .semibold
    )
    let uninstallDescription = NSTextField(
      wrappingLabelWithString: String(localized: """
        Completely remove the app, reconnect extension, and saved settings. macOS may require a restart.
        """)
    )
    uninstallDescription.textColor = .secondaryLabelColor
    uninstallDescription.maximumNumberOfLines = 2
    let uninstallContent = makeVerticalStack(
      [
        uninstallDescription,
        uninstallButton,
      ],
      spacing: 10
    )
    let uninstallCard = makeCard(
      containing: uninstallContent
    )

    let version = Bundle.main.object(
      forInfoDictionaryKey:
        "CFBundleShortVersionString"
    ) as? String ?? "1.3.0"
    let versionLabel = NSTextField(
      labelWithString: "\(AppConfiguration.appName) \(version)"
    )
    versionLabel.textColor = .tertiaryLabelColor
    versionLabel.alignment = .center

    let generalDivider = makeDivider()
    let updatesDivider = makeDivider()
    let uninstallDivider = makeDivider()
    let settingsSpacer = flexibleVerticalSpacer()
    let stack = makeVerticalStack(
      [
        headerRow,
        generalTitle,
        generalCard,
        generalDivider,
        updatesTitle,
        updatesCard,
        updatesDivider,
        uninstallTitle,
        uninstallCard,
        settingsSpacer,
        uninstallDivider,
        settingsStatusLabel,
        versionLabel,
      ],
      spacing: 10
    )
    stack.translatesAutoresizingMaskIntoConstraints = false
    page.addSubview(stack)

    constrainFullWidth(
      [
        headerRow,
        generalTitle,
        generalCard,
        generalDivider,
        updatesTitle,
        updatesCard,
        updatesDivider,
        uninstallTitle,
        uninstallCard,
        uninstallDivider,
        settingsStatusLabel,
        versionLabel,
      ],
      in: stack
    )
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(
        equalTo: page.leadingAnchor,
        constant: 18
      ),
      stack.trailingAnchor.constraint(
        equalTo: page.trailingAnchor,
        constant: -18
      ),
      stack.topAnchor.constraint(
        equalTo: page.topAnchor,
        constant: 16
      ),
      stack.bottomAnchor.constraint(
        equalTo: page.bottomAnchor,
        constant: -16
      ),
    ])
    return page
  }

  private func makeCard(containing content: NSView)
    -> NSView
  {
    let card = SettingsCardView()
    content.translatesAutoresizingMaskIntoConstraints = false
    card.addSubview(content)
    NSLayoutConstraint.activate([
      content.leadingAnchor.constraint(
        equalTo: card.leadingAnchor,
        constant: 12
      ),
      content.trailingAnchor.constraint(
        equalTo: card.trailingAnchor,
        constant: -12
      ),
      content.topAnchor.constraint(
        equalTo: card.topAnchor,
        constant: 11
      ),
      content.bottomAnchor.constraint(
        equalTo: card.bottomAnchor,
        constant: -11
      ),
    ])
    return card
  }

  private func makeLabel(
    _ text: String,
    size: CGFloat,
    weight: NSFont.Weight
  ) -> NSTextField {
    let label = NSTextField(labelWithString: text)
    label.font = .systemFont(
      ofSize: size,
      weight: weight
    )
    return label
  }

  private func makeVerticalStack(
    _ views: [NSView],
    spacing: CGFloat
  ) -> NSStackView {
    let stack = NSStackView(views: views)
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = spacing
    return stack
  }

  private func makeHorizontalRow(
    _ views: [NSView],
    spacing: CGFloat
  ) -> NSStackView {
    let row = NSStackView(views: views)
    row.orientation = .horizontal
    row.alignment = .centerY
    row.spacing = spacing
    return row
  }

  private func flexibleSpacer() -> NSView {
    let spacer = NSView()
    spacer.setContentHuggingPriority(
      .defaultLow,
      for: .horizontal
    )
    spacer.setContentCompressionResistancePriority(
      .defaultLow,
      for: .horizontal
    )
    return spacer
  }

  private func flexibleVerticalSpacer() -> NSView {
    let spacer = NSView()
    spacer.setContentHuggingPriority(
      .defaultLow,
      for: .vertical
    )
    spacer.setContentCompressionResistancePriority(
      .defaultLow,
      for: .vertical
    )
    return spacer
  }

  private func makeDivider() -> NSBox {
    let divider = NSBox()
    divider.boxType = .separator
    return divider
  }

  private func constrainFullWidth(
    _ views: [NSView],
    in stack: NSStackView
  ) {
    for view in views {
      view.translatesAutoresizingMaskIntoConstraints = false
      view.widthAnchor.constraint(
        equalTo: stack.widthAnchor
      ).isActive = true
    }
  }

  private func updateStatusIndicator() {
    switch reconnectSetupAction {
    case .beginReconnectSetup:
      statusTitleLabel.stringValue = String(localized: "Set up reconnect")
      statusIndicator.contentTintColor = .systemOrange
    case .openSystemExtensionSettings:
      statusTitleLabel.stringValue = String(localized: "Enable the reconnect extension")
      statusIndicator.contentTintColor = .systemOrange
    case .retrySystemExtensionApproval:
      statusTitleLabel.stringValue = String(localized: "Approve the reconnect extension")
      statusIndicator.contentTintColor = .systemOrange
    case .retryProxyConfiguration:
      statusTitleLabel.stringValue = String(localized: "Allow proxy configuration")
      statusIndicator.contentTintColor = .systemOrange
    case .retryProxySetup:
      statusTitleLabel.stringValue = String(localized: "Reconnect needs attention")
      statusIndicator.contentTintColor = .systemRed
    case .none where statusIsError:
      statusTitleLabel.stringValue = String(localized: "Attention needed")
      statusIndicator.contentTintColor = .systemRed
    case .none:
      statusTitleLabel.stringValue = reconnectIsEnabled
        ? String(localized: "Ready to reconnect")
        : String(localized: "Reconnect status")
      statusIndicator.contentTintColor = reconnectIsEnabled
        ? .systemGreen
        : .systemOrange
    }
  }

  /// Says it on the Settings page and on the main page behind it.
  private func showSettingsFeedback(_ status: MainWindowStatus) {
    setStatus(status)
    showSettingsLine(status)
  }

  /// The line at the bottom of the Settings page only. Nil clears it.
  private func showSettingsLine(_ status: MainWindowStatus?) {
    settingsStatusLabel.stringValue = status?.text ?? ""
    settingsStatusLabel.textColor =
      status?.isError == true ? .systemRed : .secondaryLabelColor
    settingsStatusLabel.toolTip = status?.text
    settingsStatusLabel.isHidden = status == nil
    NSAccessibility.post(
      element: settingsStatusLabel,
      notification: .valueChanged
    )
  }

  private func showMainPage() {
    guard let mainPageView,
      let settingsPageView
    else {
      return
    }
    settingsPageView.isHidden = true
    mainPageView.isHidden = false
    window?.title = AppConfiguration.appName
    window?.makeFirstResponder(mainSettingsButton)
    scheduleMainWindowResize()
    NSAccessibility.post(
      element: mainPageView,
      notification: .layoutChanged
    )
  }

  private func scheduleMainWindowResize() {
    guard !resizeScheduled else { return }
    resizeScheduled = true
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      self.resizeScheduled = false
      guard let window = self.window,
        let contentView = window.contentView,
        let mainPageView = self.mainPageView,
        !mainPageView.isHidden,
        let mainContentStack = self.mainContentStack
      else { return }
      mainContentStack.layoutSubtreeIfNeeded()
      let requiredHeight = ceil(mainContentStack.fittingSize.height + 32)
      let targetHeight = max(485, requiredHeight)
      guard abs(contentView.bounds.height - targetHeight) > 2
      else { return }
      let topLeft = NSPoint(x: window.frame.minX, y: window.frame.maxY)
      window.setContentSize(NSSize(
        width: contentView.bounds.width,
        height: targetHeight
      ))
      window.setFrameTopLeftPoint(topLeft)
    }
  }

  private func showSettingsPage() {
    guard let mainPageView,
      let settingsPageView
    else {
      return
    }
    refresh()
    mainPageView.isHidden = true
    settingsPageView.isHidden = false
    window?.title = String(localized: "Settings")
    settingsStatusLabel.isHidden =
      settingsStatusLabel.stringValue.isEmpty
    window?.makeFirstResponder(settingsBackButton)
    NSAccessibility.post(
      element: settingsPageView,
      notification: .layoutChanged
    )
  }

  @objc private func showSettings() {
    showSettingsPage()
  }

  @objc private func showMain() {
    showMainPage()
  }

  @objc private func reconnectNow() {
    onReconnect()
  }

  @objc private func performReconnectSetupAction() {
    switch reconnectSetupAction {
    case .none:
      break
    case .beginReconnectSetup:
      onBeginReconnectSetup()
    case .openSystemExtensionSettings:
      onOpenSystemSettings()
    case .retrySystemExtensionApproval:
      onRetrySystemExtensionApproval()
    case .retryProxyConfiguration, .retryProxySetup:
      onRetryProxySetup()
    }
  }

  @objc private func uninstall() {
    onUninstall()
  }

  @objc private func openWithHearthstoneChanged() {
    let enabled =
      openWithHearthstoneCheckbox.state == .on
    switch onOpenWithHearthstoneChanged(enabled) {
    case .success:
      showSettingsFeedback(
        enabled ? .opensWithHearthstone : .automaticOpeningOff
      )
    case .failure:
      showSettingsFeedback(.automaticOpeningChangeFailed)
      refresh()
    }
  }

  @objc private func showInDockChanged() {
    let enabled = showInDockCheckbox.state == .on
    onShowInDockChanged(enabled) {
      [weak self] succeeded in
      guard let self else { return }
      if succeeded {
        self.showSettingsFeedback(
          enabled ? .shownInDock : .hiddenFromDock
        )
      } else {
        self.showSettingsFeedback(.dockChangeFailed)
        self.refresh()
      }
    }
  }

  @objc private func languageChanged() {
    guard let code = languageMenu.selectedItem?.representedObject as? String,
      let choice = AppLanguage(rawValue: code)
    else { return }
    onLanguageChanged(choice) { [weak self] waitsForRestart in
      // Back to the language on screen clears the line: an earlier "changes when you open it again" no longer holds.
      self?.showSettingsLine(waitsForRestart ? .languageChangesOnNextOpen : nil)
    }
  }

  @objc private func lobbyEnabledChanged() {
    onLobbyEnabledChanged(lobbySwitch.state == .on)
  }

  @objc private func reconnectOverlayEnabledChanged() {
    onReconnectButtonEnabledChanged(
      reconnectOverlaySwitch.state == .on
    )
  }

  @objc private func trackerRecoveryEnabledChanged() {
    onTrackerRecoveryEnabledChanged(
      trackerRecoverySwitch.state == .on
    )
  }

  @objc private func opacityChanged() {
    opacityLabel.stringValue =
      "\(Int(opacitySlider.doubleValue.rounded()))%"
    onLobbyOpacityChanged(opacitySlider.doubleValue)
  }

  @objc private func resetLobby() {
    guard resetLobbyButton.isInteractionAvailable else { return }
    onResetLobby()
    showResetLobbySuccess()
  }

  private func showResetLobbySuccess() {
    resetLobbyFeedbackWorkItem?.cancel()
    resetLobbyButton.disabledAlphaValue = 1
    resetLobbyButton.isInteractionAvailable = false
    transitionResetLobbyButton(
      to: String(localized: "Done!"),
      color: .systemGreen,
      direction: .fromBottom
    )
    resetLobbyButton.setAccessibilityLabel(
      String(localized: "Layout reset")
    )
    NSAccessibility.post(
      element: resetLobbyButton,
      notification: .valueChanged
    )

    let workItem = DispatchWorkItem { [weak self] in
      guard let self else { return }
      self.transitionResetLobbyButton(
        to: String(localized: "Reset Layout"),
        color: .labelColor,
        direction: .fromTop
      )
      self.resetLobbyButton.setAccessibilityLabel(
        String(localized: "Reset overlay layout")
      )
      self.resetLobbyButton.isInteractionAvailable = true
      self.resetLobbyButton.disabledAlphaValue = 0.55
    }
    resetLobbyFeedbackWorkItem = workItem
    DispatchQueue.main.asyncAfter(
      deadline: .now() + 2.5,
      execute: workItem
    )
  }

  /// Shows the feedback for a few seconds, then the status that was there. A new status cancels the work item, so it
  /// only ever runs while its own feedback is still up.
  private func showTemporaryReconnectShortcutStatus(
    _ feedback: ShortcutFeedback
  ) {
    reconnectShortcutFeedbackWorkItem?.cancel()
    applyReconnectStatus(feedback.text, isError: feedback.isError)

    let workItem = DispatchWorkItem { [weak self] in
      guard let self else { return }
      self.applyReconnectStatus(
        self.reconnectStatus.text,
        isError: self.reconnectStatus.isError
      )
      self.reconnectShortcutFeedbackWorkItem = nil
    }
    reconnectShortcutFeedbackWorkItem = workItem
    DispatchQueue.main.asyncAfter(
      deadline: .now() + 4,
      execute: workItem
    )
  }

  /// A layout-mode message shown in the lobby card for a few seconds, then the lobby's own status returns.
  /// Used while lobby info is off, so it doesn't replace "Lobby info disabled" for good.
  func showTemporaryOverlayStatus(_ status: LobbyStatus) {
    showTemporaryLobbyLine(status.text)
    scheduleMainWindowResize()
  }

  /// Like `showTemporaryReconnectShortcutStatus`, on the lobby card's line.
  private func showTemporaryLobbyLine(_ text: String) {
    lobbyShortcutFeedbackWorkItem?.cancel()
    applyLobbyStatus(text, canRetry: false)

    let workItem = DispatchWorkItem { [weak self] in
      guard let self else { return }
      self.applyLobbyStatus(
        self.lobbyStatus.text,
        canRetry: self.lobbyStatus.canRetry
      )
      self.lobbyShortcutFeedbackWorkItem = nil
    }
    lobbyShortcutFeedbackWorkItem = workItem
    DispatchQueue.main.asyncAfter(
      deadline: .now() + 4,
      execute: workItem
    )
  }

  private func transitionResetLobbyButton(
    to title: String,
    color: NSColor,
    direction: CATransitionSubtype
  ) {
    if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
      let transition = CATransition()
      transition.type = .push
      transition.subtype = direction
      transition.duration = 0.2
      transition.timingFunction = CAMediaTimingFunction(
        name: .easeInEaseOut
      )
      resetLobbyButton.layer?.add(
        transition,
        forKey: "resetLayoutTitle"
      )
    }
    resetLobbyButton.attributedTitle = NSAttributedString(
      string: title,
      attributes: [
        .foregroundColor: color,
        .font: NSFont.systemFont(
          ofSize: NSFont.systemFontSize,
          weight: .medium
        ),
      ]
    )
  }

  @objc private func retryLobbySetup() {
    onRetryLobbySetup()
  }

  @objc private func reportBug() {
    onReportBug()
  }

  @objc private func checkForUpdates() {
    onCheckForUpdates()
  }

  @objc private func automaticUpdateChecksChanged() {
    onAutomaticUpdateChecksChanged(
      automaticUpdateChecksCheckbox.state == .on
    )
  }
}
