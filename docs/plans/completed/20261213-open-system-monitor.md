Done: 2026-12-13

# Open the system monitor from the panel (roadmap item 15)

A button in the panel's bottom row that brings Activity Monitor to the front. One commit, about 30
production lines (`make loc REF=origin/main`).

## Behavior

- The panel's bottom row reads `Activity Monitor  Quit` on the left, the version on the right.
- Clicking it activates Activity Monitor, starting it when it isn't running. The popover closes on
  its own as macmon loses key status (it is `.transient`).
- The button is always shown and always enabled: a click that resolves nothing does nothing.

## Decisions

- Activity Monitor, not System Information: it is the system monitor macOS ships, and nothing on
  macOS is called System Monitor.
- `NSWorkspace.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor")` first, the
  bundle's path as the fallback, then `openApplication(at:configuration:)`: no child process, no
  `open -a`, no sudo, no extra permission. The TUI keeps `open -R` for Finder because ratatui has
  no AppKit; the app does not spawn a process for this.
- The two constants live in `MacmonCore` (`SystemMonitor`), with no AppKit, so the Swift tests can
  check them, as `LaunchAgent` does for its plist. The AppKit call sits on `PanelModel` in the app
  target, so the button and the debug hook run one function.
- The panel is the only surface; the TUI gets no key for this (the person's call).

## Tasks

- [x] The bundle identifier and the fallback path in `MacmonCore/SystemMonitor.swift`, with a test
      that the identifier resolves to an app bundle and the fallback path exists.
- [x] The button in the panel's bottom row and the resolve-then-open path in the app.
- [x] `make check`, `make test`, `make macapp-test`, then a click on the running app.

## Result

+34 production lines (`make loc REF=origin/main`, macapp 1333 → 1367). `MACMON_APP_DEBUG_MONITOR=1`
runs the same function the button calls, so the behaviour was checked without a click: Activity
Monitor came to the front and no third copy started with two already running. What a headless render
cannot check is the label itself — `ImageRenderer` draws a SwiftUI `Button` as the no-entry glyph, as
it already did for Quit — and the click and the popover's auto-close were not exercised, because the
UI driver (cua-driver) was unavailable on this Mac: the popover needs a real click to prove the last
two. `codex review` is not installed here, so the diff was self-reviewed.
