import Foundation
import Testing

@testable import AppCore

@Suite("Reconnect tally")
struct ReconnectTallyTests {
  private let start: TimeInterval = 1_800_000_000
  private let hour = ReconnectTally.reportInterval

  @Test("the first reconnect is reported right away")
  func firstReconnect() {
    var tally = ReconnectTally()
    #expect(tally.record(.overlayButton, at: start) == [.overlayButton: 1])
  }

  @Test("reconnects within the hour wait, then go out together with the one that is due")
  func waitsForTheHour() {
    var tally = ReconnectTally()
    _ = tally.record(.overlayButton, at: start)
    #expect(tally.record(.overlayButton, at: start + 60) == [:])
    #expect(tally.record(.overlayButton, at: start + hour - 1) == [:])
    #expect(tally.record(.overlayButton, at: start + hour) == [.overlayButton: 3])
    #expect(tally.record(.overlayButton, at: start + hour + 1) == [:])
  }

  @Test("each control has its own count, and a control that wasn't used is not reported")
  func countsPerControl() {
    var tally = ReconnectTally()
    _ = tally.record(.menu, at: start)
    _ = tally.record(.shortcut, at: start + 10)
    _ = tally.record(.overlayButton, at: start + 20)
    _ = tally.record(.shortcut, at: start + 30)
    #expect(tally.record(.mainWindow, at: start + hour) == [.shortcut: 2, .overlayButton: 1, .mainWindow: 1])
  }

  @Test("an evening of play loses no reconnect and sends at most one report an hour")
  func wholeEvening() {
    var tally = ReconnectTally()
    var reported = 0
    var reports = 0
    // Three hours, one reconnect every two minutes.
    for index in 0..<90 {
      let due = tally.record(.overlayButton, at: start + Double(index) * 120)
      reports += due.isEmpty ? 0 : 1
      reported += due.values.reduce(0, +)
    }
    #expect(reports == 3)
    // What was still waiting goes out with the first reconnect of the next day.
    let nextDay = tally.record(.overlayButton, at: start + 24 * hour)
    #expect(reported + nextDay.values.reduce(0, +) == 91)
  }

  @Test("a clock that was set back doesn't hold the counts")
  func clockSetBack() {
    var tally = ReconnectTally()
    _ = tally.record(.shortcut, at: start)
    _ = tally.record(.shortcut, at: start + 60)
    #expect(tally.record(.shortcut, at: start - 24 * hour) == [.shortcut: 2])
  }

  @Test("waiting counts survive the app quitting; unreadable data starts over")
  func storage() throws {
    let suite = "ReconnectTallyTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let key = "tally"

    #expect(ReconnectTally(storedIn: defaults, key: key) == ReconnectTally())
    var tally = ReconnectTally()
    _ = tally.record(.overlayButton, at: start)
    _ = tally.record(.overlayButton, at: start + 60)
    tally.store(in: defaults, key: key)

    var relaunched = ReconnectTally(storedIn: defaults, key: key)
    #expect(relaunched == tally)
    #expect(relaunched.record(.shortcut, at: start + hour) == [.overlayButton: 1, .shortcut: 1])

    defaults.set(Data("not a tally".utf8), forKey: key)
    #expect(ReconnectTally(storedIn: defaults, key: key) == ReconnectTally())
    defaults.set("not even data", forKey: key)
    #expect(ReconnectTally(storedIn: defaults, key: key) == ReconnectTally())
  }
}
