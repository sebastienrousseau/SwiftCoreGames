// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftCore

/// Temporary Fruit Ninja-inspired special abilities triggered by slicing glowing candies.
public enum SpecialPowerKind: String, CaseIterable, Codable, Sendable {
  /// Slows falling pumpkins and pauses the countdown clock in timed modes.
  case freeze
  /// Summons a cursed-free bonus wave of high-value pumpkins.
  case frenzy
  /// Doubles all points earned while active.
  case doubleScore

  /// Default duration in seconds before blade/dojo perks.
  public var baseDuration: Double {
    switch self {
    case .freeze: 5.0
    case .frenzy: 6.0
    case .doubleScore: 8.0
    }
  }
}

/// Unlockable blade styles with distinct gameplay perks.
public enum BladeStyle: String, CaseIterable, Codable, Sendable {
  /// Balanced classic starter blade.
  case classic
  /// Extends Freeze duration by 25%.
  case moonlightEdge
  /// Boosts critical hit probability from 10% to 20%.
  case emberKatana
  /// Deflects the first cursed pumpkin sliced in each run.
  case spiritFan

  /// Factor applied to the length of a freeze.
  public var freezeDurationMultiplier: Double {
    self == .moonlightEdge ? 1.25 : 1.0
  }

  /// Chance, from 0 to 1, that a slice is critical.
  public var criticalHitProbability: Double {
    self == .emberKatana ? 0.20 : 0.10
  }

  /// Cursed pumpkins the blade deflects without penalty in one run.
  public var initialCursedDeflections: Int {
    self == .spiritFan ? 1 : 0
  }
}

/// Unlockable dojo environments that pair with blades for visual and bonus synergy.
public enum StageTheme: String, CaseIterable, Codable, Sendable {
  /// The starting graveyard; 10 points per pumpkin in a combo.
  case graveyardMoon
  /// The lantern garden; 12 points per pumpkin in a combo.
  case autumnLantern
  /// The crystal crypt; 15 points per pumpkin in a combo.
  case crystalCrypt

  /// Points added per pumpkin when a swipe scores a combo.
  public var swipeComboBonusPerExtra: Int {
    switch self {
    case .graveyardMoon: 10
    case .autumnLantern: 12
    case .crystalCrypt: 15
    }
  }
}

/// Result of scoring a single fluid swipe across one or more pumpkins.
public struct SwipeScoreBreakdown: Equatable, Codable, Sendable {
  /// Pumpkins cut by the swipe.
  public let slicedCount: Int
  /// Points for the pumpkins themselves.
  public let basePoints: Int
  /// Points for cutting three or more at once.
  public let comboBonus: Int
  /// Points for critical slices.
  public let criticalBonus: Int
  /// Whether the total is doubled.
  public let isDoubleScore: Bool

  /// All points for the swipe, after any doubling.
  public var totalPoints: Int {
    let subtotal = basePoints + comboBonus + criticalBonus
    return isDoubleScore ? subtotal * 2 : subtotal
  }
}

/// Tracks active special power timers, blade/dojo perks, and cursed-pumpkin deflections.
public struct ArcadePowerState: Equatable, Codable, Sendable {
  /// The blade whose perks apply.
  public let blade: BladeStyle
  /// The stage whose combo bonus applies.
  public let dojo: StageTheme
  /// Seconds of freeze left.
  public private(set) var freezeRemaining: Double = 0
  /// Seconds of frenzy left.
  public private(set) var frenzyRemaining: Double = 0
  /// Seconds of double score left.
  public private(set) var doubleScoreRemaining: Double = 0
  /// Cursed pumpkins that can still be deflected.
  public private(set) var cursedDeflectionsRemaining: Int

  /// Creates a state with no power active and the blade's deflections available.
  public init(blade: BladeStyle = .classic, dojo: StageTheme = .graveyardMoon) {
    self.blade = blade
    self.dojo = dojo
    self.cursedDeflectionsRemaining = blade.initialCursedDeflections
  }

  /// Whether a freeze is active.
  public var isFrozen: Bool { freezeRemaining > 0 }
  /// Whether a frenzy is active.
  public var isFrenzy: Bool { frenzyRemaining > 0 }
  /// Whether double score is active.
  public var isDoubleScore: Bool { doubleScoreRemaining > 0 }

  /// Time scale multiplier applied to falling pumpkins and timers.
  public var timeScale: Double { isFrozen ? 0.45 : 1.0 }

  /// Activates a special power candy, applying blade duration perks.
  public mutating func activate(_ power: SpecialPowerKind) {
    switch power {
    case .freeze:
      freezeRemaining = max(freezeRemaining, power.baseDuration * blade.freezeDurationMultiplier)
    case .frenzy:
      frenzyRemaining = max(frenzyRemaining, power.baseDuration)
    case .doubleScore:
      doubleScoreRemaining = max(doubleScoreRemaining, power.baseDuration)
    }
  }

  /// Advances active power timers by `deltaTime` seconds.
  public mutating func advance(by deltaTime: Double) {
    guard deltaTime > 0, deltaTime.isFinite else { return }
    freezeRemaining = max(0, freezeRemaining - deltaTime)
    frenzyRemaining = max(0, frenzyRemaining - deltaTime)
    doubleScoreRemaining = max(0, doubleScoreRemaining - deltaTime)
  }

  /// Consumes a blade deflection shield when slicing a cursed pumpkin.
  /// Returns `true` when the cursed penalty is negated.
  public mutating func deflectCursedIfAvailable() -> Bool {
    guard cursedDeflectionsRemaining > 0 else { return false }
    cursedDeflectionsRemaining -= 1
    return true
  }

  /// Scores a fluid swipe with 3+ combo bonuses, deterministic +10 critical hits, and Double Score.
  public func scoreSwipe(
    slicedCount: Int,
    basePointsPerPumpkin: Int = 10,
    rng: inout SwiftCore.SeededRandomNumberGenerator
  ) -> SwipeScoreBreakdown {
    let count = max(0, slicedCount)
    let basePoints = count * max(0, basePointsPerPumpkin)
    let comboBonus = count >= 3 ? count * dojo.swipeComboBonusPerExtra : 0
    var criticalBonus = 0
    for _ in 0..<count {
      if rng.nextBool(probability: blade.criticalHitProbability) {
        criticalBonus += 10
      }
    }
    return SwipeScoreBreakdown(
      slicedCount: count,
      basePoints: basePoints,
      comboBonus: comboBonus,
      criticalBonus: criticalBonus,
      isDoubleScore: isDoubleScore
    )
  }
}
