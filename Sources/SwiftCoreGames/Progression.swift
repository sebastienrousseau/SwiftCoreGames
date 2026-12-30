/// What a finished run contributes to the player's progress.
public struct RunSummary: Equatable, Codable, Sendable {
  /// Mode that was played.
  public let mode: GameMode
  /// Final score.
  public let score: Int
  /// Counts of what happened in the run.
  public let statistics: SessionStatistics
  /// Length of the run in ticks.
  public let durationTicks: UInt64
  /// Digest that lets the run be checked against its replay.
  public let replayDigest: UInt64
  /// Whether assist mode was on.
  public let assisted: Bool

  /// Creates a summary of a finished run.
  public init(
    mode: GameMode,
    score: Int,
    statistics: SessionStatistics,
    durationTicks: UInt64,
    replayDigest: UInt64,
    assisted: Bool
  ) {
    self.mode = mode
    self.score = max(0, score)
    self.statistics = statistics
    self.durationTicks = durationTicks
    self.replayDigest = replayDigest
    self.assisted = assisted
  }
}

/// What a mission counts.
public enum MissionMetric: String, Codable, Sendable {
  /// Best score in a single run.
  case score
  /// Pumpkins destroyed across runs.
  case pumpkinsDestroyed
  /// Near misses across runs.
  case nearMisses
  /// Best combo in a single run.
  case bestCombo
  /// Runs finished.
  case runsCompleted
}

/// A goal and its reward.
public struct MissionDefinition: Identifiable, Equatable, Codable, Sendable {
  public let id: String
  /// Name shown to the player.
  public let title: String
  /// What the mission counts.
  public let metric: MissionMetric
  /// Value that completes the mission.
  public let target: Int
  /// Ectoplasm paid on completion.
  public let rewardEctoplasm: Int

  /// Creates a mission.
  public init(id: String, title: String, metric: MissionMetric, target: Int, rewardEctoplasm: Int) {
    self.id = id
    self.title = title
    self.metric = metric
    self.target = max(1, target)
    self.rewardEctoplasm = max(0, rewardEctoplasm)
  }
}

/// The player's progress on one mission.
public struct MissionStatus: Identifiable, Equatable, Codable, Sendable {
  public let id: String
  /// Value reached so far.
  public var progress: Int
  /// Whether the reward has been paid.
  public var isClaimed: Bool

  /// Creates a status, by default not started.
  public init(id: String, progress: Int = 0, isClaimed: Bool = false) {
    self.id = id
    self.progress = max(0, progress)
    self.isClaimed = isClaimed
  }
}

/// An item that changes how the game looks, not how it plays.
public struct CosmeticItem: Identifiable, Equatable, Codable, Sendable {
  /// The part of the game an item changes.
  public enum Category: String, Codable, Sendable {
    /// The ghost itself.
    case ghost
    /// What the ghost leaves behind.
    case trail
    /// The glow around the ghost.
    case aura
  }

  public let id: String
  /// Name shown to the player.
  public let name: String
  /// What the item changes.
  public let category: Category
  /// Level that unlocks the item.
  public let unlockLevel: Int

  /// Creates an item.
  public init(id: String, name: String, category: Category, unlockLevel: Int) {
    self.id = id
    self.name = name
    self.category = category
    self.unlockLevel = max(1, unlockLevel)
  }
}

/// Everything the player has earned, as it is saved.
public struct PlayerProgress: Equatable, Codable, Sendable {
  /// Experience earned in total.
  public var experience: Int
  /// Ectoplasm, the currency for rewards.
  public var ectoplasm: Int
  /// Runs finished.
  public var totalRuns: Int
  /// Best score in each mode.
  public var bestScores: [GameMode: Int]
  /// Identifiers of the cosmetics unlocked.
  public var unlockedCosmeticIDs: Set<String>
  /// Identifier of the ghost in use.
  public var equippedGhostID: String
  /// Identifier of the trail in use.
  public var equippedTrailID: String
  /// Progress on every mission.
  public var missionStatuses: [MissionStatus]

  /// Creates progress; the defaults are those of a new player.
  public init(
    experience: Int = 0,
    ectoplasm: Int = 0,
    totalRuns: Int = 0,
    bestScores: [GameMode: Int] = [:],
    unlockedCosmeticIDs: Set<String> = ["ghost.classic", "trail.moonlight"],
    equippedGhostID: String = "ghost.classic",
    equippedTrailID: String = "trail.moonlight",
    missionStatuses: [MissionStatus] = ProgressionCatalog.missions.map { MissionStatus(id: $0.id) }
  ) {
    self.experience = max(0, experience)
    self.ectoplasm = max(0, ectoplasm)
    self.totalRuns = max(0, totalRuns)
    self.bestScores = bestScores
    self.unlockedCosmeticIDs = unlockedCosmeticIDs
    self.equippedGhostID = equippedGhostID
    self.equippedTrailID = equippedTrailID
    self.missionStatuses = missionStatuses
  }

  /// Level reached; each level takes 500 experience.
  public var level: Int { 1 + experience / 500 }
  /// Experience gained since the current level began.
  public var experienceWithinLevel: Int { experience % 500 }
}

/// What one run changed.
public struct ProgressionUpdate: Equatable, Codable, Sendable {
  /// Experience the run earned.
  public let experienceAwarded: Int
  /// Ectoplasm the run earned, including mission rewards.
  public let ectoplasmAwarded: Int
  /// Levels gained by the run.
  public let levelsGained: Int
  /// Identifiers of cosmetics the run unlocked.
  public let newlyUnlockedCosmeticIDs: [String]
  /// Identifiers of missions the run completed.
  public let completedMissionIDs: [String]
  /// Whether the run beat the best score of its mode.
  public let isNewBest: Bool
}

/// The missions and cosmetics the game ships with.
public enum ProgressionCatalog {
  /// Every mission, in the order shown.
  public static let missions = [
    MissionDefinition(
      id: "mission.destroy.25",
      title: "Dash through 25 pumpkins",
      metric: .pumpkinsDestroyed,
      target: 25,
      rewardEctoplasm: 100
    ),
    MissionDefinition(
      id: "mission.near.5",
      title: "Thread 5 near misses",
      metric: .nearMisses,
      target: 5,
      rewardEctoplasm: 125
    ),
    MissionDefinition(
      id: "mission.combo.8",
      title: "Reach an 8-hit combo",
      metric: .bestCombo,
      target: 8,
      rewardEctoplasm: 150
    ),
    MissionDefinition(
      id: "mission.score.5000",
      title: "Score 5,000 in one raid",
      metric: .score,
      target: 5_000,
      rewardEctoplasm: 200
    ),
    MissionDefinition(
      id: "mission.runs.10",
      title: "Complete 10 raids",
      metric: .runsCompleted,
      target: 10,
      rewardEctoplasm: 250
    ),
  ]

  /// Every cosmetic, in the order shown.
  public static let cosmetics = [
    CosmeticItem(id: "ghost.classic", name: "Moon Ghost", category: .ghost, unlockLevel: 1),
    CosmeticItem(id: "trail.moonlight", name: "Moonlight", category: .trail, unlockLevel: 1),
    CosmeticItem(id: "trail.ember", name: "Pumpkin Ember", category: .trail, unlockLevel: 2),
    CosmeticItem(id: "ghost.frost", name: "Frost Phantom", category: .ghost, unlockLevel: 3),
    CosmeticItem(id: "aura.frenzy", name: "Frenzy Aura", category: .aura, unlockLevel: 4),
    CosmeticItem(id: "trail.cursed", name: "Cursed Wake", category: .trail, unlockLevel: 5),
    CosmeticItem(id: "ghost.king", name: "Ghost King", category: .ghost, unlockLevel: 7),
  ]
}

/// Applies finished runs to a player's progress.
public enum ProgressionSystem {
  /// Adds one run to `progress` and returns what it changed.
  @discardableResult
  public static func apply(_ summary: RunSummary, to progress: inout PlayerProgress)
    -> ProgressionUpdate
  {
    let previousLevel = progress.level
    let previousBest = progress.bestScores[summary.mode] ?? 0
    let experience = max(20, summary.score / 20 + summary.statistics.destroyed * 2)
    let ectoplasm = max(5, summary.statistics.destroyed + summary.statistics.nearMisses * 3)
    progress.experience += experience
    progress.ectoplasm += ectoplasm
    progress.totalRuns += 1
    progress.bestScores[summary.mode] = max(previousBest, summary.score)

    var totalEctoplasmAwarded = ectoplasm
    var completed: [String] = []
    for definition in ProgressionCatalog.missions {
      guard let index = progress.missionStatuses.firstIndex(where: { $0.id == definition.id }),
        !progress.missionStatuses[index].isClaimed
      else { continue }
      let increment: Int
      switch definition.metric {
      case .score: increment = summary.score
      case .pumpkinsDestroyed: increment = summary.statistics.destroyed
      case .nearMisses: increment = summary.statistics.nearMisses
      case .bestCombo: increment = summary.statistics.bestCombo
      case .runsCompleted: increment = 1
      }
      if definition.metric == .score || definition.metric == .bestCombo {
        progress.missionStatuses[index].progress = max(
          progress.missionStatuses[index].progress,
          increment
        )
      } else {
        progress.missionStatuses[index].progress += increment
      }
      if progress.missionStatuses[index].progress >= definition.target {
        progress.missionStatuses[index].isClaimed = true
        progress.ectoplasm += definition.rewardEctoplasm
        totalEctoplasmAwarded += definition.rewardEctoplasm
        completed.append(definition.id)
      }
    }

    let unlocks = ProgressionCatalog.cosmetics.filter {
      $0.unlockLevel <= progress.level && !progress.unlockedCosmeticIDs.contains($0.id)
    }.map(\.id)
    progress.unlockedCosmeticIDs.formUnion(unlocks)
    return ProgressionUpdate(
      experienceAwarded: experience,
      ectoplasmAwarded: totalEctoplasmAwarded,
      levelsGained: progress.level - previousLevel,
      newlyUnlockedCosmeticIDs: unlocks,
      completedMissionIDs: completed,
      isNewBest: summary.score > previousBest
    )
  }
}
