import AppKit
import XCTest

@testable import MacmonCore

final class SystemMonitorTests: XCTestCase {
  func testTheBundleIdentifierNamesAnInstalledApp() throws {
    let url = try XCTUnwrap(
      NSWorkspace.shared.urlForApplication(withBundleIdentifier: SystemMonitor.bundleIdentifier),
      "no app answers to \(SystemMonitor.bundleIdentifier)")

    XCTAssertEqual(url.pathExtension, "app", "resolves to an app bundle, not a document")
  }

  func testTheFallbackPathIsWhereTheAppSits() {
    XCTAssertTrue(
      FileManager.default.fileExists(atPath: SystemMonitor.fallbackPath),
      "no bundle at \(SystemMonitor.fallbackPath)")
  }
}
