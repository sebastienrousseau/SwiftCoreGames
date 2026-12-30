import SwiftCore

/// Size and speed class of a pumpkin.
public enum PumpkinArchetype: Int, CaseIterable, Codable, Sendable {
  /// Ordinary size and speed.
  case standard
  /// Small and fast.
  case swift
  /// Moves sideways as it falls.
  case drifting
  /// Large and slow.
  case heavy
}

/// Where and how one pumpkin enters.
public struct SpawnPlan: Equatable, Codable, Sendable {
  /// Horizontal position, from 0 to 1.
  public let horizontalPosition: Double
  /// Extra height above the screen, in points of the original layout.
  public let verticalOffset: Double
  /// Fall speed, in points per second of the original layout.
  public let speed: Double
  /// Sideways speed, in points per second of the original layout.
  public let horizontalDrift: Double
  /// Size relative to the standard pumpkin.
  public let scale: Double
  /// Seconds each animation frame is shown.
  public let animationRate: Double
  /// Class of the pumpkin.
  public let archetype: PumpkinArchetype

  /// Creates a plan.
  public init(
    horizontalPosition: Double, verticalOffset: Double, speed: Double,
    horizontalDrift: Double, scale: Double, animationRate: Double,
    archetype: PumpkinArchetype
  ) {
    self.horizontalPosition = horizontalPosition
    self.verticalOffset = verticalOffset
    self.speed = speed
    self.horizontalDrift = horizontalDrift
    self.scale = scale
    self.animationRate = animationRate
    self.archetype = archetype
  }
}

/// Produces fair, unpredictable spawns without repeating the same screen lane.
public struct SpawnDirector: Sendable {
  private var random: SwiftCore.SeededRandomNumberGenerator
  private var previousLane: Int?
  private var laneBag: [Int] = []
  private let laneCount = 7

  /// Creates a director whose plans are fixed by `seed`.
  public init(seed: UInt64) { random = SwiftCore.SeededRandomNumberGenerator(seed: seed) }

  /// Plans the next pumpkin; both arguments raise the difficulty.
  public mutating func nextPlan(elapsedTime: Double, score: Int) -> SpawnPlan {
    let progress = min(1, max(elapsedTime / 150, Double(score) / 25_000))
    let lane = nextLane()
    previousLane = lane
    let laneWidth = 0.82 / Double(laneCount)
    let jitter = Double.random(in: (-laneWidth * 0.32)...(laneWidth * 0.32), using: &random)
    let horizontal = 0.09 + (Double(lane) + 0.5) * laneWidth + jitter
    let archetype = chooseArchetype(progress: progress)
    let baseSpeed = Double.random(in: 78...126, using: &random) * (1 + progress * 0.72)
    let attributes: (speed: Double, drift: Double, scale: Double)
    switch archetype {
    case .standard:
      attributes = (
        baseSpeed,
        Double.random(in: -12...12, using: &random),
        Double.random(in: 0.92...1.08, using: &random)
      )
    case .swift:
      attributes = (
        baseSpeed * 1.32,
        Double.random(in: -18...18, using: &random),
        Double.random(in: 0.78...0.94, using: &random)
      )
    case .drifting:
      attributes = (
        baseSpeed * 0.92,
        Double.random(in: -48...48, using: &random),
        Double.random(in: 0.9...1.05, using: &random)
      )
    case .heavy:
      attributes = (
        baseSpeed * 0.78,
        Double.random(in: -8...8, using: &random),
        Double.random(in: 1.1...1.28, using: &random)
      )
    }
    return SpawnPlan(
      horizontalPosition: horizontal,
      verticalOffset: Double.random(in: 0...210, using: &random), speed: attributes.speed,
      horizontalDrift: attributes.drift, scale: attributes.scale,
      animationRate: Double.random(in: 0.12...0.23, using: &random), archetype: archetype)
  }

  /// Uses every lane once in a shuffled order before refilling the bag. This
  /// preserves unpredictability while preventing visually repetitive clusters.
  private mutating func nextLane() -> Int {
    if laneBag.isEmpty {
      laneBag = Array(0..<laneCount)
      for index in stride(from: laneBag.count - 1, through: 1, by: -1) {
        laneBag.swapAt(index, Int.random(in: 0..<(index + 1), using: &random))
      }
      if laneBag.last == previousLane,
        let replacement = laneBag.firstIndex(where: { $0 != previousLane })
      {
        laneBag.swapAt(replacement, laneBag.count - 1)
      }
    }
    return laneBag.removeLast()
  }

  private mutating func chooseArchetype(progress: Double) -> PumpkinArchetype {
    let roll = Double.random(in: 0..<1, using: &random)
    if progress > 0.25, roll < 0.18 { return .swift }
    if progress > 0.12, roll < 0.38 { return .drifting }
    if progress > 0.45, roll < 0.51 { return .heavy }
    return .standard
  }

  /// Seconds until the next sweet, between 2.6 and 6.2.
  public mutating func nextBonusDelay() -> Double { Double.random(in: 2.6...6.2, using: &random) }
  /// Picks one of `count` kinds of sweet.
  public mutating func nextBonusKind(count: Int) -> Int {
    Int.random(in: 0..<count, using: &random)
  }
  /// A random velocity for one particle of an effect.
  public mutating func particleVelocity() -> (x: Double, y: Double) {
    (Double.random(in: -85...85, using: &random), Double.random(in: -70...105, using: &random))
  }
}
