import XCTest

@testable import SwiftCoreGames

final class SlicingBalanceTests: XCTestCase {
  func testJitterSwipeIsIgnored() {
    var sim = GameSimulation(seed: 42)
    let target = PumpkinState(
      id: 700,
      position: Vector2(x: 0.5, y: 0.5),
      velocity: .zero,
      radius: 0.05,
      archetype: .standard,
      kind: .target
    )
    sim.injectForTesting(pumpkins: [target], lives: 3)
    let events = sim.step(
      InputFrame(actions: [.slice(from: Vector2(x: 0.5, y: 0.5), to: Vector2(x: 0.505, y: 0.5))])
    )
    XCTAssertTrue(sim.state.pumpkins.contains { $0.id == 700 })
    XCTAssertFalse(events.contains { if case .destroyed = $0 { true } else { false } })
    XCTAssertFalse(sim.bladeOverheated)
  }

  func testContinuousSlicingNeverOverheatsOrLocksInput() {
    var sim = GameSimulation(seed: 7)
    for _ in 0..<12 {
      _ = sim.step(
        InputFrame(actions: [.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5))])
      )
    }
    XCTAssertFalse(sim.bladeOverheated)
    XCTAssertEqual(sim.bladeEnergy, 1.0, accuracy: 1e-6)
  }

  func testArmoredPumpkinHasPerSwipeHitImmunity() {
    var sim = GameSimulation(seed: 19)
    let armored = PumpkinState(
      id: 701,
      position: Vector2(x: 0.5, y: 0.5),
      velocity: .zero,
      radius: 0.05,
      archetype: .heavy,
      kind: .armored,
      hitPoints: 3
    )
    sim.injectForTesting(pumpkins: [armored], lives: 3)
    let swipe = InputFrame(
      actions: [.slice(from: Vector2(x: 0.3, y: 0.5), to: Vector2(x: 0.7, y: 0.5))]
    )
    _ = sim.step(swipe)
    _ = sim.step(swipe)
    XCTAssertEqual(sim.state.pumpkins.first?.hitPoints, 2)

    // After the 0.25s per-swipe immunity expires, a new swipe can hit again.
    for _ in 0..<16 {
      _ = sim.step()
    }
    _ = sim.step(swipe)
    XCTAssertEqual(sim.state.pumpkins.first?.hitPoints, 1)
  }

  func testDroppingTargetInClassicCostsLifeWhileCursedIsSafe() {
    var sim = GameSimulation(seed: 23, mode: .classicRaid)
    let droppingTarget = PumpkinState(
      id: 702,
      position: Vector2(x: 0.5, y: 1.06),
      velocity: Vector2(x: 0, y: 0.1),
      radius: 0.04,
      archetype: .standard,
      kind: .target
    )
    sim.injectForTesting(pumpkins: [droppingTarget], lives: 3)
    let events = sim.step()
    XCTAssertEqual(sim.state.session.lives, 2)
    XCTAssertTrue(events.contains { if case .damaged(id: 702, _) = $0 { true } else { false } })

    let droppingCursed = PumpkinState(
      id: 703,
      position: Vector2(x: 0.5, y: 1.06),
      velocity: Vector2(x: 0, y: 0.1),
      radius: 0.04,
      archetype: .standard,
      kind: .cursed
    )
    sim.injectForTesting(pumpkins: [droppingCursed], lives: 2)
    _ = sim.step()
    XCTAssertEqual(sim.state.session.lives, 2)

    // Dropping a target from 2 lives to 1 emits .lastChance.
    let secondDrop = PumpkinState(
      id: 704,
      position: Vector2(x: 0.5, y: 1.06),
      velocity: Vector2(x: 0, y: 0.1),
      radius: 0.04,
      archetype: .standard,
      kind: .target
    )
    sim.injectForTesting(pumpkins: [secondDrop], lives: 2)
    let lastChanceEvents = sim.step()
    XCTAssertEqual(sim.state.session.lives, 1)
    XCTAssertTrue(lastChanceEvents.contains(.lastChance))
  }

  func testDashThroughCursedPumpkinTriggersDetonationAndLastChance() {
    var sim = GameSimulation(seed: 31, mode: .classicRaid)
    let cursed = PumpkinState(
      id: 705,
      position: Vector2(x: 0.5, y: 0.72),
      velocity: .zero,
      radius: 0.06,
      archetype: .standard,
      kind: .cursed
    )
    sim.injectForTesting(pumpkins: [cursed], lives: 2)
    let events = sim.step(InputFrame(actions: [.dash(x: 0, y: -1)]))
    XCTAssertEqual(sim.state.session.lives, 1)
    XCTAssertTrue(
      events.contains { if case .cursedTriggered(id: 705, _) = $0 { true } else { false } }
    )
    XCTAssertTrue(events.contains(.lastChance))
  }

  func testCursedPumpkinSpawnsAfterThreeSeconds() {
    var sim = GameSimulation(seed: 44, mode: .moonRush)
    var sawCursed = false
    for _ in 0..<1_800 {
      _ = sim.step()
      if sim.state.pumpkins.contains(where: { $0.kind == .cursed }) {
        sawCursed = true
        break
      }
    }
    XCTAssertTrue(sawCursed)
  }
}
