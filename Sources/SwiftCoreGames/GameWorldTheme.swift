// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Canonical 3-world seasonal theme catalog shared across Apple, Linux, and Web targets.
public enum GameWorldTheme: Int, CaseIterable, Codable, Sendable {
  case pumpkinRaid = 0
  case snowmanDodge = 1
  case uglyDuckling = 2
  case tuxArctic = 3

  /// Clamps an arbitrary persisted integer into a valid `GameWorldTheme`.
  public static func clamped(_ rawValue: Int) -> GameWorldTheme {
    switch min(3, max(0, rawValue)) {
    case 1: .snowmanDodge
    case 2: .uglyDuckling
    case 3: .tuxArctic
    default: .pumpkinRaid
    }
  }

  /// Uppercase display title for HUDs and Settings cards.
  public var displayName: String {
    switch self {
    case .pumpkinRaid: "PUMPKIN RAID"
    case .snowmanDodge: "SNOWMAN DODGE"
    case .uglyDuckling: "UGLY DUCKLING"
    case .tuxArctic: "TUX ARCTIC"
    }
  }

  /// Seasonal label for UI badges.
  public var seasonName: String {
    switch self {
    case .pumpkinRaid: "HALLOWEEN"
    case .snowmanDodge: "WINTER"
    case .uglyDuckling: "SPRING"
    case .tuxArctic: "ARCTIC"
    }
  }

  /// Whether this world is unlocked for free by default to showcase Twoofy.
  public var isFreeByDefault: Bool {
    self == .tuxArctic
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
  public let mode: ArcadeMode
  public let targetScore: Int

  public var summary: String {
    "DAILY CHALLENGE: \(targetScore)+ IN \(world.displayName) (\(mode.rawValue.uppercased()))"
  }

  public static func forDay(_ dayIndex: Int) -> DailyChallengeSpec {
    let safeDay = max(0, dayIndex)
    let seed = UInt64(safeDay) &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    let worlds = GameWorldTheme.allCases
    let modes = ArcadeMode.allCases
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

/// Seasonal collectible sticker unlocked by total slices across worlds.
public struct StickerItem: Equatable, Hashable, Sendable {
  public let id: String
  public let title: String
  public let world: GameWorldTheme
  public let requiredSlices: Int

  public init(id: String, title: String, world: GameWorldTheme, requiredSlices: Int) {
    self.id = id
    self.title = title
    self.world = world
    self.requiredSlices = requiredSlices
  }
}

/// Twelve seasonal collectibles across Halloween, Winter, and Spring.
public enum StickerCatalog {
  public static let all: [StickerItem] = [
    StickerItem(
      id: "candy-corn-crown", title: "CANDY CORN CROWN", world: .pumpkinRaid, requiredSlices: 10),
    StickerItem(
      id: "boo-lantern", title: "BOO LANTERN", world: .pumpkinRaid, requiredSlices: 30),
    StickerItem(
      id: "ectoplasm-blade", title: "ECTOPLASM BLADE", world: .pumpkinRaid, requiredSlices: 75),
    StickerItem(
      id: "spectral-crown", title: "SPECTRAL CROWN", world: .pumpkinRaid, requiredSlices: 150),
    StickerItem(
      id: "frosty-top-hat", title: "SNOWMAN HAT", world: .snowmanDodge, requiredSlices: 20),
    StickerItem(
      id: "peppermint-cane", title: "PEPPERMINT CANE", world: .snowmanDodge, requiredSlices: 50),
    StickerItem(
      id: "aurora-scarf", title: "AURORA SCARF", world: .snowmanDodge, requiredSlices: 100),
    StickerItem(
      id: "blizzard-star", title: "BLIZZARD STAR", world: .snowmanDodge, requiredSlices: 200),
    StickerItem(
      id: "golden-duckling", title: "GOLDEN DUCKLING", world: .uglyDuckling, requiredSlices: 25),
    StickerItem(
      id: "lily-pad-badge", title: "LILY PAD BADGE", world: .uglyDuckling, requiredSlices: 60),
    StickerItem(
      id: "painted-egg", title: "PAINTED EGG", world: .uglyDuckling, requiredSlices: 120),
    StickerItem(
      id: "royal-swan-feather", title: "ROYAL SWAN FEATHER", world: .uglyDuckling,
      requiredSlices: 250),
  ]

  public static func unlocked(totalSlices: Int) -> [StickerItem] {
    all.filter { totalSlices >= $0.requiredSlices }
  }

  public static func newlyUnlocked(previousSlices: Int, currentSlices: Int) -> [StickerItem] {
    all.filter { $0.requiredSlices > previousSlices && $0.requiredSlices <= currentSlices }
  }
}

/// Deterministic App Store Kids Category parental gate math challenge.
public struct ParentalGateChallenge: Equatable, Sendable {
  public let prompt: String
  public let answer: Int

  public static func make(seed: UInt64) -> ParentalGateChallenge {
    let lhs = 11 + Int(seed % 9)
    let rhs = 6 + Int((seed / 9) % 8)
    return ParentalGateChallenge(prompt: "\(lhs) + \(rhs) = ?", answer: lhs + rhs)
  }

  public func verify(_ candidate: Int) -> Bool {
    candidate == answer
  }
}

/// Shared split-arena Local 2P Duel score tracker across Apple, Linux, and Web.
public struct DuelScoreState: Equatable, Codable, Sendable {
  public private(set) var p1Score: Int
  public private(set) var p2Score: Int

  public init(p1Score: Int = 0, p2Score: Int = 0) {
    self.p1Score = p1Score
    self.p2Score = p2Score
  }

  public mutating func recordPoints(normalizedX: Double, points: Int) {
    if normalizedX < 0.5 {
      p1Score = max(0, p1Score + points)
    } else {
      p2Score = max(0, p2Score + points)
    }
  }

  public var winnerSummary: String {
    if p1Score > p2Score {
      return "P1 WINS! \(p1Score) - \(p2Score)"
    } else if p2Score > p1Score {
      return "P2 WINS! \(p2Score) - \(p1Score)"
    }
    return "TIE GAME! \(p1Score) - \(p2Score)"
  }
}
