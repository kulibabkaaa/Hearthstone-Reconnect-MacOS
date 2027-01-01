import Foundation

/// An error as log lines give it: domain and code, for example "NSCocoaErrorDomain 4". macOS writes an error's own
/// description in the app's language, and whoever reads a log may not know it.
public enum ErrorLogText {
  public static func describe(_ error: Error) -> String {
    let error = error as NSError
    let text = "\(error.domain) \(error.code)"
    guard let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError else { return text }
    return "\(text) (underlying: \(underlying.domain) \(underlying.code))"
  }
}
