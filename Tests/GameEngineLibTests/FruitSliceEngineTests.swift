// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import XCTest

@testable import GameEngineLib

final class FruitSliceEngineTests: XCTestCase {
  func testClassicDropsThreePumpkinsTriggersGameOver() {
    var engine = FruitSliceEngine(seed: 1, mode: .classic)
    let drops = (0..<3).map { index in
      TossedItem(
        id: 100 + index,
        kind: .pumpkin,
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
    var classic = FruitSliceEngine(seed: 2, mode: .classic)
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

    var arcade = FruitSliceEngine(seed: 2, mode: .arcade)
    arcade.injectForTesting(items: [
      TossedItem(id: 201, kind: .pumpkin, position: Vector2(x: 0.3, y: 0.5), velocity: .zero),
      TossedItem(id: 202, kind: .pumpkin, position: Vector2(x: 0.4, y: 0.5), velocity: .zero),
      TossedItem(id: 203, kind: .bomb, position: Vector2(x: 0.7, y: 0.5), velocity: .zero),
    ])
    _ = arcade.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertFalse(arcade.isGameOver)
    XCTAssertGreaterThanOrEqual(arcade.score, 10)
  }

  func testZenRunsNinetySecondsWithNoBombsAndNoDrops() {
    var zen = FruitSliceEngine(seed: 3, mode: .zen)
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
    var engine = FruitSliceEngine(seed: 5, mode: .arcade, blade: .emberKatana, dojo: .crystalCrypt)
    let items = [
      TossedItem(id: 1, kind: .pumpkin, position: Vector2(x: 0.25, y: 0.5), velocity: .zero),
      TossedItem(id: 2, kind: .pumpkin, position: Vector2(x: 0.40, y: 0.5), velocity: .zero),
      TossedItem(id: 3, kind: .pumpkin, position: Vector2(x: 0.55, y: 0.5), velocity: .zero),
      TossedItem(id: 4, kind: .power(.freeze), position: Vector2(x: 0.70, y: 0.5), velocity: .zero),
    ]
    engine.injectForTesting(items: items)
    let events = engine.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(engine.powerState.isFrozen)
    XCTAssertEqual(engine.bestCombo, 3)
    XCTAssertTrue(events.contains { if case .combo(3, _, _) = $0 { true } else { false } })
  }

  func testSpiritFanDeflectsBombAndDoubleScoreMultiplies() {
    var engine = FruitSliceEngine(seed: 9, mode: .classic, blade: .spiritFan)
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

    var doubled = FruitSliceEngine(seed: 11, mode: .arcade)
    doubled.injectForTesting(items: [
      TossedItem(
        id: 11,
        kind: .power(.doubleScore),
        position: Vector2(x: 0.3, y: 0.5),
        velocity: .zero
      ),
      TossedItem(id: 12, kind: .pumpkin, position: Vector2(x: 0.6, y: 0.5), velocity: .zero),
    ])
    _ = doubled.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(doubled.powerState.isDoubleScore)
    XCTAssertGreaterThanOrEqual(doubled.score, 20)
  }

  func testMissedSliceKeepsItemAndArcadeLaunchesBombsPowersAndCrits() {
    var missEngine = FruitSliceEngine(seed: 13, mode: .arcade, blade: .emberKatana)
    missEngine.injectForTesting(items: [
      TossedItem(id: 50, kind: .pumpkin, position: Vector2(x: 0.5, y: 0.1), velocity: .zero)
    ])
    _ = missEngine.slice(from: Vector2(x: 0.1, y: 0.9), to: Vector2(x: 0.9, y: 0.9))
    XCTAssertEqual(missEngine.items.count, 1)

    let many = (0..<25).map { idx in
      TossedItem(
        id: 500 + idx,
        kind: .pumpkin,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: .zero
      )
    }
    missEngine.injectForTesting(items: many)
    let events = missEngine.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))
    XCTAssertTrue(events.contains { if case .critical = $0 { true } else { false } })

    var arcade = FruitSliceEngine(seed: 21, mode: .arcade)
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
}
