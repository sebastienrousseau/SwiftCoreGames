// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import XCTest

@testable import SwiftCoreGames

final class SliceEngineTests: XCTestCase {
  func testClassicDropsThreePumpkinsTriggersGameOver() {
    var engine = SliceEngine(seed: 1, mode: .classic)
    let drops = (0..<3).map { index in
      TossedItem(
        id: 100 + index,
        kind: .target,
        position: Vector2(x: 0.3 + Double(index) * 0.2, y: 1.25),
        velocity: Vector2(x: 0, y: 0.5),
        hasRisen: true
      )
    }
    engine.injectForTesting(items: drops)
    let events = engine.step(deltaTime: 0.05)

    XCTAssertTrue(engine.isGameOver)
    XCTAssertEqual(engine.endReason, .threeDrops)
    XCTAssertEqual(engine.lives, 0)
    XCTAssertTrue(
      events.contains { if case .gameOver(_, .threeDrops) = $0 { true } else { false } }
    )
  }

  func testClassicBombEndsRunImmediatelyWhileArcadePenalizesScore() {
    var classic = SliceEngine(seed: 2, mode: .classic)
    let bomb = TossedItem(
      id: 200,
      kind: .bomb,
      position: Vector2(x: 0.5, y: 0.5),
      velocity: .zero
    )
    classic.injectForTesting(items: [bomb])
    let classicEvents = classic.slice(
      from: Vector2(x: 0.2, y: 0.5),
      to: Vector2(x: 0.8, y: 0.5)
    )
    XCTAssertTrue(classic.isGameOver)
    XCTAssertEqual(classic.endReason, .bomb)
    XCTAssertTrue(
      classicEvents.contains { if case .bombSliced(_, _, true) = $0 { true } else { false } }
    )

    var arcade = SliceEngine(seed: 2, mode: .arcade)
    arcade.injectForTesting(items: [
      TossedItem(id: 201, kind: .target, position: Vector2(x: 0.3, y: 0.5), velocity: .zero),
      TossedItem(id: 202, kind: .target, position: Vector2(x: 0.4, y: 0.5), velocity: .zero),
      TossedItem(id: 203, kind: .bomb, position: Vector2(x: 0.7, y: 0.5), velocity: .zero),
    ])
    _ = arcade.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertFalse(arcade.isGameOver)
    XCTAssertGreaterThanOrEqual(arcade.score, 10)
  }

  func testZenRunsNinetySecondsWithNoBombsAndNoDrops() {
    var zen = SliceEngine(seed: 3, mode: .zen)
    XCTAssertEqual(zen.remainingSeconds, 90.0)
    XCTAssertFalse(zen.mode.allowsBombs)
    for _ in 0..<1_805 {
      _ = zen.step(deltaTime: 0.05)
      XCTAssertFalse(zen.items.contains { $0.kind == .bomb })
      if zen.isGameOver { break }
    }
    XCTAssertTrue(zen.isGameOver)
    XCTAssertEqual(zen.endReason, .timeUp)
  }

  func testMultiSliceAwardsComboAndPowersActivate() {
    var engine = SliceEngine(seed: 5, mode: .arcade, blade: .emberKatana, dojo: .crystalCrypt)
    let items = [
      TossedItem(id: 1, kind: .target, position: Vector2(x: 0.25, y: 0.5), velocity: .zero),
      TossedItem(id: 2, kind: .target, position: Vector2(x: 0.40, y: 0.5), velocity: .zero),
      TossedItem(id: 3, kind: .target, position: Vector2(x: 0.55, y: 0.5), velocity: .zero),
      TossedItem(id: 4, kind: .power(.freeze), position: Vector2(x: 0.70, y: 0.5), velocity: .zero),
    ]
    engine.injectForTesting(items: items)
    let events = engine.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(engine.powerState.isFrozen)
    XCTAssertEqual(engine.bestCombo, 3)
    XCTAssertTrue(events.contains { if case .combo(3, _, _) = $0 { true } else { false } })
  }

  func testSpiritFanDeflectsBombAndDoubleScoreMultiplies() {
    var engine = SliceEngine(seed: 9, mode: .classic, blade: .spiritFan)
    engine.injectForTesting(items: [
      TossedItem(id: 10, kind: .bomb, position: Vector2(x: 0.5, y: 0.5), velocity: .zero)
    ])
    let deflectEvents = engine.slice(
      from: Vector2(x: 0.2, y: 0.5),
      to: Vector2(x: 0.8, y: 0.5)
    )
    XCTAssertFalse(engine.isGameOver)
    XCTAssertTrue(
      deflectEvents.contains { if case .bombSliced(_, _, false) = $0 { true } else { false } }
    )

    var doubled = SliceEngine(seed: 11, mode: .arcade)
    doubled.injectForTesting(items: [
      TossedItem(
        id: 11,
        kind: .power(.doubleScore),
        position: Vector2(x: 0.3, y: 0.5),
        velocity: .zero
      ),
      TossedItem(id: 12, kind: .target, position: Vector2(x: 0.6, y: 0.5), velocity: .zero),
    ])
    _ = doubled.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(doubled.powerState.isDoubleScore)
    XCTAssertGreaterThanOrEqual(doubled.score, 20)
  }

  func testMissedSliceKeepsItemAndArcadeLaunchesBombsPowersAndCrits() {
    var missEngine = SliceEngine(seed: 13, mode: .arcade, blade: .emberKatana)
    missEngine.injectForTesting(items: [
      TossedItem(id: 50, kind: .target, position: Vector2(x: 0.5, y: 0.1), velocity: .zero)
    ])
    _ = missEngine.slice(from: Vector2(x: 0.1, y: 0.9), to: Vector2(x: 0.9, y: 0.9))
    XCTAssertEqual(missEngine.items.count, 1)

    let many = (0..<25).map { idx in
      TossedItem(
        id: 500 + idx,
        kind: .target,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: .zero
      )
    }
    missEngine.injectForTesting(items: many)
    let events = missEngine.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(events.contains { if case .critical = $0 { true } else { false } })

    var arcade = SliceEngine(seed: 21, mode: .arcade)
    var sawBomb = false
    var sawPower = false
    for _ in 0..<1_200 {
      _ = arcade.step(deltaTime: 0.05)
      if arcade.items.contains(where: { $0.kind == .bomb }) { sawBomb = true }
      if arcade.items.contains(where: { if case .power = $0.kind { true } else { false } }) {
        sawPower = true
      }
      if sawBomb && sawPower { break }
    }
    XCTAssertTrue(sawBomb)
    XCTAssertTrue(sawPower)
  }

  func testMultiAngleWavesAndBossPumpkin() {
    var bossEngine = SliceEngine(seed: 1, mode: .zen)
    bossEngine.injectForTesting(items: [
      TossedItem(
        id: 901,
        kind: .target,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: .zero,
        radius: 0.088,
        hasRisen: true,
        hitPoints: 3
      )
    ])

    let hit1 = bossEngine.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))
    XCTAssertTrue(
      hit1.contains {
        if case .bossHit(id: 901, remainingHitPoints: 2, position: _) = $0 { true } else { false }
      }
    )
    XCTAssertEqual(bossEngine.score, 15)

    // Immediate follow-up swipe is ignored while hitCooldown > 0.
    let cooldownIgnored = bossEngine.slice(
      from: Vector2(x: 0.3, y: 0.5),
      to: Vector2(x: 0.7, y: 0.5)
    )
    XCTAssertTrue(cooldownIgnored.isEmpty)
    XCTAssertEqual(bossEngine.score, 15)

    for _ in 0..<4 { _ = bossEngine.step(deltaTime: 0.05) }
    bossEngine.injectForTesting(items: [
      TossedItem(
        id: 901,
        kind: .target,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: .zero,
        radius: 0.088,
        hasRisen: true,
        hitPoints: 2
      )
    ])
    let hit2 = bossEngine.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))
    XCTAssertTrue(
      hit2.contains {
        if case .bossHit(id: 901, remainingHitPoints: 1, position: _) = $0 { true } else { false }
      }
    )
    XCTAssertEqual(bossEngine.score, 30)

    // Final boss shatter: use item with maxHitPoints > 1 by giving hitPoints: 2 with 4x0.05 steps.
    var finalBoss = SliceEngine(seed: 10, mode: .zen)
    finalBoss.injectForTesting(items: [
      TossedItem(
        id: 910,
        kind: .target,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: Vector2(x: 0, y: -0.2),
        radius: 0.088,
        hasRisen: true,
        hitPoints: 2
      )
    ])
    _ = finalBoss.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))
    XCTAssertEqual(finalBoss.score, 15)
    for _ in 0..<4 { _ = finalBoss.step(deltaTime: 0.05) }
    let hit3 = finalBoss.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))
    XCTAssertTrue(
      hit3.contains {
        if case .sliced(id: 910, kind: .target, position: _, angle: _, points: 50) = $0 {
          true
        } else {
          false
        }
      }
    )
    XCTAssertGreaterThanOrEqual(finalBoss.score, 65)

    // Double score boss hit & shatter.
    var doubleBoss = SliceEngine(seed: 2, mode: .arcade)
    doubleBoss.injectForTesting(items: [
      TossedItem(
        id: 902,
        kind: .power(.doubleScore),
        position: Vector2(x: 0.2, y: 0.5),
        velocity: .zero,
        hasRisen: true
      ),
      TossedItem(
        id: 903,
        kind: .target,
        position: Vector2(x: 0.6, y: 0.5),
        velocity: Vector2(x: 0, y: -0.2),
        radius: 0.088,
        hasRisen: true,
        hitPoints: 2
      ),
    ])
    _ = doubleBoss.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.8, y: 0.5))
    XCTAssertEqual(doubleBoss.score, 30)
    for _ in 0..<4 { _ = doubleBoss.step(deltaTime: 0.05) }
    _ = doubleBoss.slice(from: Vector2(x: 0.4, y: 0.5), to: Vector2(x: 0.8, y: 0.5))
    XCTAssertEqual(doubleBoss.score, 130)

    // Offscreen horizontal cleanup counts as a drop in classic mode.
    var offscreen = SliceEngine(seed: 3, mode: .classic)
    offscreen.injectForTesting(items: [
      TossedItem(
        id: 904,
        kind: .target,
        position: Vector2(x: -0.14, y: 0.5),
        velocity: Vector2(x: -0.5, y: 0),
        hasRisen: true
      )
    ])
    let dropEvents = offscreen.step(deltaTime: 0.1)
    XCTAssertTrue(dropEvents.contains { if case .dropped = $0 { true } else { false } })

    // Run 35 seconds of Zen waves to exercise multi-angle origins and boss spawns.
    var multi = SliceEngine(seed: 99, mode: .zen)
    var sawLeft = false
    var sawRight = false
    var sawTop = false
    var sawBoss = false
    for _ in 0..<700 {
      _ = multi.step(deltaTime: 0.05)
      for item in multi.items {
        if item.position.x < 0 { sawLeft = true }
        if item.position.x > 1 { sawRight = true }
        if item.position.y < 0 { sawTop = true }
        if item.maxHitPoints > 1 { sawBoss = true }
      }
    }
    XCTAssertTrue(sawLeft)
    XCTAssertTrue(sawRight)
    XCTAssertTrue(sawTop)
    XCTAssertTrue(sawBoss)
  }

  func testGhostHitTakesLivesInClassicAndPenalizesTimedMode() {
    var classic = SliceEngine(seed: 5, mode: .classic)
    let center = Vector2(x: 0.5, y: 0.5)
    classic.injectForTesting(items: [
      TossedItem(id: 1, kind: .target, position: center, velocity: .zero)
    ])

    let hit1 = classic.step(deltaTime: 0.016, ghostPosition: center)
    XCTAssertEqual(classic.lives, 2)
    XCTAssertGreaterThan(classic.ghostHitCooldown, 0)
    XCTAssertTrue(hit1.contains { if case .ghostHit = $0 { true } else { false } })

    // Cooldown prevents losing multiple lives on the same tick window.
    classic.injectForTesting(items: [
      TossedItem(id: 2, kind: .target, position: center, velocity: .zero)
    ])
    _ = classic.step(deltaTime: 0.016, ghostPosition: center)
    XCTAssertEqual(classic.lives, 2)

    // Clear items before stepping past the 1.1s cooldown so nothing drops offscreen.
    classic.injectForTesting(items: [])
    for _ in 0..<25 { _ = classic.step(deltaTime: 0.05) }
    classic.injectForTesting(items: [
      TossedItem(id: 10, kind: .bomb, position: center, velocity: .zero)
    ])
    _ = classic.step(deltaTime: 0.016, ghostPosition: center)
    XCTAssertEqual(classic.lives, 1)

    for _ in 0..<25 { _ = classic.step(deltaTime: 0.05) }
    classic.injectForTesting(items: [
      TossedItem(id: 11, kind: .target, position: center, velocity: .zero)
    ])
    let fatal = classic.step(deltaTime: 0.016, ghostPosition: center)
    XCTAssertEqual(classic.lives, 0)
    XCTAssertTrue(classic.isGameOver)
    XCTAssertEqual(classic.endReason, .ghostHit)
    XCTAssertTrue(
      fatal.contains {
        if case .gameOver(score: _, reason: .ghostHit) = $0 { true } else { false }
      }
    )

    // Timed mode deducts score when ghost is hit.
    var arcade = SliceEngine(seed: 6, mode: .arcade)
    arcade.injectForTesting(items: [
      TossedItem(id: 20, kind: .target, position: Vector2(x: 0.2, y: 0.5), velocity: .zero),
      TossedItem(id: 21, kind: .bomb, position: center, velocity: .zero),
    ])
    _ = arcade.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.3, y: 0.5))
    let before = arcade.score
    _ = arcade.step(deltaTime: 0.016, ghostPosition: center)
    XCTAssertEqual(arcade.score, max(0, before - SliceEngine.bombPenalty))
  }

  func testBombSpacingAcrossArcadeWaves() {
    var sawBomb = false
    for seed: UInt64 in 1...20 {
      var engine = SliceEngine(seed: seed, mode: .arcade)
      for _ in 0..<500 {
        _ = engine.step(deltaTime: 0.05)
        if engine.items.contains(where: { $0.kind == .bomb }) {
          sawBomb = true
        }
      }
    }
    XCTAssertTrue(sawBomb)
  }

  func testWindowedComboBlitzParrySoulHarvestAndBossFinisher() {
    // 1. Sliding 0.18s combo window + Blitz escalation + cooldown reset.
    var comboEngine = SliceEngine(seed: 31, mode: .zen)
    comboEngine.injectForTesting(items: [
      TossedItem(id: 1, kind: .target, position: Vector2(x: 0.2, y: 0.5), velocity: .zero),
      TossedItem(id: 2, kind: .target, position: Vector2(x: 0.5, y: 0.5), velocity: .zero),
      TossedItem(id: 3, kind: .target, position: Vector2(x: 0.8, y: 0.2), velocity: .zero),
    ])
    let firstTwo = comboEngine.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.6, y: 0.5))
    XCTAssertFalse(firstTwo.contains { if case .combo = $0 { true } else { false } })
    _ = comboEngine.step(deltaTime: 0.05)
    _ = comboEngine.slice(from: Vector2(x: 0.7, y: 0.2), to: Vector2(x: 0.9, y: 0.2))
    var windowEvents: [SliceEvent] = []
    for _ in 0..<5 {
      windowEvents.append(contentsOf: comboEngine.step(deltaTime: 0.05))
    }
    XCTAssertTrue(
      windowEvents.contains {
        if case .combo(count: 3, bonus: _, position: _) = $0 { true } else { false }
      }
    )
    XCTAssertEqual(comboEngine.blitzLevel, 1)

    // Second 3x combo within 4.0s triggers Blitz level 2.
    comboEngine.injectForTesting(items: [
      TossedItem(id: 4, kind: .target, position: Vector2(x: 0.2, y: 0.5), velocity: .zero),
      TossedItem(id: 5, kind: .target, position: Vector2(x: 0.5, y: 0.5), velocity: .zero),
      TossedItem(id: 6, kind: .target, position: Vector2(x: 0.8, y: 0.5), velocity: .zero),
    ])
    let blitzEvents = comboEngine.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(
      blitzEvents.contains {
        if case .blitz(level: 2, bonus: 10, position: _) = $0 { true } else { false }
      }
    )
    for _ in 0..<85 { _ = comboEngine.step(deltaTime: 0.05) }
    XCTAssertEqual(comboEngine.blitzLevel, 0)

    // 2. Ectoplasm Bomb Parry on fresh flick in Classic mode.
    var parryEngine = SliceEngine(seed: 32, mode: .classic)
    parryEngine.injectForTesting(items: [
      TossedItem(id: 10, kind: .bomb, position: Vector2(x: 0.5, y: 0.5), velocity: .zero)
    ])
    let parryEvents = parryEngine.slice(
      from: Vector2(x: 0.3, y: 0.5),
      to: Vector2(x: 0.7, y: 0.5),
      isFreshFlick: true
    )
    XCTAssertFalse(parryEngine.isGameOver)
    XCTAssertEqual(parryEngine.score, 25)
    XCTAssertTrue(
      parryEvents.contains {
        if case .bombParried(id: 10, bonus: 25, position: _) = $0 { true } else { false }
      }
    )

    // 3. Soul Harvest Fever gauge fills across 10 slices and doubles points.
    var soulEngine = SliceEngine(seed: 33, mode: .zen)
    for i in 1...10 {
      soulEngine.injectForTesting(items: [
        TossedItem(id: 100 + i, kind: .target, position: Vector2(x: 0.5, y: 0.5), velocity: .zero)
      ])
      let evs = soulEngine.slice(from: Vector2(x: 0.4, y: 0.5), to: Vector2(x: 0.6, y: 0.5))
      if i == 10 {
        XCTAssertTrue(
          evs.contains { if case .soulHarvestActivated = $0 { true } else { false } }
        )
      }
    }
    XCTAssertGreaterThan(soulEngine.soulFeverRemaining, 3.5)
    soulEngine.injectForTesting(items: [
      TossedItem(id: 199, kind: .target, position: Vector2(x: 0.5, y: 0.5), velocity: .zero)
    ])
    let feverSlice = soulEngine.slice(from: Vector2(x: 0.4, y: 0.5), to: Vector2(x: 0.6, y: 0.5))
    XCTAssertTrue(
      feverSlice.contains {
        if case .sliced(id: 199, kind: .target, position: _, angle: _, points: 20) = $0 {
          true
        } else {
          false
        }
      }
    )
    for _ in 0..<85 { _ = soulEngine.step(deltaTime: 0.05) }
    XCTAssertEqual(soulEngine.soulFeverRemaining, 0)

    // 4. Boss Finisher slow-mo when hitPoints drops to 1.
    var bossEngine = SliceEngine(seed: 34, mode: .zen)
    bossEngine.injectForTesting(items: [
      TossedItem(
        id: 200,
        kind: .target,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: .zero,
        radius: 0.088,
        hitPoints: 2
      )
    ])
    let bossEvents = bossEngine.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))
    XCTAssertTrue(
      bossEvents.contains {
        if case .bossFinisherReady(id: 200, position: _) = $0 { true } else { false }
      }
    )
    XCTAssertGreaterThan(bossEngine.bossFinisherRemaining, 0.5)
    for _ in 0..<15 { _ = bossEngine.step(deltaTime: 0.05) }
    XCTAssertEqual(bossEngine.bossFinisherRemaining, 0)

    // 5. Post-blitz 0.85x slow-mo window (0.12s) after a combo.
    XCTAssertGreaterThan(comboEngine.postBlitzSlowRemaining, 0)
    for _ in 0..<4 { _ = comboEngine.step(deltaTime: 0.05) }
    XCTAssertEqual(comboEngine.postBlitzSlowRemaining, 0)
  }
}
