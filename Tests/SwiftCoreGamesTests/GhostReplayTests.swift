import XCTest

@testable import SwiftCoreGames

final class GhostReplayTests: XCTestCase {
  func testGhostReplayMatchesReplayVerifierDigest() throws {
    var replay = GameReplay(seed: 42, mode: .classicRaid)
    replay.record(.move(x: 1, y: 0), at: 1)
    replay.record(.move(x: 1, y: 0), at: 2)
    replay.record(.slice(from: Vector2(x: 0.1, y: 0.5), to: Vector2(x: 0.9, y: 0.5)), at: 5)

    let expected = try ReplayVerifier.run(replay, through: 10)
    var player = try GhostReplayPlayer(replay: replay)
    for _ in 0..<10 {
      _ = player.advance()
    }

    XCTAssertEqual(player.digest, expected.digest)
    XCTAssertEqual(player.currentSnapshot.score, expected.finalState.session.score)
    XCTAssertEqual(player.currentSnapshot.tick, 10)
  }

  func testSpecialPowerPickupActivatesOnSlice() {
    var sim = GameSimulation(seed: 17)
    let pickup = PickupState(
      id: 777,
      kind: 0,
      position: Vector2(x: 0.5, y: 0.5),
      speed: 0,
      specialPower: .freeze
    )
    sim.injectForTesting(pickup: pickup)
    _ = sim.step(
      InputFrame(actions: [.slice(from: Vector2(x: 0.2, y: 0.5), to: Vector2(x: 0.8, y: 0.5))])
    )
    XCTAssertTrue(sim.arcadePower.isFrozen)
    XCTAssertNil(sim.state.pickup)
  }

  func testGhostReplayRejectsUnsupportedRulesVersion() {
    let bad = GameReplay(rulesVersion: 999, seed: 1, mode: .classicRaid)
    XCTAssertThrowsError(try GhostReplayPlayer(replay: bad)) { error in
      XCTAssertEqual(error as? ReplayVerificationError, .unsupportedRulesVersion(999))
    }
  }

  func testGhostReplayRejectsOutOfOrderCommands() {
    var outOfOrder = GameReplay(seed: 1, mode: .classicRaid)
    outOfOrder.record(.move(x: 1, y: 0), at: 5)
    outOfOrder.record(.move(x: -1, y: 0), at: 2)
    XCTAssertThrowsError(try GhostReplayPlayer(replay: outOfOrder)) { error in
      XCTAssertEqual(error as? ReplayVerificationError, .commandOrder)
    }
  }
}
