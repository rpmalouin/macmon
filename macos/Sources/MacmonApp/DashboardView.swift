import MacmonCore
import SwiftUI

/// The panel's state: what the status item is showing, in a form the panel can render.
@Observable
final class PanelModel {
  var dashboard: Dashboard?
  /// The history block's series, nil while the window is too short to draw.
  var sparkline: Sparkline?
  var failure: String?
  /// What the panel shows; the right-click menu writes it.
  var preferences = Preferences()

  /// Bring the system monitor to the front, starting it when it isn't running.
  ///
  /// Launch Services answers by bundle identifier, so a bundle that moved still opens; the path is
  /// the fallback for a machine where the lookup fails. Opening activates the running copy rather
  /// than starting a second one.
  func openSystemMonitor() {
    let url =
      NSWorkspace.shared.urlForApplication(withBundleIdentifier: SystemMonitor.bundleIdentifier)
      ?? URL(fileURLWithPath: SystemMonitor.fallbackPath)
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) {
      _, _ in
    }
  }

  /// Open the terminal UI in Terminal.
  ///
  /// Terminal runs a `.command` script, so the app writes one to the temporary directory and opens
  /// it with Terminal: no Apple Events permission, and no shell string to quote. Terminal resolves
  /// the bundle by identifier first, the path as the fallback, as for the system monitor.
  func openCLI() {
    let terminal =
      NSWorkspace.shared.urlForApplication(withBundleIdentifier: Terminal.bundleIdentifier)
      ?? URL(fileURLWithPath: Terminal.fallbackPath)
    let script = FileManager.default.temporaryDirectory.appending(path: "macmon-cli.command")
    do {
      try Terminal.script.write(to: script, atomically: true, encoding: .utf8)
      try FileManager.default.setAttributes(
        [.posixPermissions: 0o755], ofItemAtPath: script.path)
    } catch {
      return
    }
    NSWorkspace.shared.open([script], withApplicationAt: terminal, configuration: .init()) {
      _, _ in
    }
  }
}

/// The panel behind the status item.
struct DashboardView: View {
  let model: PanelModel

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      VStack(alignment: .leading, spacing: 1) {
        Text(model.dashboard?.title ?? "macmon").font(.system(size: 12, weight: .semibold))
        if let detail = model.dashboard?.detail {
          Text(detail).font(.system(size: 10)).foregroundStyle(.secondary)
        }
      }

      if let failure = model.failure {
        Text(failure)
          .font(.system(size: 10))
          .foregroundStyle(.red)
          .lineLimit(3)
          .fixedSize(horizontal: false, vertical: true)
      }

      let sections = model.dashboard?.sections ?? []
      let head = sections.prefix { $0.id == "cpu" || $0.id == "gpu" }
      let tail = sections.drop { $0.id == "cpu" || $0.id == "gpu" }

      ForEach(head) { section in SectionView(section: section) }
      if model.preferences.showsHistory, let sparkline = model.sparkline {
        HistoryView(sparkline: sparkline)
      }
      ForEach(tail) { section in SectionView(section: section) }
      if model.preferences.showsProcesses, let processes = model.dashboard?.processes, !processes.isEmpty {
        ProcessSectionView(rows: processes)
      }

      Divider()
      HStack(spacing: 4) {
        Button("Activity Monitor") { model.openSystemMonitor() }
          .font(.system(size: 10))
        Button("macmon cli") { model.openCLI() }
          .font(.system(size: 10))
        Button("Quit") { NSApplication.shared.terminate(nil) }
          .font(.system(size: 10))
        Spacer()
        Text(Self.version)
          .font(.system(size: 9))
          .foregroundStyle(.secondary)
      }
    }
    .padding(12)
    .frame(width: 330, alignment: .leading)
  }

  /// The bundle's version, as `Macmon 0.1.0`.
  private static var version: String {
    let info = Bundle.main.infoDictionary
    let name = info?["CFBundleName"] as? String ?? "macmon"
    let version = info?["CFBundleShortVersionString"] as? String ?? "—"
    return "\(name) \(version)"
  }
}

/// One titled group of rows.
private struct SectionView: View {
  let section: DashboardSection

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      if let title = section.title {
        Text(title).font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
      }
      ForEach(section.rows) { row in RowView(row: row) }
    }
  }
}

/// The process list: name, CPU, power and GPU share.
private struct ProcessSectionView: View {
  let rows: [ProcessRow]

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Text("Processes").font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
      ForEach(rows) { row in
        HStack(spacing: 6) {
          Text(row.name)
            .font(.system(size: 11))
            .lineLimit(1)
            .truncationMode(.middle)
          Spacer(minLength: 4)
          Text(row.cpu)
            .font(.system(size: 11, design: .monospaced))
            .lineLimit(1)
            .frame(width: 50, alignment: .trailing)
          Text(row.power)
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .frame(width: 58, alignment: .trailing)
          Text(row.gpu)
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .frame(width: 40, alignment: .trailing)
        }
      }
    }
  }
}

/// One row: label, optional bar, value, optional detail. Every column is one line: a wrapped value
/// reflows the whole panel, which is how the memory row first rendered.
private struct RowView: View {
  let row: DashboardRow

  var body: some View {
    HStack(spacing: 6) {
      Text(row.label)
        .font(.system(size: 11))
        .lineLimit(1)
        .padding(.leading, row.indented ? 10 : 0)
        .frame(width: 62, alignment: .leading)
      if let fraction = row.fraction {
        ProgressView(value: fraction, total: 1)
          .progressViewStyle(.linear)
          .frame(height: 4)
      } else {
        Spacer(minLength: 0)
      }
      Text(row.value)
        .font(.system(size: 11, design: .monospaced))
        .lineLimit(1)
        .frame(width: 84, alignment: .trailing)
      Text(row.detail ?? "")
        .font(.system(size: 10, design: .monospaced))
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .frame(width: 60, alignment: .trailing)
    }
  }
}
