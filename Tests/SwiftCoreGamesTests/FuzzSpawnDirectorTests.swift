// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import XCTest
@testable import SwiftCoreGames

/// Deterministic stress/fuzz tests for `SpawnDirector` invariants.
final class FuzzSpawnDirectorTests: XCTestCase {
  func testRandomizedSeedsAndScoresMaintainBounds() {
    let seeds: [UInt64] = [0, 1, 42, 0xDEAD_BEEF, 0xCAFE_BABE, UInt64.max]
    for seed in seeds {
      var first = SpawnDirector(seed: seed)
      var second = SpawnDirector(seed: seed)
      for step in 0..<500 {
        let elapsed = Double(step) * 0.25
        let score = (step % 7 == 0) ? 0 : step * 17
        let a = first.nextPlan(elapsedTime: elapsed, score: score)
        let b = second.nextPlan(elapsedTime: elapsed, score: score)
        XCTAssertEqual(a, b, "non-deterministic plan for seed \(seed) at step \(step)")
        XCTAssertTrue(a.horizontalPosition.isFinite)
        XCTAssertTrue(0.05...0.95 ~= a.horizontalPosition)
        XCTAssertTrue(a.speed.isFinite)
        XCTAssertGreaterThan(a.speed, 0)
      }
    }
  }
}
