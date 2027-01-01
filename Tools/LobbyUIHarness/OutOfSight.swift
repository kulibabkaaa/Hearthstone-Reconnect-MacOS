import AppKit

/// Keeps a run that only takes pictures out of the way of whoever is using the Mac: no Dock icon, never active, no
/// keyboard focus, and every window behind the desktop picture, where it is still drawn in full and can be captured.
///
/// It replaces a few AppKit methods for this process, so it also covers windows that the app's own code shows. Runs
/// that someone looks at (previews) or that need real focus and levels (`--self-test`, `--fullscreen-test`) don't
/// use it.
enum OutOfSight {
  private(set) static var isOn = false
  fileprivate static let level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)

  /// Call once, before the app runs.
  static func turnOn(for app: NSApplication) {
    guard !isOn else { return }
    isOn = true
    app.setActivationPolicy(.prohibited)

    exchange(NSWindow.self, #selector(NSWindow.makeKeyAndOrderFront(_:)), #selector(NSWindow.outOfSightMakeKey(_:)))
    exchange(NSWindow.self, #selector(NSWindow.orderFront(_:)), #selector(NSWindow.outOfSightOrderFront(_:)))
    exchange(NSWindow.self, #selector(NSWindow.orderFrontRegardless),
      #selector(NSWindow.outOfSightOrderFrontRegardless))
    exchange(NSWindow.self, #selector(NSWindow.beginSheet(_:completionHandler:)),
      #selector(NSWindow.outOfSightBeginSheet(_:completionHandler:)))

    // Controls in a window that isn't key are drawn grey; these pictures should look like the app in use.
    for name in ["isKeyWindow", "isMainWindow", "hasKeyAppearance", "hasMainAppearance"] {
      answer(true, NSWindow.self, name)
    }
    answer(true, NSApplication.self, "isActive")
    // Nothing here may bring the harness, or a running Hearthstone, to the front.
    let ignore: @convention(block) (AnyObject, Bool) -> Void = { _, _ in }
    replace(NSApplication.self, "activateIgnoringOtherApps:", with: imp_implementationWithBlock(ignore))
    let refuse: @convention(block) (AnyObject, UInt) -> Bool = { _, _ in false }
    replace(NSRunningApplication.self, "activateWithOptions:", with: imp_implementationWithBlock(refuse))
  }

  private static func exchange(_ type: AnyClass, _ original: Selector, _ replacement: Selector) {
    guard let first = class_getInstanceMethod(type, original),
      let second = class_getInstanceMethod(type, replacement) else { preconditionFailure("no method \(original)") }
    method_exchangeImplementations(first, second)
  }
  private static func answer(_ value: Bool, _ type: AnyClass, _ name: String) {
    let block: @convention(block) (AnyObject) -> Bool = { _ in value }
    replace(type, name, with: imp_implementationWithBlock(block))
  }
  private static func replace(_ type: AnyClass, _ name: String, with implementation: IMP) {
    guard let method = class_getInstanceMethod(type, NSSelectorFromString(name)) else { return }
    method_setImplementation(method, implementation)
  }
}

/// After the exchange, each of these runs in place of AppKit's method, and calling it by its own name runs AppKit's.
private extension NSWindow {
  @objc func outOfSightMakeKey(_ sender: Any?) { orderFrontRegardless() }
  @objc func outOfSightOrderFront(_ sender: Any?) { orderFrontRegardless() }
  @objc func outOfSightOrderFrontRegardless() {
    level = OutOfSight.level
    outOfSightOrderFrontRegardless()
  }
  @objc func outOfSightBeginSheet(_ sheet: NSWindow, completionHandler: ((NSApplication.ModalResponse) -> Void)?) {
    sheet.level = OutOfSight.level
    outOfSightBeginSheet(sheet, completionHandler: completionHandler)
  }
}
