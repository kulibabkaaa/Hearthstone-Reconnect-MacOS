import AppKit

/// `--window-captures=<dir>`: a PNG of every window, page, sheet, menu and alert of the app and of both overlay
/// blocks, in the language the harness runs in. Run it once per language, for example with
/// `-AppleLanguages "(ru)" -AppleLocale ru_RU`.
///
/// On the way it shows every status line, setup button and bug report error and prints a `FAIL:` line for each text
/// that is cut off or still English, so neither has to be found by looking at every picture.
///
/// Nothing appears on screen (`OutOfSight`), except with `--menus`: a menu can only be captured while it is open.
@MainActor
final class WindowCaptures {
  private let directory: URL
  private let settings: SettingsWindowController
  private let lobby: LobbyOverlayController
  private let button: ReconnectButtonOverlayController
  private let sampleDiagnostics: () -> String
  private let includesMenus: Bool
  private var problems: [String] = []
  private var openMenu: NSMenu?

  init(directory: URL, settings: SettingsWindowController, lobby: LobbyOverlayController,
       button: ReconnectButtonOverlayController, includesMenus: Bool,
       sampleDiagnostics: @escaping () -> String) {
    self.directory = directory
    self.settings = settings
    self.lobby = lobby
    self.button = button
    self.includesMenus = includesMenus
    self.sampleDiagnostics = sampleDiagnostics
  }

  func run(completion: @escaping (Int) -> Void) {
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    print("Language: \(Bundle.main.preferredLocalizations.first ?? "?"), region: \(Locale.current.identifier)")
    Task {
      await captureMainWindow()
      await captureWhatsNew()
      await captureSettingsPage()
      await captureBugReport()
      await captureAlerts()
      if includesMenus { await captureMenus() }
      await captureOverlays()
      completion(problems.count)
    }
  }

  // MARK: - Main window

  private static let statuses: [MainWindowStatus] = [
    .preparingProxy, .gettingReady, .ready, .setupNeeded, .proxyNeedsApproval, .extensionOff,
    .extensionApprovalCancelled, .proxyPermissionDenied, .setupUnfinished, .activationFailed, .notInApplications,
    .restartToFinishUpdate, .stateCheckFailed, .reconnect(.proxyNotReady), .reconnect(.alreadyRunning),
    .reconnect(.cooldown(seconds: 5)), .reconnect(.reconnecting), .reconnect(.missingGame),
    .reconnect(.checkingExtension), .reconnect(.failed), .reconnect(.triggered), .shortcutInUse,
    .opensWithHearthstone, .automaticOpeningOff, .automaticOpeningSetupFailed, .automaticOpeningChangeFailed,
    .shownInDock, .hiddenFromDock, .dockChangeFailed, .preparingUninstall, .uninstalling, .uninstallNeedsApproval,
    .uninstallStartFailed, .uninstallNeedsInstalledCopy, .uninstallFailed,
  ]
  private static let setupActions: [ReconnectSetupAction] = [
    .none, .beginReconnectSetup, .openSystemExtensionSettings, .retrySystemExtensionApproval,
    .retryProxyConfiguration, .retryProxySetup,
  ]
  private static let trackerStatuses: [TrackerRecoveryStatus] = [
    .off, .trackerNotRunning, .ready, .working, .recovered(seconds: 0.8), .recoveredUnaided, .noResponse,
    .unverified, .writeFailed,
  ]

  private func captureMainWindow() async {
    guard let window = settings.window else { return }
    window.title = AppConfiguration.appName
    for status in Self.statuses {
      settings.setStatus(status)
      await check(window, "main window, status \(status)")
    }
    for action in Self.setupActions {
      settings.setReconnectSetupAction(action)
      await check(window, "main window, setup action \(action)")
    }
    settings.setReconnectSetupAction(.none)
    for status in LobbyStatus.allCases {
      settings.setLobbyStatus(status)
      await check(window, "main window, lobby status \(status)")
    }
    for status in Self.trackerStatuses {
      settings.setTrackerRecoveryStatus(status)
      await check(window, "main window, HSTracker status \(status)")
    }

    func show(_ status: MainWindowStatus, _ action: ReconnectSetupAction, _ lobby: LobbyStatus,
              _ tracker: TrackerRecoveryStatus, enabled: Bool) {
      UserDefaults.standard.set(tracker != .off, forKey: DefaultsKey.trackerRecoveryEnabled)
      settings.refresh()
      settings.setReconnectSetupAction(action)
      settings.setStatus(status)
      settings.setLobbyStatus(lobby)
      settings.setTrackerRecoveryStatus(tracker)
      settings.setReconnectEnabled(enabled)
    }
    show(.ready, .none, .waitingForSoloMatch, .off, enabled: true)
    await capture(window, "main-1-ready")
    show(.setupNeeded, .beginReconnectSetup, .waitingForHearthstone, .off, enabled: false)
    await capture(window, "main-2-first-run")
    show(.extensionOff, .openSystemExtensionSettings, .waitingForHearthstone, .off, enabled: false)
    await capture(window, "main-3-extension-off")
    show(.setupUnfinished, .retryProxySetup, .needsApproval, .off, enabled: false)
    await capture(window, "main-4-setup-error")
    show(.reconnect(.triggered), .none, .ratingsReady, .recovered(seconds: 0.8), enabled: true)
    await capture(window, "main-5-after-reconnect")
    show(.reconnect(.missingGame), .none, .ratingsUnavailableForRegion, .noResponse, enabled: true)
    await capture(window, "main-6-no-game")
    show(.ready, .none, .waitingForSoloMatch, .off, enabled: true)
  }

  private func captureWhatsNew() async {
    guard let window = settings.window else { return }
    let presenter = WhatsNewPresenter(defaults: WhatsNewDiagnostics.defaults())
    await pause(0.3)
    presenter.presentIfNeeded(over: window, isReconnectReady: true)
    await capture(window, "whats-new")
    if let spotlight = presenter.diagnosticSpotlight, !spotlight.isCardBelowSpotlight {
      report("What's New", "the card doesn't fit below the highlighted switch")
    }
    presenter.dismiss()
  }

  private func captureSettingsPage() async {
    guard let window = settings.window else { return }
    settings.setUninstalling(true)
    press("showSettings", in: window)
    await check(window, "settings page, uninstalling")
    settings.setUninstalling(false)
    await capture(window, "settings-1")
    // The Dock checkbox leaves its message at the bottom of the page.
    press("showInDockChanged", in: window)
    await capture(window, "settings-2-feedback")
    press("showMain", in: window)
    await pause(0.2)
    window.orderOut(nil)
  }

  // MARK: - Bug report

  private func captureBugReport() async {
    let form = BugReportWindowController(diagnosticsProvider: { [sampleDiagnostics] in sampleDiagnostics() })
    form.present()
    guard let window = form.window else { return }
    await capture(window, "bug-1-form")
    for message in Self.bugReportErrors {
      form.showPreview(.error(message))
      await check(window, "bug report, error \"\(message)\"")
    }
    form.showPreview(.error(Self.bugReportErrors[0]))
    await capture(window, "bug-2-error")
    form.showPreview(.images(sampleImages(3)))
    await capture(window, "bug-3-images")
    form.showPreview(.sending)
    await capture(window, "bug-4-sending")
    form.showPreview(.sent)
    await capture(window, "bug-5-sent")
    form.close()
    form.present()
    form.showDiagnosticsPreview()
    await pause(0.6)
    if let sheet = window.attachedSheet { await capture(sheet, "bug-6-logs-sheet") } else {
      report("bug report", "the logs sheet didn't open")
    }
    form.close()
  }

  /// The errors the form can show, the longest first.
  private static let bugReportErrors = [
    String(localized: "The image could not be attached. Choose a supported image no larger than 25 MB."),
    String(localized: "The report could not be sent. Check your connection and try again."),
    String(localized: "The report could not be prepared. Please try again."),
    String(localized: "Bug reporting is not configured yet."),
    String(localized: "Keep the description under \(String(BugReportContent.maximumDescriptionLength)) characters."),
    String(localized: "Enter at least \(BugReportContent.minimumDescriptionLength) characters."),
    String(localized: "Enter your email so we can reply."),
    String(localized: "Enter a valid email address."),
    String(localized: "You can attach up to 5 images."),
    String(localized: "Image removed — \(4) remaining."),
  ]

  private func sampleImages(_ count: Int) -> [URL] {
    (1...count).compactMap { number in
      let size = NSSize(width: 640, height: 400)
      let image = NSImage(size: size, flipped: false) { rect in
        NSGradient(starting: .systemIndigo, ending: .systemOrange)?.draw(in: rect, angle: CGFloat(number) * 40)
        return true
      }
      guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
        let png = bitmap.representation(using: .png, properties: [:]) else { return nil }
      let url = FileManager.default.temporaryDirectory.appendingPathComponent("Screenshot \(number).png")
      try? png.write(to: url)
      return url
    }
  }

  // MARK: - Alert and menus

  private func captureAlerts() async {
    let shown = AppLanguage.shown(for: Bundle.main.preferredLocalizations)
    for (alert, name) in [
      (AppMenus.makeUninstallAlert(), "alert-uninstall"), (AppMenus.makeLanguageAlert(in: shown), "alert-language"),
    ] {
      alert.layout()
      alert.window.center()
      alert.window.makeKeyAndOrderFront(nil)
      await capture(alert.window, name)
      alert.window.orderOut(nil)
    }
  }

  private func captureMenus() async {
    let nothing = #selector(NSObject.doesNotRecognizeSelector(_:))
    let actions = AppMenus.Actions(reconnect: nothing, openWindow: nothing, checkForUpdates: nothing, quit: nothing)
    let appMenu = AppMenus.makeMainMenu(actions).items.first?.submenu
    for (menu, name) in [(AppMenus.makeMenuBarMenu(actions).menu, "menu-bar"), (appMenu, "menu-app")] {
      guard let menu, let screen = NSScreen.main else { continue }
      // Enabled as in the app, where the app delegate answers the actions.
      menu.autoenablesItems = false
      // The menu's tracking loop blocks this thread until the timer has taken the picture. The menu is looked for
      // until it is up, then given a moment to finish fading in.
      openMenu = menu
      var ticks = 0, ticksWhenSeen: Int?
      let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] timer in
        MainActor.assumeIsolated {
          ticks += 1
          let number = Self.menuWindowNumber()
          if number != nil, ticksWhenSeen == nil { ticksWhenSeen = ticks }
          if let number, let seen = ticksWhenSeen, ticks >= seen + 3 {
            self?.write(windowNumber: number, name)
          } else if ticks >= 30 {
            self?.report(name, "the menu didn't open")
          } else {
            return
          }
          timer.invalidate()
          self?.openMenu?.cancelTracking()
        }
      }
      RunLoop.main.add(timer, forMode: .common)
      menu.popUp(positioning: nil, at: NSPoint(x: screen.frame.midX, y: screen.frame.midY), in: nil)
      await pause(0.3)
    }
  }

  private static func menuWindowNumber() -> Int? {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    let own = ProcessInfo.processInfo.processIdentifier
    return windows.first {
      $0[kCGWindowOwnerPID as String] as? Int32 == own
        && $0[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.popUpMenuWindow))
    }?[kCGWindowNumber as String] as? Int
  }

  // MARK: - Overlays

  private func captureOverlays() async {
    let phases: [(String, ReconnectButtonPhase)] = [
      ("ready", .ready), ("unavailable", .unavailable), ("reconnecting", .reconnecting), ("succeeded", .succeeded),
      ("no-game", .noGameFound), ("failed", .failed), ("cooldown", .cooldown(seconds: 5)),
    ]
    for (name, phase) in phases {
      let title = ReconnectButtonModel.appearance(for: phase).title
      let size = ReconnectButtonCanvas.titleFont(for: title, width: ReconnectButtonCanvas.titleWidth).pointSize
      // English goes down to 12 pt ("Reconnecting…"); a translation shouldn't be smaller.
      if size < 12 { report("overlay button \(name)", "\"\(title)\" shrinks to \(size) pt") }
      print("Overlay button \(name): \"\(title)\" at \(size) pt")
    }
    let frame = NSRect(x: 0, y: 0, width: 1440, height: 903)
    let game = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
    game.isReleasedWhenClosed = false
    game.contentView = HarnessBoardView(frame: frame)
    game.center()
    game.orderFront(nil)
    lobby.isGameFrontmost = { true }
    button.isGameFrontmost = { true }
    button.isInMatch = { true }
    button.render(.ready)
    let session = lobby.layoutSession
    lobby.opacityPercent = 100
    session.resetLayouts()
    lobby.showPreview(gameFrame: game.frame)
    lobby.updateGameWindow(frame: game.frame)
    button.updateGameWindow(frame: game.frame)
    await pause(0.2)
    let lobbyBlock = lobby.diagnosticBlock, buttonBlock = button.diagnosticBlock
    composite("overlay-1-game", game, [lobbyBlock.panel, buttonBlock.panel])
    session.begin([.lobby, .reconnectButton])
    composite("overlay-2-layout-mode", game,
      [lobbyBlock.panel, buttonBlock.panel, lobbyBlock.editor, buttonBlock.editor, session.hintPanel])
    if let hint = session.hintPanel.contentView { find(in: hint, where: "layout mode hint") }
    session.finish(save: false)
    writePNG(of: lobbyBlock.panel.contentView, "overlay-3-lobby")
    for (name, phase) in phases {
      button.render(phase)
      writePNG(of: button.diagnosticCanvas, "overlay-4-button-\(name)")
    }
    button.render(.ready)
    lobby.cancelAndClose()
    button.hide()
    game.close()
  }

  private func composite(_ name: String, _ game: NSWindow, _ overlays: [NSWindow]) {
    let url = directory.appendingPathComponent(name + ".png")
    do { try OverlayLayoutDiagnostics.writeComposite(game: game, overlays: overlays, to: url) }
    catch { report(name, "couldn't write the picture: \(error)") }
  }
  private func writePNG(of view: NSView?, _ name: String) {
    guard let view else { return report(name, "nothing to draw") }
    let url = directory.appendingPathComponent(name + ".png")
    do { try OverlayLayoutDiagnostics.writePNG(of: view, to: url) }
    catch { return report(name, "couldn't write the picture: \(error)") }
    // It gives up without an error when a view can't be drawn.
    if !FileManager.default.fileExists(atPath: url.path) { report(name, "no picture was written") }
  }

  // MARK: - Pictures

  private func capture(_ window: NSWindow, _ name: String) async {
    window.makeKeyAndOrderFront(nil)
    await check(window, name)
    await pause(0.35)
    write(windowNumber: window.windowNumber, name)
  }

  /// The window alone, whatever is in front of it.
  private func write(windowNumber: Int, _ name: String) {
    let path = directory.appendingPathComponent(name + ".png").path
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    process.arguments = ["-x", "-o", "-l\(windowNumber)", path]
    try? process.run()
    process.waitUntilExit()
    if !FileManager.default.fileExists(atPath: path) { report(name, "no picture was taken") }
  }

  /// Clicks the control with this action, found by its selector so it works in every language.
  private func press(_ action: String, in window: NSWindow) {
    let controls = window.contentView.map(Self.allViews) ?? []
    guard let control = controls.compactMap({ $0 as? NSButton }).first(where: {
      $0.action == NSSelectorFromString(action) && !$0.isHiddenOrHasHiddenAncestor
    }) else { return report(action, "no such button on screen") }
    control.performClick(nil)
  }

  private func pause(_ seconds: TimeInterval) async {
    try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
  }

  // MARK: - Does the text fit?

  private func check(_ window: NSWindow, _ place: String) async {
    // The main window resizes itself on the next turn of the run loop.
    await pause(0.03)
    window.contentView?.layoutSubtreeIfNeeded()
    if let content = window.contentView { find(in: content, where: place) }
  }

  private func find(in root: NSView, where place: String) {
    for view in Self.allViews(in: root) where !view.isHiddenOrHasHiddenAncestor {
      let inScrollView = view.enclosingScrollView != nil
      let text: String, needed: NSSize
      if let field = view as? NSTextField, !field.isEditable, !field.stringValue.isEmpty {
        text = field.stringValue
        needed = Self.neededSize(of: field)
      } else if let control = view as? NSButton, !control.title.isEmpty {
        text = control.title
        needed = NSSize(width: control.intrinsicContentSize.width, height: 0)
      } else {
        continue
      }
      // File names under image thumbnails are shortened on purpose.
      if inScrollView { continue }
      if Self.looksUntranslated(text) { report(place, "\"\(text)\" isn't translated") }
      if needed.width > view.bounds.width + 1 || needed.height > view.bounds.height + 1 {
        report(place, "\"\(text)\" needs \(Int(needed.width))×\(Int(needed.height)) pt, has "
          + "\(Int(view.bounds.width))×\(Int(view.bounds.height))")
      }
      let frame = view.convert(view.bounds, to: root)
      if !root.bounds.insetBy(dx: -1, dy: -1).contains(frame) { report(place, "\"\(text)\" leaves the window") }
    }
  }

  /// Two or more Latin words and not one letter of this language. Catches a text the app asks for under another key
  /// than the catalogue has, for example because a placeholder has the wrong type.
  private static func looksUntranslated(_ text: String) -> Bool {
    let letters: ClosedRange<Unicode.Scalar>
    switch Bundle.main.preferredLocalizations.first {
    case "ru": letters = "\u{0400}"..."\u{04FF}"
    case "zh-Hans": letters = "\u{4E00}"..."\u{9FFF}"
    default: return false
    }
    guard !text.unicodeScalars.contains(where: letters.contains) else { return false }
    let rest = text.replacingOccurrences(of: AppConfiguration.appName, with: "")
    return rest.split { !$0.isLetter }.filter { $0.count > 1 }.count >= 2 && !rest.contains("+") && !rest.contains("@")
  }

  /// What the whole text needs: a label that may wrap is measured at its own width, others on one line.
  private static func neededSize(of field: NSTextField) -> NSSize {
    let wraps = field.cell?.wraps == true && field.lineBreakMode != .byTruncatingTail
    let limit = wraps ? field.bounds.width : .greatestFiniteMagnitude
    let size = field.attributedStringValue.boundingRect(
      with: NSSize(width: limit, height: .greatestFiniteMagnitude),
      options: [.usesLineFragmentOrigin, .usesFontLeading]).size
    return NSSize(width: wraps ? 0 : ceil(size.width), height: floor(size.height))
  }

  private func report(_ place: String, _ problem: String) {
    problems.append(place)
    print("FAIL: \(place): \(problem)")
  }

  private static func allViews(in view: NSView) -> [NSView] { [view] + view.subviews.flatMap(allViews) }
}
