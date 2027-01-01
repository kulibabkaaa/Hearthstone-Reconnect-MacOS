import AppKit
import ServiceManagement

enum AutoLaunchError: Error {
  case approvalRequired
  case unavailable
}

final class AutoLaunchController {
  private let service = SMAppService.loginItem(
    identifier: AppConfiguration.watcherBundleIdentifier
  )
  private let defaults = UserDefaults.standard
  private var repairPolicy = LoginItemRepairPolicy()
  private var healthCheckGeneration = 0
  private var isReregistrationPending = false

  /// Called when a repair ended with the login item no longer enabled, after
  /// the stored setting was switched off to match.
  var onRepairLeftOptionOff: (() -> Void)?

  func synchronizeStoredState() {
    resumeInterruptedRepair()
    defaults.set(
      service.status == .enabled,
      forKey: DefaultsKey.openWithHearthstone
    )
  }

  func configureDefaultIfNeeded() -> Result<Void, Error> {
    guard
      !defaults.bool(
        forKey: DefaultsKey.didConfigureDefaultLoginItem
      )
    else {
      return .success(())
    }

    return setEnabled(
      AppConfiguration.openWithHearthstoneByDefault
    )
  }

  func setEnabled(_ enabled: Bool) -> Result<Void, Error> {
    cancelHealthChecks()
    defaults.removeObject(
      forKey: DefaultsKey.loginItemRepairInProgress
    )
    do {
      if enabled {
        if service.status == .notRegistered
          || service.status == .notFound
        {
          try service.register()
        }
        if service.status == .requiresApproval {
          defaults.set(
            false,
            forKey: DefaultsKey.openWithHearthstone
          )
          return .failure(AutoLaunchError.approvalRequired)
        }
        guard service.status == .enabled else {
          defaults.set(
            false,
            forKey: DefaultsKey.openWithHearthstone
          )
          return .failure(AutoLaunchError.unavailable)
        }
        defaults.set(
          true,
          forKey: DefaultsKey.openWithHearthstone
        )
        startHealthChecks()
      } else {
        if service.status != .notRegistered
          && service.status != .notFound
        {
          try service.unregister()
        }
        defaults.set(
          false,
          forKey: DefaultsKey.openWithHearthstone
        )
        stopRunningWatcher()
      }
      defaults.set(
        true,
        forKey: DefaultsKey.didConfigureDefaultLoginItem
      )
      return .success(())
    } catch {
      defaults.set(
        false,
        forKey: DefaultsKey.openWithHearthstone
      )
      return .failure(error)
    }
  }

  /// macOS can report the login item as enabled while launchd cannot start
  /// the helper (see `LoginItemRepairPolicy`). Check that the helper is really
  /// running and register it again when it is not.
  func startHealthChecks() {
    cancelHealthChecks()
    repairPolicy = LoginItemRepairPolicy()
    scheduleHealthCheck(
      after: LoginItemRepairPolicy.firstCheckDelay
    )
  }

  /// A repair switches the login item off for a moment. Never quit in that
  /// gap, or the option would stay off.
  func finishPendingRepair() {
    guard isReregistrationPending else {
      return
    }
    cancelHealthChecks()
    registerForRepair()
  }

  private func cancelHealthChecks() {
    healthCheckGeneration += 1
    isReregistrationPending = false
  }

  private func scheduleHealthCheck(after delay: TimeInterval) {
    let generation = healthCheckGeneration
    DispatchQueue.main.asyncAfter(
      deadline: .now() + delay
    ) { [weak self] in
      guard
        let self,
        generation == self.healthCheckGeneration
      else {
        return
      }
      self.runHealthCheck()
    }
  }

  private func runHealthCheck() {
    let decision = repairPolicy.evaluate(
      registration: registration,
      isHelperRunning: isWatcherRunning
    )
    switch decision {
    case .healthy:
      defaults.removeObject(
        forKey: DefaultsKey.loginItemRepairInProgress
      )
    case .notApplicable:
      concludeRepair()
    case .gaveUp:
      DiagnosticLog.error(
        .loginItem,
        "The Open with Hearthstone helper still isn't running after \(LoginItemRepairPolicy.maximumRepairs) repairs."
      )
      concludeRepair()
    case .reregister:
      DiagnosticLog.notice(
        .loginItem,
        "The Open with Hearthstone helper isn't running. Registering it again (repair \(self.repairPolicy.repairsStarted))."
      )
      reregister()
    }
  }

  /// A repair that ends with the login item no longer enabled (registering
  /// failed, or macOS now wants approval) has switched the option off. Say so
  /// instead of leaving the checkbox on until the next launch.
  private func concludeRepair() {
    defaults.removeObject(
      forKey: DefaultsKey.loginItemRepairInProgress
    )
    guard
      repairPolicy.repairsStarted > 0,
      service.status != .enabled
    else {
      return
    }
    defaults.set(
      false,
      forKey: DefaultsKey.openWithHearthstone
    )
    onRepairLeftOptionOff?()
  }

  /// The app can be killed (installer, Force Quit, crash) while a repair has
  /// the login item switched off. The flag saved before that step lets the
  /// next launch register it again before the stored setting is read.
  private func resumeInterruptedRepair() {
    let repairWasInProgress = defaults.bool(
      forKey: DefaultsKey.loginItemRepairInProgress
    )
    defaults.removeObject(
      forKey: DefaultsKey.loginItemRepairInProgress
    )
    guard
      LoginItemRepairPolicy.shouldResumeInterruptedRepair(
        repairWasInProgress: repairWasInProgress,
        registration: registration
      )
    else {
      return
    }
    DiagnosticLog.notice(
        .loginItem,
      "Finishing an Open with Hearthstone repair that the last run didn't complete."
    )
    registerForRepair()
  }

  private func reregister() {
    defaults.set(
      true,
      forKey: DefaultsKey.loginItemRepairInProgress
    )
    if service.status != .notRegistered
      && service.status != .notFound
    {
      do {
        try service.unregister()
      } catch {
        DiagnosticLog.error(
          .loginItem,
          "Couldn't unregister the helper for repair: \(Self.logDescription(of: error))"
        )
      }
    }

    isReregistrationPending = true
    let generation = healthCheckGeneration
    DispatchQueue.main.asyncAfter(
      deadline: .now() + LoginItemRepairPolicy.reregisterPause
    ) { [weak self] in
      guard
        let self,
        generation == self.healthCheckGeneration
      else {
        return
      }
      self.isReregistrationPending = false
      self.registerForRepair()
      self.scheduleHealthCheck(
        after: LoginItemRepairPolicy.recheckDelay
      )
    }
  }

  private func registerForRepair() {
    do {
      try service.register()
      defaults.removeObject(
        forKey: DefaultsKey.loginItemRepairInProgress
      )
    } catch {
      DiagnosticLog.error(
        .loginItem,
        "Couldn't register the helper again: \(Self.logDescription(of: error))"
      )
    }
  }

  /// The error's domain and code. Its own description is in the app's language, and log lines stay in English.
  private static func logDescription(of error: Error) -> String {
    let error = error as NSError
    return "\(error.domain) \(error.code)"
  }

  private var registration: LoginItemRegistration {
    switch service.status {
    case .enabled:
      return .enabled
    case .requiresApproval:
      return .requiresApproval
    case .notRegistered:
      return .notRegistered
    case .notFound:
      return .notFound
    @unknown default:
      return .notFound
    }
  }

  private var isWatcherRunning: Bool {
    !NSRunningApplication.runningApplications(
      withBundleIdentifier:
        AppConfiguration.watcherBundleIdentifier
    ).isEmpty
  }

  private func stopRunningWatcher() {
    for application in NSRunningApplication.runningApplications(
      withBundleIdentifier:
        AppConfiguration.watcherBundleIdentifier
    ) {
      if !application.terminate() {
        _ = application.forceTerminate()
      }
    }
  }
}
