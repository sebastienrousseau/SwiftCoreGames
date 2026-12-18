// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest
@testable import GameEngineLib

final class GameWorldThemeTests: XCTestCase {
  func testClampingAndCycling() {
    XCTAssertEqual(GameWorldTheme.clamped(-3), .pumpkinRaid)
    XCTAssertEqual(GameWorldTheme.clamped(1), .snowmanDodge)
    XCTAssertEqual(GameWorldTheme.clamped(99), .uglyDuckling)
    XCTAssertEqual(GameWorldTheme.pumpkinRaid.next(), .snowmanDodge)
    XCTAssertEqual(GameWorldTheme.snowmanDodge.next(), .uglyDuckling)
    XCTAssertEqual(GameWorldTheme.uglyDuckling.next(), .pumpkinRaid)
  }

  func testDisplayNamesAndSeasons() {
    XCTAssertEqual(GameWorldTheme.pumpkinRaid.displayName, "PUMPKIN RAID")
    XCTAssertEqual(GameWorldTheme.snowmanDodge.displayName, "SNOWMAN DODGE")
    XCTAssertEqual(GameWorldTheme.uglyDuckling.displayName, "UGLY DUCKLING")
    XCTAssertEqual(GameWorldTheme.pumpkinRaid.seasonName, "HALLOWEEN")
    XCTAssertEqual(GameWorldTheme.snowmanDodge.seasonName, "WINTER")
    XCTAssertEqual(GameWorldTheme.uglyDuckling.seasonName, "SPRING")
  }

  func testRankTiers() {
    XCTAssertEqual(PlayerRankTier.tier(forScore: 40).title, "ROOKIE SLICER")
    XCTAssertEqual(PlayerRankTier.tier(forScore: 150).title, "HAUNTED APPRENTICE")
    XCTAssertEqual(PlayerRankTier.tier(forScore: 300).title, "SPIRIT MASTER")
    XCTAssertEqual(PlayerRankTier.tier(forScore: 700).title, "SHADOW LEGEND")
  }

  func testDailyChallengeSpec() {
    let day0 = DailyChallengeSpec.forDay(0)
    let day1 = DailyChallengeSpec.forDay(1)
    let day3 = DailyChallengeSpec.forDay(3)
    let dayClamped = DailyChallengeSpec.forDay(-5)
    XCTAssertEqual(day0, dayClamped)
    XCTAssertNotEqual(day0.world, day1.world)
    XCTAssertEqual(day0.targetScore, 180)
    XCTAssertEqual(day3.mode, .zen)
    XCTAssertEqual(day3.targetScore, 440)
    XCTAssertTrue(day0.summary.contains("DAILY CHALLENGE:"))
    XCTAssertTrue(day3.summary.contains("ZEN"))

    XCTAssertEqual(Set(GameWorldTheme.allCases).count, 3)
    let data = try? JSONEncoder().encode(GameWorldTheme.allCases)
    XCTAssertNotNil(data)
    let decoded = data.flatMap { try? JSONDecoder().decode([GameWorldTheme].self, from: $0) }
    XCTAssertEqual(decoded, GameWorldTheme.allCases)
  }

  func testPondRicochetAndCloseCallGrazing() {
    var duckEngine = FruitSliceEngine(seed: 7, mode: .zen, world: .uglyDuckling)
    duckEngine.injectForTesting(items: [
      TossedItem(
        id: 1,
        kind: .pumpkin,
        position: Vector2(x: 0.5, y: 0.93),
        velocity: Vector2(x: 0, y: 0.6),
        hasRisen: true,
        hasBounced: false
      )
    ])
    let stepEvents = duckEngine.step(deltaTime: 0.03)
    XCTAssertTrue(
      stepEvents.contains {
        if case .pondBounce(id: 1, _) = $0 {
          return true
        }
        return false
      }
    )

    var snowEngine = FruitSliceEngine(seed: 9, mode: .arcade, world: .snowmanDodge)
    snowEngine.injectForTesting(items: [
      TossedItem(
        id: 2,
        kind: .bomb,
        position: Vector2(x: 0.5, y: 0.5),
        velocity: Vector2(x: 0, y: 0),
        radius: 0.055,
        hasRisen: true
      )
    ])
    // Grazing pass at distance 0.09 (outside hitRadius 0.077, inside 1.45 * 0.077 = 0.11165)
    let grazeEvents = snowEngine.slice(
      from: Vector2(x: 0.3, y: 0.59),
      to: Vector2(x: 0.7, y: 0.59),
      isFreshFlick: true,
      aspectRatio: 16.0 / 9.0
    )
    XCTAssertTrue(
      grazeEvents.contains {
        if case .closeCall(id: 2, bonus: 15, _) = $0 {
          return true
        }
        return false
      }
    )
    XCTAssertEqual(snowEngine.closeCallCount, 1)
    _ = snowEngine.step(deltaTime: 0.02)
  }

  func testBossSplitAndFrostTrailSlow() {
    var halloween = FruitSliceEngine(seed: 11, mode: .arcade, world: .pumpkinRaid)
    var boss = TossedItem(
      id: 11,
      kind: .pumpkin,
      position: Vector2(x: 0.5, y: 0.5),
      velocity: Vector2(x: 0, y: 0),
      hasRisen: true,
      hitPoints: 2
    )
    halloween.injectForTesting(items: [boss])
    _ = halloween.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))
    for _ in 0..<4 {
      _ = halloween.step(deltaTime: 0.05)
    }
    boss = halloween.items[0]
    let finishEvents = halloween.slice(
      from: Vector2(x: 0.3, y: boss.position.y),
      to: Vector2(x: 0.7, y: boss.position.y)
    )
    XCTAssertTrue(
      finishEvents.contains {
        if case .bossSplit(count: 3, _) = $0 {
          return true
        }
        return false
      }
    )
    XCTAssertEqual(halloween.items.count, 3)

    var winter = FruitSliceEngine(seed: 12, mode: .arcade, world: .snowmanDodge)
    winter.injectForTesting(items: [
      TossedItem(
        id: 20,
        kind: .bomb,
        position: Vector2(x: 0.5, y: 0.62),
        velocity: Vector2(x: 0, y: -1.0),
        hasRisen: true
      )
    ])
    _ = winter.step(deltaTime: 0.016, ghostPosition: Vector2(x: 0.45, y: 0.5))
    _ = winter.step(deltaTime: 0.016, ghostPosition: Vector2(x: 0.50, y: 0.5))
    XCTAssertEqual(winter.items.count, 1)
  }
}
