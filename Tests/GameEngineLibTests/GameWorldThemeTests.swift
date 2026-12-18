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
}
