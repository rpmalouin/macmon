/// Activity Monitor, the system monitor macOS ships.
///
/// Constants only, no AppKit: the app resolves and opens it, which keeps this testable from
/// `MacmonCoreTests` as `LaunchAgent` is.
public enum SystemMonitor {
  /// What Launch Services answers for Activity Monitor. Preferred over the path, since a bundle
  /// that moves still resolves.
  public static let bundleIdentifier = "com.apple.ActivityMonitor"

  /// Where the app sits on macOS 10.9 and later, used when the lookup comes back empty.
  public static let fallbackPath = "/System/Applications/Utilities/Activity Monitor.app"
}
