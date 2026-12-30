/// The combo after one hit.
public struct ComboResult: Equatable, Sendable {
  /// Hits in the combo, including this one.
  public let count: Int
  /// Bonus points the hit earned; 0 for the first hit.
  public let bonus: Int
}

/// Counts hits that follow each other quickly.
public struct ComboTracker: Equatable, Sendable {
  /// Hits in the current combo.
  public private(set) var count = 0
  /// Longest gap between two hits of one combo, in seconds.
  public let window: Double
  private var lastHitTime: Double?

  /// Creates a tracker with no combo running.
  public init(window: Double = 1.8) { self.window = window }

  /// Records a hit at `time`, in seconds, and returns the combo it belongs to.
  public mutating func registerHit(at time: Double) -> ComboResult {
    if let lastHitTime, time - lastHitTime <= window { count += 1 } else { count = 1 }
    lastHitTime = time
    return ComboResult(count: count, bonus: count >= 2 ? min(count, 10) * 5 : 0)
  }

  /// Ends the current combo.
  public mutating func breakCombo() {
    count = 0
    lastHitTime = nil
  }
}
