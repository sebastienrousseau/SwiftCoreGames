import XCTest

@testable import SwiftCoreGames

final class ArcadeSimulationIntegrationTests: XCTestCase {
  func testFreezeSlowsPumpkinsAndPausesModeTimer() throws {
    var normal = GameSimulation(seed: 99, mode: .moonRush)
    var frozen = GameSimulation(seed: 99, mode: .moonRush, blade: .moonlightEdge)
    frozen.activateSpecialPower(.freeze)

    XCTAssertEqual(frozen.arcadePower.freezeRemaining, 6.25, accuracy: 1e-6)
    let startTicks = frozen.state.remainingTicks
    let startY = try XCTUnwrap(frozen.state.pumpkins.first).position.y

    normal.step()
    frozen.step()

    XCTAssertEqual(frozen.state.remainingTicks, startTicks)
    let frozenY = try XCTUnwrap(frozen.state.pumpkins.first).position.y
    let normalY = try XCTUnwrap(normal.state.pumpkins.first).position.y
    XCTAssertLessThan(frozenY - startY, normalY - startY)
  }

  func testSpiritFanDeflectsFirstCursedPumpkin() {
    var sim = GameSimulation(seed: 7, mode: .classicRaid, blade: .spiritFan)
    let cursed = PumpkinState(
      id: 901,
      position: Vector2(x: 0.5, y: 0.5),
      velocity: Vector2(x: 0, y: 0),
      radius: 0.05,
      archetype: .standard,
      kind: .cursed
    )
    sim.injectForTesting(pumpkins: [cursed], lives: 3)
    let events = sim.step(
      InputFrame(actions: [.slice(from: Vector2(x: 0.2, y: 0.5), to: Vector2(x: 0.8, y: 0.5))])
    )
    XCTAssertEqual(sim.state.session.lives, 3)
    XCTAssertFalse(events.contains { if case .cursedTriggered = $0 { true } else { false } })
    XCTAssertEqual(sim.arcadePower.cursedDeflectionsRemaining, 0)
  }

  func testMultiSwipeAwardsDojoBonusAndDoubleScore() {
    let pumpkins = (0..<3).map { index in
      PumpkinState(
        id: 800 + index,
        position: Vector2(x: 0.3 + Double(index) * 0.15, y: 0.5),
        velocity: Vector2(x: 0, y: 0),
        radius: 0.05,
        archetype: .standard,
        kind: .target
      )
    }
    var base = GameSimulation(seed: 55, dojo: .graveyardMoon)
    base.injectForTesting(pumpkins: pumpkins, lives: 3)
    base.step(
      InputFrame(actions: [.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))])
    )

    var boosted = GameSimulation(seed: 55, dojo: .crystalCrypt)
    boosted.activateSpecialPower(.doubleScore)
    boosted.injectForTesting(pumpkins: pumpkins, lives: 3)
    boosted.step(
      InputFrame(actions: [.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))])
    )

    XCTAssertGreaterThan(boosted.state.session.score, base.state.session.score)
  }

  func testFrenzyPowerSyncsFrenzyTicks() {
    var sim = GameSimulation(seed: 12)
    sim.activateSpecialPower(.frenzy)
    XCTAssertTrue(sim.arcadePower.isFrenzy)
    XCTAssertGreaterThan(sim.state.frenzyTicksRemaining, 0)
  }
}
