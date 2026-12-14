/// Terminal, the terminal emulator macOS ships.
///
/// Constants only, no AppKit: the app resolves it and writes the script it runs, which keeps this
/// testable from `MacmonCoreTests` as `SystemMonitor` is.
public enum Terminal {
  /// What Launch Services answers for Terminal. Preferred over the path, since a bundle that moves
  /// still resolves.
  public static let bundleIdentifier = "com.apple.Terminal"

  /// Where the app sits on macOS 10.15 and later, used when the lookup comes back empty.
  public static let fallbackPath = "/System/Applications/Utilities/Terminal.app"

  /// The `.command` script a click runs.
  ///
  /// A document opened in Terminal does not read the shell's startup files, so the directories the
  /// CLI installs to (`cargo install` and Homebrew) go ahead of the bare PATH it does get.
  public static let script = """
    #!/bin/zsh
    export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
    exec macmon
    """
}
