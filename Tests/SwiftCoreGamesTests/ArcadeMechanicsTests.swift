// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftCore
import XCTest

@testable import SwiftCoreGames

final class ArcadeMechanicsTests: XCTestCase {
  func testSpecialPowersActivateAdvanceAndApplyBladePerks() {
    var state = ArcadePowerState(blade: .moonlightEdge, dojo: .autumnLantern)
    XCTAssertFalse(state.isFrozen)
    XCTAssertFalse(state.isFrenzy)
    XCTAssertFalse(state.isDoubleScore)
    XCTAssertEqual(state.timeScale, 1.0)

    state.activate(.freeze)
    XCTAssertTrue(state.isFrozen)
    XCTAssertEqual(state.freezeRemaining, 6.25, accuracy: 1e-6)
    XCTAssertEqual(state.timeScale, 0.45, accuracy: 1e-6)

    state.activate(.frenzy)
    state.activate(.doubleScore)
    XCTAssertTrue(state.isFrenzy)
    XCTAssertTrue(state.isDoubleScore)
    XCTAssertEqual(state.frenzyRemaining, 6.0, accuracy: 1e-6)
    XCTAssertEqual(state.doubleScoreRemaining, 8.0, accuracy: 1e-6)

    state.advance(by: -1)
    state.advance(by: .nan)
    XCTAssertEqual(state.freezeRemaining, 6.25, accuracy: 1e-6)

    state.advance(by: 10)
    XCTAssertFalse(state.isFrozen)
    XCTAssertFalse(state.isFrenzy)
    XCTAssertFalse(state.isDoubleScore)
  }

  func testSpiritFanDeflectsFirstCursedPumpkin() {
    var fan = ArcadePowerState(blade: .spiritFan, dojo: .crystalCrypt)
    XCTAssertTrue(fan.deflectCursedIfAvailable())
    XCTAssertFalse(fan.deflectCursedIfAvailable())

    var classic = ArcadePowerState()
    XCTAssertFalse(classic.deflectCursedIfAvailable())
  }

  func testSwipeScoringCombosCritsAndDoubleScore() {
    var state = ArcadePowerState(blade: .emberKatana, dojo: .crystalCrypt)
    var rng = SwiftCore.SeededRandomNumberGenerator(seed: 42)

    let single = state.scoreSwipe(slicedCount: 2, rng: &rng)
    XCTAssertEqual(single.basePoints, 20)
    XCTAssertEqual(single.comboBonus, 0)

    let combo = state.scoreSwipe(slicedCount: 4, rng: &rng)
    XCTAssertEqual(combo.basePoints, 40)
    XCTAssertEqual(combo.comboBonus, 60)
    XCTAssertEqual(combo.totalPoints, combo.basePoints + combo.comboBonus + combo.criticalBonus)

    state.activate(.doubleScore)
    let doubled = state.scoreSwipe(slicedCount: 3, rng: &rng)
    XCTAssertTrue(doubled.isDoubleScore)
    XCTAssertEqual(
      doubled.totalPoints,
      (doubled.basePoints + doubled.comboBonus + doubled.criticalBonus) * 2
    )

    // Cover all StageTheme and BladeStyle cases cleanly
    XCTAssertEqual(StageTheme.graveyardMoon.swipeComboBonusPerExtra, 10)
    XCTAssertEqual(StageTheme.autumnLantern.swipeComboBonusPerExtra, 12)
    XCTAssertEqual(BladeStyle.classic.criticalHitProbability, 0.10, accuracy: 1e-6)
    XCTAssertEqual(BladeStyle.classic.freezeDurationMultiplier, 1.0, accuracy: 1e-6)
    XCTAssertEqual(SpecialPowerKind.freeze.baseDuration, 5.0, accuracy: 1e-6)
    XCTAssertEqual(SpecialPowerKind.frenzy.baseDuration, 6.0, accuracy: 1e-6)
    XCTAssertEqual(SpecialPowerKind.doubleScore.baseDuration, 8.0, accuracy: 1e-6)
  }
}
