import AppKit
import XCTest

@testable import MacmonCore

final class TerminalTests: XCTestCase {
  func testTheBundleIdentifierNamesAnInstalledApp() throws {
    let url = try XCTUnwrap(
      NSWorkspace.shared.urlForApplication(withBundleIdentifier: Terminal.bundleIdentifier),
      "no app answers to \(Terminal.bundleIdentifier)")

    XCTAssertEqual(url.pathExtension, "app", "resolves to an app bundle, not a document")
  }

  func testTheFallbackPathIsWhereTheAppSits() {
    XCTAssertTrue(
      FileManager.default.fileExists(atPath: Terminal.fallbackPath),
      "no bundle at \(Terminal.fallbackPath)")
  }

  func testTheScriptRunsTheCLI() {
    let lines = Terminal.script.split(separator: "\n").map(String.init)
    XCTAssertEqual(lines.first, "#!/bin/zsh")
    XCTAssertTrue(lines.contains("export PATH=\"$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH\""))
    XCTAssertEqual(lines.last, "exec macmon")
  }
}
