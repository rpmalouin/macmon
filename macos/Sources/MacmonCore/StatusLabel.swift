import Foundation

/// What the status item shows for one sample.
///
/// Pure, so the thresholds are testable without a screen.
public struct StatusLabel: Equatable {
  /// How loaded the machine reads, and the colour of the dot beside the text.
  public enum Load: String, Equatable {
    case clear
    case moderate
    case heavy
  }

  public let text: String
  public let load: Load

  /// Read one sample, as `CPU 12%  MEM 47%`, or as `12%` when the label is compact.
  public init(sample: Sample, compact: Bool = false) {
    let cpu = (sample.cpuScaledRatio * 100).rounded()
    let memory = (sample.memory.ramFraction * 100).rounded()
    text = compact ? "\(Int(cpu))%" : "CPU \(Int(cpu))%  MEM \(Int(memory))%"
    load = Self.load(
      cpuPercent: cpu,
      pressurePercent: sample.memory.pressurePercent,
      availablePercent: sample.memory.availableFraction * 100)
  }

  /// Plain percentages, for tests and for a caller that already has them.
  public init(cpuPercent: Double, pressurePercent: Int?, availablePercent: Double) {
    text = "CPU \(Int(cpuPercent.rounded()))%  MEM —"
    load = Self.load(
      cpuPercent: cpuPercent, pressurePercent: pressurePercent, availablePercent: availablePercent)
  }

  /// Heavy above 75% CPU, or memory pressure at 90% or more; moderate above 40% CPU, or pressure at
  /// 70% or more; clear otherwise.
  ///
  /// Memory is judged on the kernel's own pressure figure — `kern.memorystatus_level`, which Activity
  /// Monitor shows as 100 minus it — rather than on how much is in use or still available. `ram_usage`
  /// counts reclaimable `inactive` pages, so it sits at 87–92% on a machine keeping a ~35 GB local
  /// model resident while nothing is wrong, and a threshold on it either fires constantly or flaps.
  /// The kernel's figure accounts for compression and swap and moves only when memory actually
  /// tightens: measured 14–18% at this machine's normal operating point with the model loaded.
  ///
  /// `pressurePercent` is nil where the kernel does not report it, as in a macOS VM: the dot then
  /// falls back to available memory, heavy under 5% and moderate under 10%.
  static func load(cpuPercent: Double, pressurePercent: Int?, availablePercent: Double) -> Load {
    if cpuPercent > 75 { return .heavy }

    if let pressure = pressurePercent {
      if pressure >= 90 { return .heavy }
      if pressure >= 70 { return .moderate }
    } else {
      if availablePercent < 5 { return .heavy }
      if availablePercent < 10 { return .moderate }
    }

    if cpuPercent >= 40 { return .moderate }
    return .clear
  }
}
