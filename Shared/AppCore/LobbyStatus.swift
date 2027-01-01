import Foundation

/// Everything the line under "Lobby info" can say, including the layout-mode messages that share it. Typed, so the
/// app decides by what a status means and never by its words, which are translated
/// (`Resources/Localizable.xcstrings`).
public enum LobbyStatus: Equatable, Sendable, CaseIterable {
  // The game and the lobby reader
  case waitingForHearthstone
  case waitingForSoloMatch
  case waitingForDetails
  case gettingReady
  case restoring
  case restored
  case namesUnavailable
  case supportsSoloOnly
  /// The helper stopped because macOS access wasn't granted; the user can retry.
  case needsApproval
  /// The helper stopped because it couldn't read this game; the user can retry.
  case couldNotAttach
  /// The helper didn't launch. The reader tries again by itself, so there is nothing to offer.
  case couldNotLaunch
  case helperMissing
  case restarting
  case invalidData
  // Ratings
  case loadingRatings
  case cachedRatings
  case ratingsReady
  case ratingsUnavailableRetrying
  case ratingsUnavailableForRegion
  // The switch and its setup
  case disabled
  case enableFirst
  case retryingSetup
  // Layout mode
  case positioningSample
  case enableOverlayToPosition
  case openHearthstoneToPosition
  case positionShortcutInUse

  public var text: String {
    switch self {
    case .waitingForHearthstone: String(localized: "Waiting for Hearthstone")
    case .waitingForSoloMatch: String(localized: "Waiting for a Solo match")
    case .waitingForDetails: String(localized: "Waiting for lobby details…")
    case .gettingReady: String(localized: "Getting lobby info ready…")
    case .restoring: String(localized: "Restoring lobby info…")
    case .restored: String(localized: "Lobby info restored")
    case .namesUnavailable: String(localized: "Lobby names unavailable after reconnect")
    case .supportsSoloOnly: String(localized: "Lobby info supports Solo")
    case .needsApproval: String(localized: "Lobby access needs approval")
    case .couldNotAttach: String(localized: "Lobby capture couldn't start")
    case .couldNotLaunch: String(localized: "Lobby capture could not start")
    case .helperMissing: String(localized: "Lobby capture helper is missing")
    case .restarting: String(localized: "Restarting lobby capture…")
    case .invalidData: String(localized: "Lobby capture returned invalid data")
    case .loadingRatings: String(localized: "Loading ratings…")
    case .cachedRatings: String(localized: "Cached ratings")
    case .ratingsReady: String(localized: "Lobby ratings ready")
    case .ratingsUnavailableRetrying: String(localized: "Current ratings unavailable; retrying…")
    case .ratingsUnavailableForRegion: String(localized: "Ratings unavailable for this region")
    case .disabled: String(localized: "Lobby info disabled")
    case .enableFirst: String(localized: "Enable lobby info first")
    case .retryingSetup: String(localized: "Retrying lobby setup…")
    case .positioningSample: String(localized: "Positioning sample lobby overlay")
    case .enableOverlayToPosition: String(localized: "Enable an overlay to position it")
    case .openHearthstoneToPosition: String(localized: "Open Hearthstone to position the overlay")
    case .positionShortcutInUse:
      String(localized: "Position shortcut is already in use. Choose another one.")
    }
  }

  /// Whether the main window offers Retry Setup next to this status.
  public var canRetry: Bool { self == .needsApproval || self == .couldNotAttach }
}
