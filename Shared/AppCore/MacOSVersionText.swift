import Foundation

/// The macOS version as bug reports give it, for example "Version 15.1 (Build 24B83)". Always in English:
/// `ProcessInfo.operatingSystemVersionString` follows the app's language, and whoever reads the report may not.
public enum MacOSVersionText {
  public static var current: String {
    text(version: ProcessInfo.processInfo.operatingSystemVersion, build: buildNumber())
  }

  static func text(version: OperatingSystemVersion, build: String?) -> String {
    var number = "\(version.majorVersion).\(version.minorVersion)"
    if version.patchVersion > 0 { number += ".\(version.patchVersion)" }
    return "Version \(number)" + (build.map { " (Build \($0))" } ?? "")
  }

  private static func buildNumber() -> String? {
    var size = 0
    guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 1 else { return nil }
    var bytes = [UInt8](repeating: 0, count: size)
    guard sysctlbyname("kern.osversion", &bytes, &size, nil, 0) == 0 else { return nil }
    return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
  }
}
