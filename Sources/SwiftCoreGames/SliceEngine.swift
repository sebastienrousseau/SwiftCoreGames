// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import SwiftCore

/// Authentic Fruit Ninja-style game modes.
public enum ArcadeMode: String, CaseIterable, Codable, Sendable {
  /// 3 lives (dropped fruit deducts a life) and bombs end the run immediately.
  case classic
  /// 90-second flow mode with no bombs and no drop penalties.
  case zen
  /// 60-second mode with Freeze, Frenzy, Double Score powers and bomb score penalties.
  case arcade

  /// Length of a run in seconds, or `nil` when it has no clock.
  public var durationSeconds: Double? {
    switch self {
    case .classic: nil
    case .zen: 90.0
    case .arcade: 60.0
    }
  }

  /// Lives at the start; 0 in modes that do not use lives.
  public var initialLives: Int {
    self == .classic ? 3 : 0
  }

  /// Whether bombs are thrown.
  public var allowsBombs: Bool {
    self != .zen
  }

  /// Whether power-ups are thrown.
  public var allowsPowers: Bool {
    self == .arcade
  }
}

/// Kind of object tossed into the arena.
public enum TossedItemKind: Equatable, Codable, Sendable {
  /// A pumpkin to slice.
  case target
  /// A bomb to avoid.
  case bomb
  /// A power-up that activates when sliced.
  case power(SpecialPowerKind)
}

/// Launch origin for multi-angle waves.
public enum LaunchOrigin: CaseIterable, Equatable, Codable, Sendable {
  /// Thrown up from below.
  case bottom
  /// Thrown in from the left.
  case leftSide
  /// Thrown in from the right.
  case rightSide
  /// Dropped in from above.
  case topDiagonal
}

/// A single tossed object with parabolic arc physics.
public struct TossedItem: Identifiable, Equatable, Codable, Sendable {
  public let id: Int
  /// What the object is.
  public let kind: TossedItemKind
  /// Which of the artwork variants to draw.
  public let variant: Int
  /// Where the object is.
  public var position: Vector2
  /// Movement per second.
  public var velocity: Vector2
  /// Rotation in radians.
  public var rotation: Double
  /// Rotation speed in radians per second.
  public let angularVelocity: Double
  /// Radius used for hits.
  public let radius: Double
  /// Whether it has been on screen; only then can it drop out.
  public var hasRisen: Bool
  /// Whether it has used its bounce off the pond.
  public var hasBounced: Bool
  /// Hits left before it is cut.
  public var hitPoints: Int
  /// Hits it started with; more than one marks a boss.
  public let maxHitPoints: Int
  /// Seconds before it can be hit again.
  public var hitCooldown: Double

  /// Creates an object; its starting hit points are also its maximum.
  public init(
    id: Int,
    kind: TossedItemKind,
    variant: Int = 0,
    position: Vector2,
    velocity: Vector2,
    rotation: Double = 0,
    angularVelocity: Double = 0,
    radius: Double = 0.055,
    hasRisen: Bool = false,
    hasBounced: Bool = false,
    hitPoints: Int = 1,
    hitCooldown: Double = 0
  ) {
    self.id = id
    self.kind = kind
    self.variant = variant
    self.position = position
    self.velocity = velocity
    self.rotation = rotation
    self.angularVelocity = angularVelocity
    self.radius = radius
    self.hasRisen = hasRisen
    self.hasBounced = hasBounced
    self.hitPoints = hitPoints
    self.maxHitPoints = hitPoints
    self.hitCooldown = hitCooldown
  }
}

/// Typed events emitted by `SliceEngine` so renderers can drive exact juice.
public enum SliceEvent: Equatable, Codable, Sendable {
  /// An object was cut, at `angle` radians.
  case sliced(id: Int, kind: TossedItemKind, position: Vector2, angle: Double, points: Int)
  /// A boss was hit and is still in play.
  case bossHit(id: Int, remainingHitPoints: Int, position: Vector2)
  /// Three or more pumpkins were cut together.
  case combo(count: Int, bonus: Int, position: Vector2)
  /// A slice was critical.
  case critical(id: Int, bonus: Int, position: Vector2)
  /// A bomb was cut; `fatal` when it ended the run.
  case bombSliced(id: Int, position: Vector2, fatal: Bool)
  /// A power-up took effect.
  case powerActivated(SpecialPowerKind, position: Vector2)
  /// A pumpkin fell out of play and cost a life.
  case dropped(id: Int, remainingLives: Int)
  /// An object hit the ghost.
  case ghostHit(id: Int, kind: TossedItemKind, remainingLives: Int, position: Vector2)
  /// A quick flick knocked a bomb away.
  case bombParried(id: Int, bonus: Int, position: Vector2)
  /// Combos followed each other quickly.
  case blitz(level: Int, bonus: Int, position: Vector2)
  /// The soul meter filled and doubled the score for a while.
  case soulHarvestActivated(position: Vector2)
  /// A boss has one hit left and time slows.
  case bossFinisherReady(id: Int, position: Vector2)
  /// A slice passed close to a bomb without touching it.
  case closeCall(id: Int, bonus: Int, position: Vector2)
  /// A target bounced off the pond.
  case pondBounce(id: Int, position: Vector2)
  /// A boss broke into smaller pumpkins.
  case bossSplit(count: Int, position: Vector2)
  /// A wave was thrown.
  case waveLaunched(count: Int)
  /// The run ended.
  case gameOver(score: Int, reason: RunEndReason)
}

/// Why a run ended.
public enum RunEndReason: String, Equatable, Codable, Sendable {
  /// The last life went on a dropped pumpkin.
  case threeDrops
  /// A bomb was cut in classic mode.
  case bomb
  /// The last life went on a hit to the ghost.
  case ghostHit
  /// The clock ran out.
  case timeUp
}

/// Pure, deterministic Fruit Ninja-style slicing simulation with parabolic toss physics,
/// instant unlimited blade slicing (zero stamina lockout), and ghost hazard collisions.
public struct SliceEngine: Sendable {
  /// Downward acceleration, in playfield heights per second squared.
  public static let gravity = 1.35
  /// Points lost to a bomb in modes without lives.
  public static let bombPenalty = 10
  /// Points for one pumpkin.
  public static let baseSlicePoints = 10

  /// Mode of the run.
  public let mode: ArcadeMode
  /// World of the run, which changes the physics slightly.
  public let world: GameWorldTheme
  /// Points so far.
  public private(set) var score = 0
  /// Lives left.
  public private(set) var lives: Int
  /// Pumpkins dropped.
  public private(set) var drops = 0
  /// Pumpkins cut.
  public private(set) var slicedCount = 0
  /// Most pumpkins cut together.
  public private(set) var bestCombo = 0
  /// Slices that passed close to a bomb.
  public private(set) var closeCallCount = 0
  /// Seconds left, or `nil` when the mode has no clock.
  public private(set) var remainingSeconds: Double?
  /// Seconds played.
  public private(set) var elapsedSeconds = 0.0
  /// Seconds before the ghost can be hit again.
  public private(set) var ghostHitCooldown = 0.0
  /// Objects in play.
  public private(set) var items: [TossedItem] = []
  /// Active powers and perks.
  public private(set) var powerState: ArcadePowerState
  /// Combos chained so far, up to 6.
  public private(set) var blitzLevel = 0
  /// Seconds left to chain another combo.
  public private(set) var blitzRemaining = 0.0
  /// Soul meter, from 0 to 1.
  public private(set) var soulCharge = 0.0
  /// Seconds of doubled score left from the soul meter.
  public private(set) var soulFeverRemaining = 0.0
  /// Seconds of slow motion left while a boss has one hit left.
  public private(set) var bossFinisherRemaining = 0.0
  /// Seconds of the short slowdown left after a combo.
  public private(set) var postBlitzSlowRemaining = 0.0
  /// Whether the run is over.
  public private(set) var isGameOver = false
  /// Why the run ended, once it has.
  public private(set) var endReason: RunEndReason?
  /// Whether mistakes cost nothing.
  public let kidMode: Bool

  private var rng: SwiftCore.SeededRandomNumberGenerator
  private var nextID = 1
  private var nextWaveTime = 0.35
  private var activeComboCount = 0
  private var comboWindowRemaining = 0.0
  private var comboAnchor = Vector2(x: 0.5, y: 0.5)
  private var grazedBombIDs: Set<Int> = []
  private var lastGhostPos: Vector2?

  /// Creates an engine whose whole run is fixed by `seed` and its inputs.
  public init(
    seed: UInt64,
    mode: ArcadeMode = .classic,
    blade: BladeStyle = .classic,
    dojo: StageTheme = .graveyardMoon,
    world: GameWorldTheme = .pumpkinRaid,
    kidMode: Bool = false
  ) {
    self.mode = mode
    self.world = world
    self.kidMode = kidMode
    self.lives = mode.initialLives
    self.remainingSeconds = mode.durationSeconds
    self.powerState = ArcadePowerState(blade: blade, dojo: dojo)
    self.rng = SwiftCore.SeededRandomNumberGenerator(seed: seed)
  }

  /// Advances physics, power timers, wave spawns, and drop/ghost checks by `deltaTime` seconds.
  @discardableResult
  public mutating func step(
    deltaTime rawDelta: Double,
    ghostPosition: Vector2? = nil
  ) -> [SliceEvent] {
    guard !isGameOver, rawDelta > 0, rawDelta.isFinite else { return [] }
    let baseDt = min(0.05, rawDelta)
    let dt = postBlitzSlowRemaining > 0 ? baseDt * 0.85 : baseDt
    if postBlitzSlowRemaining > 0 {
      postBlitzSlowRemaining = max(0, postBlitzSlowRemaining - baseDt)
    }
    var events: [SliceEvent] = []

    elapsedSeconds += dt
    if ghostHitCooldown > 0 {
      ghostHitCooldown = max(0, ghostHitCooldown - dt)
    }
    if blitzRemaining > 0 {
      blitzRemaining = max(0, blitzRemaining - dt)
      if blitzRemaining == 0 {
        blitzLevel = 0
      }
    }
    if soulFeverRemaining > 0 {
      soulFeverRemaining = max(0, soulFeverRemaining - dt)
    }
    if bossFinisherRemaining > 0 {
      bossFinisherRemaining = max(0, bossFinisherRemaining - dt)
    }
    if comboWindowRemaining > 0 {
      comboWindowRemaining = max(0, comboWindowRemaining - dt)
      if comboWindowRemaining == 0 {
        if activeComboCount >= 3 {
          awardCombo(count: activeComboCount, anchor: comboAnchor, events: &events)
        }
        activeComboCount = 0
      }
    }
    powerState.advance(by: dt)

    if !powerState.isFrozen, let remaining = remainingSeconds {
      let next = max(0, remaining - dt)
      remainingSeconds = next
      if next == 0 {
        finish(reason: .timeUp, events: &events)
        return events
      }
    }

    let bossScale = bossFinisherRemaining > 0 ? 0.35 : 1.0
    let scaledDT = dt * powerState.timeScale * bossScale
    var survivors: [TossedItem] = []
    survivors.reserveCapacity(items.count)

    let worldGravityScale = world == .snowmanDodge ? 1.06 : 1.0
    var frostActive = false
    if world == .snowmanDodge, let ghostPos = ghostPosition {
      if let prev = lastGhostPos {
        let gdx = ghostPos.x - prev.x
        let gdy = ghostPos.y - prev.y
        frostActive = (gdx * gdx + gdy * gdy) >= 0.000_225
      }
      lastGhostPos = ghostPos
    }
    for var item in items {
      var itemDT = scaledDT
      if frostActive, item.kind == .bomb, let ghostPos = ghostPosition {
        let fdx = item.position.x - ghostPos.x
        let fdy = item.position.y - ghostPos.y
        if fdx * fdx + fdy * fdy <= 0.032_4 {
          itemDT *= 0.55
        }
      }
      item.position.x += item.velocity.x * itemDT
      item.position.y += item.velocity.y * itemDT
      item.velocity.y += Self.gravity * worldGravityScale * itemDT
      item.rotation += item.angularVelocity * itemDT
      if item.hitCooldown > 0 {
        item.hitCooldown = max(0, item.hitCooldown - dt)
      }
      if item.position.y < 0.92 {
        item.hasRisen = true
      }

      if world == .uglyDuckling,
        item.kind == .target,
        item.hasRisen,
        !item.hasBounced,
        item.velocity.y > 0,
        item.position.y >= 0.94
      {
        item.hasBounced = true
        item.position.y = 0.94
        item.velocity.y = -abs(item.velocity.y) * 0.68
        events.append(.pondBounce(id: item.id, position: item.position))
      }

      let offHorizontal = item.position.x < -0.15 || item.position.x > 1.15
      let offBottom = item.hasRisen && item.position.y - item.radius > 1.12
      if offHorizontal || offBottom {
        if !kidMode, mode == .classic, case .target = item.kind {
          drops += 1
          lives = max(0, lives - 1)
          events.append(.dropped(id: item.id, remainingLives: lives))
          if lives == 0 {
            finish(reason: .threeDrops, events: &events)
          }
        }
        continue
      }

      if let ghostPos = ghostPosition, ghostHitCooldown <= 0,
        item.kind == .target || item.kind == .bomb
      {
        let gx = item.position.x - ghostPos.x
        let gy = item.position.y - ghostPos.y
        let hitRadius = item.radius + 0.036
        if gx * gx + gy * gy <= hitRadius * hitRadius {
          ghostHitCooldown = 1.1
          if kidMode {
            score = max(0, score)
          } else if mode == .classic {
            lives = max(0, lives - 1)
          } else {
            score = max(0, score - Self.bombPenalty)
          }
          events.append(
            .ghostHit(
              id: item.id,
              kind: item.kind,
              remainingLives: lives,
              position: ghostPos
            )
          )
          if !kidMode, mode == .classic, lives == 0 {
            finish(reason: .ghostHit, events: &events)
          }
          continue
        }
      }
      survivors.append(item)
    }
    items = survivors

    if !isGameOver, elapsedSeconds >= nextWaveTime {
      launchWave(events: &events)
    }
    return events
  }

  /// Immediately slices every item crossed by the segment `from -> to`.
  /// Never locks out input or triggers ghost collisions.
  @discardableResult
  public mutating func slice(
    from: Vector2,
    to: Vector2,
    isFreshFlick: Bool = false,
    aspectRatio: Double = 1.0
  ) -> [SliceEvent] {
    guard !isGameOver else { return [] }
    let safeAspect = max(0.5, aspectRatio)
    let dx = to.x - from.x
    let dy = to.y - from.y
    let lengthSquared = dx * dx + dy * dy
    guard lengthSquared >= 0.000_036 else { return [] }

    let cutAngle = atan2(dy, dx)
    let tolerance = 0.022
    var remaining: [TossedItem] = []
    var events: [SliceEvent] = []
    var slicedPumpkins: [TossedItem] = []

    for item in items {
      let dist = distanceToSegment(item.position, from: from, to: to, aspectRatio: safeAspect)
      let hitRadius = item.radius + tolerance
      if dist > hitRadius {
        if item.kind == .bomb, dist <= hitRadius * 1.45, !grazedBombIDs.contains(item.id) {
          grazedBombIDs.insert(item.id)
          closeCallCount += 1
          let bonus = 15
          score += bonus
          events.append(.closeCall(id: item.id, bonus: bonus, position: item.position))
        }
        remaining.append(item)
        continue
      }

      switch item.kind {
      case .target:
        if item.hitCooldown > 0 {
          remaining.append(item)
          continue
        }
        if item.hitPoints > 1 {
          var updated = item
          updated.hitPoints -= 1
          updated.hitCooldown = 0.14
          let hitPts = (powerState.isDoubleScore || soulFeverRemaining > 0) ? 30 : 15
          score += hitPts
          remaining.append(updated)
          events.append(
            .bossHit(
              id: item.id,
              remainingHitPoints: updated.hitPoints,
              position: item.position
            )
          )
          if updated.hitPoints == 1 {
            bossFinisherRemaining = 0.60
            events.append(.bossFinisherReady(id: item.id, position: item.position))
          }
          continue
        }
        slicedPumpkins.append(item)
        slicedCount += 1
        activeComboCount += 1
        comboWindowRemaining = 0.18
        comboAnchor = item.position
        let finalRaw = item.maxHitPoints > 1 ? 50 : Self.baseSlicePoints
        let doubleActive = powerState.isDoubleScore || soulFeverRemaining > 0
        let base = doubleActive ? finalRaw * 2 : finalRaw
        score += base
        events.append(
          .sliced(
            id: item.id,
            kind: item.kind,
            position: item.position,
            angle: cutAngle,
            points: base
          )
        )
        if item.maxHitPoints > 1, world == .pumpkinRaid {
          let spreads: [(Double, Double)] = [(-0.28, -0.68), (0.0, -0.78), (0.28, -0.68)]
          for (idx, vel) in spreads.enumerated() {
            let miniID = nextID
            nextID += 1
            remaining.append(
              TossedItem(
                id: miniID,
                kind: .target,
                variant: idx % 3,
                position: item.position,
                velocity: Vector2(x: vel.0, y: vel.1),
                angularVelocity: Double(idx - 1) * 4.5,
                radius: 0.038,
                hasRisen: true,
                hitPoints: 1,
                hitCooldown: 0.16
              )
            )
          }
          events.append(.bossSplit(count: 3, position: item.position))
        }
        if soulFeverRemaining <= 0 {
          soulCharge = min(1.0, soulCharge + 0.10)
          if soulCharge >= 0.999 {
            soulCharge = 0
            soulFeverRemaining = 4.0
            events.append(.soulHarvestActivated(position: item.position))
          }
        }
        if rng.nextBool(probability: powerState.blade.criticalHitProbability) {
          let crit = doubleActive ? 20 : 10
          score += crit
          events.append(.critical(id: item.id, bonus: crit, position: item.position))
        }
      case .power(let power):
        powerState.activate(power)
        events.append(
          .sliced(
            id: item.id,
            kind: item.kind,
            position: item.position,
            angle: cutAngle,
            points: 0
          )
        )
        events.append(.powerActivated(power, position: item.position))
      case .bomb:
        if isFreshFlick {
          let parryBonus = 25
          score += parryBonus
          events.append(.bombParried(id: item.id, bonus: parryBonus, position: item.position))
          continue
        }
        if powerState.deflectCursedIfAvailable() {
          events.append(.bombSliced(id: item.id, position: item.position, fatal: false))
          continue
        }
        if kidMode {
          events.append(.bombSliced(id: item.id, position: item.position, fatal: false))
        } else if mode == .classic {
          events.append(.bombSliced(id: item.id, position: item.position, fatal: true))
          finish(reason: .bomb, events: &events)
        } else {
          score = max(0, score - Self.bombPenalty)
          events.append(.bombSliced(id: item.id, position: item.position, fatal: false))
        }
      }
    }

    items = remaining
    if slicedPumpkins.count >= 3, let anchor = slicedPumpkins.last?.position {
      awardCombo(count: slicedPumpkins.count, anchor: anchor, events: &events)
      activeComboCount = 0
      comboWindowRemaining = 0
    } else if !slicedPumpkins.isEmpty {
      bestCombo = max(bestCombo, slicedPumpkins.count)
    }
    return events
  }

  private mutating func awardCombo(
    count: Int,
    anchor: Vector2,
    events: inout [SliceEvent]
  ) {
    let rawBonus = count * powerState.dojo.swipeComboBonusPerExtra
    let doubleActive = powerState.isDoubleScore || soulFeverRemaining > 0
    let bonus = doubleActive ? rawBonus * 2 : rawBonus
    score += bonus
    bestCombo = max(bestCombo, count)
    events.append(.combo(count: count, bonus: bonus, position: anchor))
    blitzLevel = min(6, blitzLevel + 1)
    blitzRemaining = 4.0
    postBlitzSlowRemaining = 0.12
    if blitzLevel >= 2 {
      let blitzBonus = blitzLevel * 5
      score += blitzBonus
      events.append(.blitz(level: blitzLevel, bonus: blitzBonus, position: anchor))
    }
  }

  /// Launches a multi-angle wave of pumpkins (plus occasional boss, bombs, or power-ups).
  private mutating func launchWave(events: inout [SliceEvent]) {
    let isFrenzy = powerState.isFrenzy
    let baseCount = isFrenzy ? 4 : (1 + rng.nextInt(in: 0...min(4, 1 + Int(elapsedSeconds / 15))))
    let pattern = rng.nextInt(in: 0...3)
    var launched = 0

    for index in 0..<baseCount {
      let origin: LaunchOrigin
      switch pattern {
      case 1:
        origin = index.isMultiple(of: 2) ? .leftSide : .rightSide
      case 2:
        origin = index == 0 ? .bottom : (index.isMultiple(of: 2) ? .leftSide : .rightSide)
      case 3:
        origin = index == 0 ? .topDiagonal : .bottom
      default:
        origin = .bottom
      }
      items.append(makeItem(kind: .target, origin: origin))
      launched += 1
    }

    if !isFrenzy, elapsedSeconds >= 10.0, rng.nextBool(probability: 0.18) {
      items.append(makeItem(kind: .target, origin: .bottom, isBoss: true))
      launched += 1
    }

    if mode.allowsBombs, !isFrenzy, elapsedSeconds >= 2.0, rng.nextBool(probability: 0.28) {
      let origins = LaunchOrigin.allCases
      var bomb = makeItem(
        kind: .bomb,
        origin: origins[rng.nextInt(in: 0...(origins.count - 1))]
      )
      let nearPumpkin = items.contains { item in
        item.kind == .target
          && abs(item.position.x - bomb.position.x) < 0.14
          && abs(item.position.y - bomb.position.y) < 0.18
      }
      if nearPumpkin {
        bomb.position.x =
          bomb.position.x < 0.5
          ? min(0.90, bomb.position.x + 0.22)
          : max(0.10, bomb.position.x - 0.22)
      }
      items.append(bomb)
      launched += 1
    }

    if mode.allowsPowers, rng.nextBool(probability: 0.30) {
      let powers = SpecialPowerKind.allCases
      let picked = powers[rng.nextInt(in: 0...(powers.count - 1))]
      let origins = LaunchOrigin.allCases
      let origin = origins[rng.nextInt(in: 0...(origins.count - 1))]
      items.append(makeItem(kind: .power(picked), origin: origin))
      launched += 1
    }

    events.append(.waveLaunched(count: launched))
    let spacing = isFrenzy ? 0.65 : max(1.15, 2.2 - min(0.9, elapsedSeconds / 90.0))
    nextWaveTime = elapsedSeconds + spacing + rng.nextDouble() * 0.45
  }

  private mutating func makeItem(
    kind: TossedItemKind,
    origin: LaunchOrigin,
    isBoss: Bool = false
  ) -> TossedItem {
    let startX: Double
    let startY: Double
    let vx: Double
    let vy: Double
    let hasRisen: Bool

    switch origin {
    case .bottom:
      startX = 0.14 + rng.nextDouble() * 0.72
      startY = 1.08
      let driftBias = 0.5 - startX
      vx = driftBias * (0.45 + rng.nextDouble() * 0.45) + (rng.nextDouble() - 0.5) * 0.18
      vy = -(1.14 + rng.nextDouble() * 0.28)
      hasRisen = false
    case .leftSide:
      startX = -0.05
      startY = 0.35 + rng.nextDouble() * 0.45
      vx = 0.65 + rng.nextDouble() * 0.40
      vy = -(0.65 + rng.nextDouble() * 0.40)
      hasRisen = true
    case .rightSide:
      startX = 1.05
      startY = 0.35 + rng.nextDouble() * 0.45
      vx = -(0.65 + rng.nextDouble() * 0.40)
      vy = -(0.65 + rng.nextDouble() * 0.40)
      hasRisen = true
    case .topDiagonal:
      startX = 0.18 + rng.nextDouble() * 0.64
      startY = -0.06
      vx = (rng.nextDouble() - 0.5) * 0.70
      vy = 0.25 + rng.nextDouble() * 0.30
      hasRisen = true
    }

    let spin = (rng.nextDouble() - 0.5) * 5.0
    let id = nextID
    nextID += 1
    let variant = rng.nextInt(in: 0...2)
    let radius = isBoss ? 0.088 : (kind == .bomb ? 0.048 : 0.056)
    return TossedItem(
      id: id,
      kind: kind,
      variant: variant,
      position: Vector2(x: startX, y: startY),
      velocity: Vector2(x: vx, y: vy),
      rotation: rng.nextDouble() * .pi * 2,
      angularVelocity: spin,
      radius: radius,
      hasRisen: hasRisen,
      hitPoints: isBoss ? 3 : 1
    )
  }

  private mutating func finish(reason: RunEndReason, events: inout [SliceEvent]) {
    guard !isGameOver else { return }
    isGameOver = true
    endReason = reason
    events.append(.gameOver(score: score, reason: reason))
  }

  #if DEBUG
    /// Replaces the objects in play. Debug builds only, for tests.
    public mutating func injectForTesting(items: [TossedItem]) {
      self.items = items
    }
  #endif
}

private func distanceToSegment(
  _ point: Vector2,
  from start: Vector2,
  to end: Vector2,
  aspectRatio: Double = 1.0
) -> Double {
  let sx = (end.x - start.x) * aspectRatio
  let sy = end.y - start.y
  let lenSq = sx * sx + sy * sy
  let px = (point.x - start.x) * aspectRatio
  let py = point.y - start.y
  let t = min(1, max(0, (px * sx + py * sy) / lenSq))
  let dx = px - sx * t
  let dy = py - sy * t
  return (dx * dx + dy * dy).squareRoot()
}
