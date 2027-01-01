// Gives a GitHub runner a 1920×1080 screen. Its Apple silicon Macs start at 1024×768, and the fake Hearthstone window
// of the UI harness alone is 1440×903.
//
//   swift Tests/UIHarness/use-large-screen.swift
import AppKit

let wanted = CGSize(width: 1920, height: 1080)
let fakeGame = CGSize(width: 1440, height: 903)

func stop(_ problem: String) -> Never {
  print("FAIL: \(problem)")
  exit(1)
}
func text(_ size: CGSize) -> String { "\(Int(size.width))×\(Int(size.height))" }

guard ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true" else {
  stop("this changes the screen's resolution and doesn't change it back, so it only runs on GitHub")
}

let screen = CGMainDisplayID()
let before = CGDisplayBounds(screen).size
if before.width < wanted.width || before.height < wanted.height {
  let everySize = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
  let modes = CGDisplayCopyAllDisplayModes(screen, everySize) as? [CGDisplayMode] ?? []
  let sizes = modes.map { CGSize(width: $0.width, height: $0.height) }
  guard let index = sizes.firstIndex(of: wanted) else {
    stop("the screen is \(text(before)) and offers \(sizes.map(text).joined(separator: ", ")), not \(text(wanted))")
  }
  // `.permanently`, because a change for this app only would end with the script.
  var change: CGDisplayConfigRef?
  guard CGBeginDisplayConfiguration(&change) == .success,
    CGConfigureDisplayWithDisplayMode(change, screen, modes[index], nil) == .success,
    CGCompleteDisplayConfiguration(change, .permanently) == .success
  else { stop("the screen didn't accept \(text(wanted))") }
  // The menu bar and the Dock move to the new edges a moment later.
  Thread.sleep(forTimeInterval: 3)
}

let after = CGDisplayBounds(screen).size
let free = NSScreen.main?.visibleFrame.size ?? .zero
print("Screen: \(text(after)), was \(text(before)). Free between menu bar and Dock: \(text(free)).")
if free.width < fakeGame.width || free.height < fakeGame.height {
  stop("the fake Hearthstone window needs \(text(fakeGame))")
}
