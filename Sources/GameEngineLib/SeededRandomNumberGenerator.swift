import SwiftCore

/// A reproducible SplitMix64 generator backed by `SwiftCore.SeededRandomNumberGenerator`.
public struct SeededRandomNumberGenerator: RandomNumberGenerator, Sendable {
  private var inner: SwiftCore.SeededRandomNumberGenerator
  public init(seed: UInt64) { inner = SwiftCore.SeededRandomNumberGenerator(seed: seed) }

  public mutating func next() -> UInt64 {
    inner.next()
  }

  /// Uses an explicitly 64-bit denominator (wasm32-safe via `SwiftCore`).
  public mutating func unitInterval() -> Double {
    inner.nextDouble()
  }

  public mutating func value(in range: ClosedRange<Double>) -> Double {
    range.lowerBound + unitInterval() * (range.upperBound - range.lowerBound)
  }

  public mutating func integer(in range: Range<Int>) -> Int {
    precondition(!range.isEmpty)
    return range.lowerBound + Int(next() % UInt64(range.count))
  }
}
