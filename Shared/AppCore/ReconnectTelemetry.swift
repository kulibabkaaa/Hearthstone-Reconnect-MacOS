import Foundation

/// Which control started a reconnect, sent with the reconnect counts (`reconnect.source`).
public enum ReconnectSource: String, CaseIterable, Sendable {
  case shortcut
  case overlayButton
  /// "Reconnect Now" in the main window.
  case mainWindow
  /// "Reconnect" in the menu bar menu.
  case menu
}

public enum ReconnectTelemetry {
  /// TelemetryDeck parameter key; the SDK adds no prefix to parameters.
  public static let sourceParameter = "reconnect.source"
  /// Parameters for `Reconnect.Count`: only the source, nothing identifying.
  public static func countParameters(source: ReconnectSource) -> [String: String] {
    [sourceParameter: source.rawValue]
  }
}

/// Successful reconnects counted on this Mac and reported to analytics at most once an hour. People reconnect about
/// 30 times a day, so one event per reconnect used up the analytics plan's monthly events.
///
/// The first reconnect after an hour without a report sends the counts so far; later ones wait for the next report,
/// if need be in the next game. Nothing is sent when Hearthstone or the app quits: the app often closes together with
/// the game, and an event queued at that moment is lost.
public struct ReconnectTally: Codable, Equatable, Sendable {
  public static let reportInterval: TimeInterval = 3600

  /// By `ReconnectSource.rawValue`.
  private var counts: [String: Int] = [:]
  private var lastReportAt: TimeInterval?

  public init() {}

  /// Counts one reconnect. Returns how many to report now for each control, or nothing while they wait.
  public mutating func record(_ source: ReconnectSource, at now: TimeInterval) -> [ReconnectSource: Int] {
    counts[source.rawValue, default: 0] += 1
    // A clock that was set back must not hold the counts until it catches up.
    if let lastReportAt, now >= lastReportAt, now - lastReportAt < Self.reportInterval { return [:] }
    let due = counts
    counts = [:]
    lastReportAt = now
    return ReconnectSource.allCases.reduce(into: [:]) { $0[$1] = due[$1.rawValue] }
  }
}

extension ReconnectTally {
  /// The stored tally, or a new one when there is none or it can't be read.
  public init(storedIn defaults: UserDefaults, key: String) {
    let stored = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
    self = stored ?? Self()
  }

  public func store(in defaults: UserDefaults, key: String) {
    defaults.set(try? JSONEncoder().encode(self), forKey: key)
  }
}
