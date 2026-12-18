// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Canonical 3-world seasonal theme catalog shared across Apple, Linux, and Web targets.
public enum GameWorldTheme: Int, CaseIterable, Codable, Sendable {
  case pumpkinRaid = 0
  case snowmanDodge = 1
  case uglyDuckling = 2

  /// Clamps an arbitrary persisted integer into a valid `GameWorldTheme`.
  public static func clamped(_ rawValue: Int) -> GameWorldTheme {
    switch min(2, max(0, rawValue)) {
    case 1: .snowmanDodge
    case 2: .uglyDuckling
    default: .pumpkinRaid
    }
  }

  /// Uppercase display title for HUDs and Settings cards.
  public var displayName: String {
    switch self {
    case .pumpkinRaid: "PUMPKIN RAID"
    case .snowmanDodge: "SNOWMAN DODGE"
    case .uglyDuckling: "UGLY DUCKLING"
    }
  }

  /// Seasonal label for UI badges.
  public var seasonName: String {
    switch self {
    case .pumpkinRaid: "HALLOWEEN"
    case .snowmanDodge: "WINTER"
    case .uglyDuckling: "SPRING"
    }
  }

  /// Returns the next world theme in cycle order.
  public func next() -> GameWorldTheme {
    Self.clamped((rawValue + 1) % Self.allCases.count)
  }
}

/// Shared player rank progression tiers computed from run score.
public enum PlayerRankTier: Sendable {
  /// Returns the player's earned rank title and the next milestone score.
  public static func tier(forScore score: Int) -> (title: String, nextTarget: Int) {
    switch score {
    case 500...: ("SHADOW LEGEND", 1000)
    case 250..<500: ("SPIRIT MASTER", 500)
    case 100..<250: ("HAUNTED APPRENTICE", 250)
    default: ("ROOKIE SLICER", 100)
    }
  }
}

/// Deterministic daily seeded challenge specification for retention loops.
public struct DailyChallengeSpec: Equatable, Sendable {
  public let dayIndex: Int
  public let seed: UInt64
  public let world: GameWorldTheme
  public let mode: FruitNinjaMode
  public let targetScore: Int

  public var summary: String {
    "DAILY CHALLENGE: \(targetScore)+ IN \(world.displayName) (\(mode.rawValue.uppercased()))"
  }

  public static func forDay(_ dayIndex: Int) -> DailyChallengeSpec {
    let safeDay = max(0, dayIndex)
    let seed = UInt64(safeDay) &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    let worlds = GameWorldTheme.allCases
    let modes = FruitNinjaMode.allCases
    let world = worlds[safeDay % worlds.count]
    let mode = modes[(safeDay / worlds.count) % modes.count]
    let targetScore = mode == .classic ? 180 + (safeDay % 5) * 30 : 320 + (safeDay % 5) * 40
    return DailyChallengeSpec(
      dayIndex: safeDay,
      seed: seed,
      world: world,
      mode: mode,
      targetScore: targetScore
    )
  }
}
