import Foundation
import TelemetryDeck

enum AnalyticsEvent: String {
  /// How many reconnects succeeded since the last report, as the event's value (see `ReconnectTally`).
  /// 2.2.1 and older send `Reconnect.Succeeded` for every single reconnect instead.
  case reconnectCount = "Reconnect.Count"
  case lobbyDisplayed = "LobbyInfo.Displayed"
  /// Sent once per streak of failed system extension state checks (see `SystemExtensionStateCheckTracker`).
  case stateCheckFailed = "Extension.StateCheckFailed"
}

final class AnalyticsController {
  private var isStarted = false

  func start() {
    guard !isStarted else { return }
    guard
      let appID = Bundle.main.object(
        forInfoDictionaryKey: "HSRTelemetryDeckAppID"
      ) as? String,
      UUID(uuidString: appID) != nil
    else {
      DiagnosticLog.error(.analytics, "TelemetryDeck configuration is missing or invalid")
      return
    }

    let configuration = TelemetryDeck.Config(appID: appID)
    configuration.defaultSignalPrefix = "HSReconnect."
    configuration.logHandler = .standard(.error)
    TelemetryDeck.initialize(config: configuration)
    isStarted = true
  }

  /// `parameters`: non-identifying values only (see `ReconnectTelemetry`).
  func signal(_ event: AnalyticsEvent, parameters: [String: String] = [:], value: Double? = nil) {
    guard isStarted else { return }
    // Tests/ReleaseContract checks for the plain call below.
    if parameters.isEmpty, value == nil {
      TelemetryDeck.signal(event.rawValue)
    } else {
      TelemetryDeck.signal(event.rawValue, parameters: parameters, floatValue: value)
    }
  }

  /// Counts one successful reconnect on this Mac and sends the counts when a report is due.
  func countReconnect(_ source: ReconnectSource, at now: TimeInterval) {
    guard isStarted else { return }
    var tally = ReconnectTally(storedIn: .standard, key: DefaultsKey.reconnectTally)
    let due = tally.record(source, at: now)
    // Stored before sending, so nothing is counted twice if the app stops in between.
    tally.store(in: .standard, key: DefaultsKey.reconnectTally)
    for (source, count) in due {
      signal(.reconnectCount, parameters: ReconnectTelemetry.countParameters(source: source), value: Double(count))
    }
  }

  func flush() {
    guard isStarted else { return }
    TelemetryDeck.requestImmediateSync()
  }
}
