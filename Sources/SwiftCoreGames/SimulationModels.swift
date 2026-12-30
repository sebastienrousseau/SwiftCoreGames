/// A point or direction. Positions run from 0 to 1 across the playfield.
public struct Vector2: Equatable, Codable, Sendable {
  /// Horizontal part, growing to the right.
  public var x: Double
  /// Vertical part, growing downwards.
  public var y: Double

  /// Creates a vector.
  public init(x: Double, y: Double) {
    self.x = x
    self.y = y
  }

  /// The zero vector.
  public static let zero = Vector2(x: 0, y: 0)

  /// Length of the vector.
  public var length: Double { (x * x + y * y).squareRoot() }

  /// The vector scaled to length 1, or `fallback` when it is too short to scale.
  public func normalized(or fallback: Vector2 = .zero) -> Vector2 {
    let magnitude = length
    guard magnitude > 0.000_001 else { return fallback }
    return Vector2(x: x / magnitude, y: y / magnitude)
  }
}

/// A way to play a raid.
public enum GameMode: String, CaseIterable, Hashable, Codable, Sendable {
  /// Waves that get harder; a missed pumpkin costs a life.
  case classicRaid
  /// Sixty seconds to score as much as possible.
  case moonRush
  /// Relaxed play: hits cost no lives.
  case spiritZen
  /// One seed a day, the same for everyone.
  case dailyHaunt
  /// Many armoured pumpkins that take two hits.
  case bossRaid
}

/// How a pumpkin reacts to a hit.
public enum PumpkinKind: String, Codable, Sendable {
  /// Destroyed by one hit.
  case target
  /// Takes more than one hit.
  case armored
  /// Costs a life when hit.
  case cursed
}

/// The player's ghost.
public struct GhostState: Equatable, Codable, Sendable {
  /// Where the ghost is.
  public var position: Vector2
  /// Ticks until the next dash is allowed.
  public var dashCooldownTicks: Int

  /// Creates a ghost, by default near the bottom centre.
  public init(position: Vector2 = Vector2(x: 0.5, y: 0.82), dashCooldownTicks: Int = 0) {
    self.position = position
    self.dashCooldownTicks = max(0, dashCooldownTicks)
  }
}

/// A pumpkin in play.
public struct PumpkinState: Identifiable, Equatable, Codable, Sendable {
  public let id: Int
  /// Where the pumpkin is.
  public var position: Vector2
  /// Movement per second.
  public var velocity: Vector2
  /// Radius used for hits.
  public let radius: Double
  /// Its size and speed class.
  public let archetype: PumpkinArchetype
  /// How it reacts to a hit.
  public let kind: PumpkinKind
  /// Hits left before it is destroyed.
  public var hitPoints: Int
  /// Whether its near-miss bonus has been paid.
  public var nearMissAwarded: Bool

  /// Creates a pumpkin.
  public init(
    id: Int,
    position: Vector2,
    velocity: Vector2,
    radius: Double,
    archetype: PumpkinArchetype,
    kind: PumpkinKind = .target,
    hitPoints: Int = 1,
    nearMissAwarded: Bool = false
  ) {
    self.id = id
    self.position = position
    self.velocity = velocity
    self.radius = radius
    self.archetype = archetype
    self.kind = kind
    self.hitPoints = max(1, hitPoints)
    self.nearMissAwarded = nearMissAwarded
  }
}

/// A sweet the ghost can collect.
public struct PickupState: Identifiable, Equatable, Codable, Sendable {
  public let id: Int
  /// Index into `GameRules.sweetScores`.
  public let kind: Int
  /// Where the sweet is.
  public var position: Vector2
  /// Fall speed per second.
  public let speed: Double
  /// The power it gives, if any.
  public let specialPower: SpecialPowerKind?

  /// Creates a sweet.
  public init(
    id: Int,
    kind: Int,
    position: Vector2,
    speed: Double,
    specialPower: SpecialPowerKind? = nil
  ) {
    self.id = id
    self.kind = kind
    self.position = position
    self.speed = max(0, speed)
    self.specialPower = specialPower
  }
}

/// Counts of what happened in a run.
public struct SessionStatistics: Equatable, Codable, Sendable {
  /// Pumpkins destroyed.
  public var destroyed = 0
  /// Pumpkins that passed without contact.
  public var avoided = 0
  /// Hits taken.
  public var collisions = 0
  /// Near misses rewarded.
  public var nearMisses = 0
  /// Longest combo.
  public var bestCombo = 0

  /// Creates statistics, by default all zero.
  public init(
    destroyed: Int = 0,
    avoided: Int = 0,
    collisions: Int = 0,
    nearMisses: Int = 0,
    bestCombo: Int = 0
  ) {
    self.destroyed = max(0, destroyed)
    self.avoided = max(0, avoided)
    self.collisions = max(0, collisions)
    self.nearMisses = max(0, nearMisses)
    self.bestCombo = max(0, bestCombo)
  }
}

/// The complete state of a run at one tick.
public struct GameState: Equatable, Codable, Sendable {
  /// Rules version the state belongs to.
  public let rulesVersion: Int
  /// Seed of the run.
  public let seed: UInt64
  /// Mode of the run.
  public let mode: GameMode
  /// Ticks since the run began.
  public var tick: UInt64
  /// Whether the run is paused.
  public var isPaused: Bool
  /// The player's ghost.
  public var ghost: GhostState
  /// Pumpkins in play.
  public var pumpkins: [PumpkinState]
  /// The sweet in play, if any.
  public var pickup: PickupState?
  /// Score, lives and charges.
  public var session: GameSession
  /// Counts of what has happened.
  public var statistics: SessionStatistics
  /// Waves started so far.
  public var waveIndex: Int
  /// Ticks of frenzy left.
  public var frenzyTicksRemaining: Int
  /// Ticks left in a timed mode; `nil` when the mode has no clock.
  public var remainingTicks: Int?
  /// Whether the clock ran out.
  public var hasEnded: Bool
  /// Ticks counted toward the next slice charge.
  public var sliceRechargeProgressTicks: Int
  /// Ticks counted toward the next shriek charge.
  public var shriekRechargeProgressTicks: Int

  /// Creates a state; counters below zero are raised to zero.
  public init(
    rulesVersion: Int,
    seed: UInt64,
    mode: GameMode,
    tick: UInt64 = 0,
    isPaused: Bool = false,
    ghost: GhostState = GhostState(),
    pumpkins: [PumpkinState] = [],
    pickup: PickupState? = nil,
    session: GameSession = GameSession(),
    statistics: SessionStatistics = SessionStatistics(),
    waveIndex: Int = 0,
    frenzyTicksRemaining: Int = 0,
    remainingTicks: Int? = nil,
    hasEnded: Bool = false,
    sliceRechargeProgressTicks: Int = 0,
    shriekRechargeProgressTicks: Int = 0
  ) {
    self.rulesVersion = rulesVersion
    self.seed = seed
    self.mode = mode
    self.tick = tick
    self.isPaused = isPaused
    self.ghost = ghost
    self.pumpkins = pumpkins
    self.pickup = pickup
    self.session = session
    self.statistics = statistics
    self.waveIndex = max(0, waveIndex)
    self.frenzyTicksRemaining = max(0, frenzyTicksRemaining)
    self.remainingTicks = remainingTicks.map { max(0, $0) }
    self.hasEnded = hasEnded
    self.sliceRechargeProgressTicks = max(0, sliceRechargeProgressTicks)
    self.shriekRechargeProgressTicks = max(0, shriekRechargeProgressTicks)
  }

  /// Whether the run is over, by the clock or by losing every life.
  public var isGameOver: Bool { hasEnded || session.isGameOver }
}

/// Something that happened in a tick, for the renderer to show.
public enum GameEvent: Equatable, Codable, Sendable {
  /// A pumpkin came into play.
  case spawned(id: Int, archetype: PumpkinArchetype)
  /// A pumpkin passed and scored.
  case avoided(id: Int, points: Int)
  /// The ghost was hit, or a pumpkin was missed in classic mode.
  case damaged(id: Int, remainingLives: Int)
  /// The ghost dashed.
  case dashed(from: Vector2, to: Vector2)
  /// A pumpkin was destroyed; `points` includes the combo bonus.
  case destroyed(id: Int, combo: Int, points: Int)
  /// A pumpkin was hit and is still in play.
  case armoredHit(id: Int, remainingHitPoints: Int)
  /// A cursed pumpkin was hit.
  case cursedTriggered(id: Int, remainingLives: Int)
  /// A pumpkin passed close by and paid a bonus.
  case nearMiss(id: Int, points: Int)
  /// A sweet came into play.
  case pickupSpawned(id: Int, kind: Int)
  /// A sweet was collected.
  case pickupCollected(id: Int, kind: Int, points: Int)
  /// A sweet fell out of play.
  case pickupMissed(id: Int)
  /// A wave began.
  case waveStarted(index: Int, pattern: WavePattern)
  /// A frenzy began.
  case frenzyStarted(durationTicks: Int)
  /// One life is left.
  case lastChance
  /// The ghost shrieked.
  case shrieked(origin: Vector2, destroyedCount: Int)
  /// The run was paused.
  case paused
  /// The run was resumed.
  case resumed
  /// The run ended.
  case gameOver(score: Int)
}

/// Tuning values of a simulation. Distances are shares of the playfield.
public struct SimulationConfiguration: Equatable, Codable, Sendable {
  /// Ticks in one second of play.
  public var ticksPerSecond: Int
  /// Pumpkins kept in play.
  public var targetPumpkinCount: Int
  /// Ghost speed per second.
  public var movementSpeed: Double
  /// Length of a dash.
  public var dashDistance: Double
  /// Ticks between two dashes.
  public var dashCooldownTicks: Int
  /// Radius of the ghost used for hits.
  public var ghostRadius: Double
  /// Reach of a shriek.
  public var shriekRadius: Double
  /// Ticks a player is given to react when waves are checked for safety.
  public var minimumReactionTicks: Int
  /// Extra distance within which a pass counts as a near miss.
  public var nearMissDistance: Double
  /// Combo that starts a frenzy.
  public var frenzyComboThreshold: Int
  /// Length of a frenzy in ticks.
  public var frenzyDurationTicks: Int
  /// Ticks between two slice recharges.
  public var sliceRechargeIntervalTicks: Int
  /// Ticks between two shriek recharges.
  public var shriekRechargeIntervalTicks: Int
  /// Factor on pumpkin speed, from 0.5 to 1.5.
  public var difficultyScale: Double

  /// Creates a configuration; out-of-range values are clamped.
  public init(
    ticksPerSecond: Int = 60,
    targetPumpkinCount: Int = GameRules.enemyCount,
    movementSpeed: Double = 0.72,
    dashDistance: Double = 0.28,
    dashCooldownTicks: Int = 24,
    ghostRadius: Double = 0.04,
    shriekRadius: Double = 0.26,
    minimumReactionTicks: Int = 36,
    nearMissDistance: Double = 0.035,
    frenzyComboThreshold: Int = 6,
    frenzyDurationTicks: Int = 360,
    sliceRechargeIntervalTicks: Int = 360,
    shriekRechargeIntervalTicks: Int = 180,
    difficultyScale: Double = 1
  ) {
    self.ticksPerSecond = max(1, ticksPerSecond)
    self.targetPumpkinCount = max(0, targetPumpkinCount)
    self.movementSpeed = max(0, movementSpeed)
    self.dashDistance = max(0, dashDistance)
    self.dashCooldownTicks = max(0, dashCooldownTicks)
    self.ghostRadius = max(0.001, ghostRadius)
    self.shriekRadius = max(0, shriekRadius)
    self.minimumReactionTicks = max(0, minimumReactionTicks)
    self.nearMissDistance = max(0, nearMissDistance)
    self.frenzyComboThreshold = max(2, frenzyComboThreshold)
    self.frenzyDurationTicks = max(1, frenzyDurationTicks)
    self.sliceRechargeIntervalTicks = max(1, sliceRechargeIntervalTicks)
    self.shriekRechargeIntervalTicks = max(1, shriekRechargeIntervalTicks)
    self.difficultyScale = min(1.5, max(0.5, difficultyScale))
  }

  /// The values the game ships with.
  public static let standard = SimulationConfiguration()
}
