// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import XCTest
@testable import SwiftCoreGames

final class BugFixCoverageTests: XCTestCase {
  func testComboTrackerCapsBonusAtTenAndResetsOnBreak() {
    var tracker = ComboTracker(window: 1.8)
    var lastResult = ComboResult(count: 0, bonus: 0)
    for step in 0..<15 {
      lastResult = tracker.registerHit(at: Double(step) * 0.5)
    }
    XCTAssertEqual(lastResult.count, 15)
    XCTAssertEqual(lastResult.bonus, 50)
    tracker.breakCombo()
    let reset = tracker.registerHit(at: 100.0)
    XCTAssertEqual(reset.count, 1)
    XCTAssertEqual(reset.bonus, 0)
  }

  func testProgressionUpdateIncludesMissionRewardEctoplasm() {
    var progress = PlayerProgress()
    let summary = RunSummary(
      mode: .moonRush,
      score: 5_000,
      statistics: SessionStatistics(destroyed: 30, nearMisses: 6, bestCombo: 9),
      durationTicks: 3_600,
      replayDigest: 42,
      assisted: false
    )
    let before = progress.ectoplasm
    let update = ProgressionSystem.apply(summary, to: &progress)
    XCTAssertFalse(update.completedMissionIDs.isEmpty)
    XCTAssertEqual(progress.ectoplasm - before, update.ectoplasmAwarded)
  }

  func testSpiritZenDoesNotEmitLastChanceOnCollision() {
    var simulation = GameSimulation(seed: 42, mode: .spiritZen)
    var sawLastChance = false
    for _ in 0..<600 {
      let events = simulation.step(InputFrame())
      if events.contains(where: {
        if case .lastChance = $0 { return true }
        return false
      }) {
        sawLastChance = true
      }
    }
    XCTAssertFalse(sawLastChance)
  }
}
