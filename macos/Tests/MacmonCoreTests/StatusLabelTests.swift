import XCTest

@testable import MacmonCore

final class StatusLabelTests: XCTestCase {
  func testClearAtThisMachinesOperatingPoint() {
    // 87-92% "used" with the local model resident, 15-16% available, and 14-18% pressure: none of
    // that is a colour, or the dot would flap as the model's footprint moves.
    XCTAssertEqual(StatusLabel(cpuPercent: 5, pressurePercent: 18, availablePercent: 15).load, .clear)
    XCTAssertEqual(StatusLabel(cpuPercent: 39, pressurePercent: 0, availablePercent: 60).load, .clear)
    XCTAssertEqual(
      StatusLabel(cpuPercent: 0, pressurePercent: nil, availablePercent: 100).load, .clear)
  }

  func testModerateFromFortyCpuOrSeventyPercentPressure() {
    XCTAssertEqual(StatusLabel(cpuPercent: 40, pressurePercent: 10, availablePercent: 50).load, .moderate)
    XCTAssertEqual(StatusLabel(cpuPercent: 60, pressurePercent: 10, availablePercent: 50).load, .moderate)
    XCTAssertEqual(StatusLabel(cpuPercent: 75, pressurePercent: 10, availablePercent: 50).load, .moderate)

    XCTAssertEqual(StatusLabel(cpuPercent: 5, pressurePercent: 70, availablePercent: 50).load, .moderate)
    XCTAssertEqual(StatusLabel(cpuPercent: 5, pressurePercent: 89, availablePercent: 50).load, .moderate)
  }

  func testHeavyAboveSeventyFiveCpuOrNinetyPercentPressure() {
    XCTAssertEqual(StatusLabel(cpuPercent: 76, pressurePercent: 10, availablePercent: 50).load, .heavy)
    XCTAssertEqual(StatusLabel(cpuPercent: 100, pressurePercent: 10, availablePercent: 50).load, .heavy)

    XCTAssertEqual(StatusLabel(cpuPercent: 5, pressurePercent: 90, availablePercent: 50).load, .heavy)
    XCTAssertEqual(StatusLabel(cpuPercent: 5, pressurePercent: 100, availablePercent: 50).load, .heavy)
  }

  func testAvailableMemoryOnlyGradesTheDotWhereTheKernelReportsNoPressure() {
    // A macOS VM reports no pressure figure, so the dot falls back to what is still available.
    XCTAssertEqual(
      StatusLabel(cpuPercent: 5, pressurePercent: nil, availablePercent: 10).load, .clear)
    XCTAssertEqual(
      StatusLabel(cpuPercent: 5, pressurePercent: nil, availablePercent: 9.9).load, .moderate)
    XCTAssertEqual(
      StatusLabel(cpuPercent: 5, pressurePercent: nil, availablePercent: 4.9).load, .heavy)
  }

  func testPressureDecidesOverAvailableWhenBothAreKnown() {
    // 8% available graded moderate on the old basis. 20% pressure says the kernel is comfortable,
    // and 8% available is just a machine holding a large resident model, the normal state here.
    XCTAssertEqual(StatusLabel(cpuPercent: 5, pressurePercent: 20, availablePercent: 8).load, .clear)
  }

  func testTheTextKeepsTheUsedFigureWhileTheDotReadsPressure() {
    // The label reports usage because that is what a reader expects to see; the dot reports pressure,
    // and the two legitimately disagree on a machine with a large resident model.
    let sample = Sample.fixture(
      cpuScaledRatio: 0.12,
      memory: .init(
        ramTotal: 100, ramUsage: 88, ramAvailable: 15, swapTotal: 0, swapUsage: 0,
        pressureLevel: 0, pressurePercent: 18))

    XCTAssertEqual(StatusLabel(sample: sample).text, "CPU 12%  MEM 88%")
    XCTAssertEqual(StatusLabel(sample: sample).load, .clear, "18% pressure is not a colour")
  }

  func testTheCompactFormDropsTheMemoryFromTheTextButNotFromTheDot() {
    let sample = Sample.fixture(
      cpuScaledRatio: 0.12,
      memory: .init(
        ramTotal: 100, ramUsage: 47, ramAvailable: 40, swapTotal: 0, swapUsage: 0,
        pressurePercent: 12))

    XCTAssertEqual(StatusLabel(sample: sample).text, "CPU 12%  MEM 47%")
    XCTAssertEqual(StatusLabel(sample: sample, compact: true).text, "12%")
    XCTAssertEqual(StatusLabel(sample: sample, compact: true).load, .clear)

    // Past the kernel's own red line: heavy, whatever the text shows.
    let squeezed = Sample.fixture(
      cpuScaledRatio: 0.12,
      memory: .init(
        ramTotal: 100, ramUsage: 96, ramAvailable: 2, swapTotal: 0, swapUsage: 0,
        pressureLevel: 1, pressurePercent: 94))
    XCTAssertEqual(StatusLabel(sample: squeezed, compact: true).text, "12%")
    XCTAssertEqual(StatusLabel(sample: squeezed, compact: true).load, .heavy)
  }

  func testLoadFromASampleUsesItsCpuAndItsPressure() {
    let busyCpu = Sample.fixture(
      cpuScaledRatio: 0.42,
      memory: .init(
        ramTotal: 100, ramUsage: 30, ramAvailable: 60, swapTotal: 0, swapUsage: 0,
        pressurePercent: 5))
    XCTAssertEqual(StatusLabel(sample: busyCpu).load, .moderate, "the CPU is over 40%")
    XCTAssertEqual(StatusLabel(sample: busyCpu).text, "CPU 42%  MEM 30%")

    let outOfMemory = Sample.fixture(
      cpuScaledRatio: 0.05,
      memory: .init(
        ramTotal: 100, ramUsage: 95, ramAvailable: 4, swapTotal: 0, swapUsage: 0,
        pressureLevel: 2, pressurePercent: 95))
    XCTAssertEqual(StatusLabel(sample: outOfMemory).load, .heavy, "95% pressure on an idle CPU")

    // Without the kernel's figure, an idle CPU and 4% available is still heavy.
    let noPressureFigure = Sample.fixture(
      cpuScaledRatio: 0.05,
      memory: .init(ramTotal: 100, ramUsage: 95, ramAvailable: 4, swapTotal: 0, swapUsage: 0))
    XCTAssertEqual(StatusLabel(sample: noPressureFigure).load, .heavy)
  }
}
