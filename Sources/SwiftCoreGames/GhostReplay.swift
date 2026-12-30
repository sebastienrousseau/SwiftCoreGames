// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Lightweight snapshot of an asynchronous ghost opponent at a single simulation tick.
public struct GhostSnapshot: Equatable, Codable, Sendable {
  /// Tick the snapshot was taken at.
  public let tick: UInt64
  /// Where the ghost is, in playfield coordinates from 0 to 1.
  public let position: Vector2
  /// Score at that tick.
  public let score: Int
  /// Whether the recorded run has ended.
  public let isFinished: Bool
}

/// Steps a recorded `GameReplay` tick-by-tick alongside a live run for asynchronous
/// ghost duels and replay preview UI.
public struct GhostReplayPlayer: Sendable {
  private var simulation: GameSimulation
  private let commands: [InputCommand]
  private var commandIndex = 0

  /// Creates a player; throws when the rules version or command order is wrong.
  public init(
    replay: GameReplay,
    configuration: SimulationConfiguration = .standard
  ) throws {
    guard replay.rulesVersion == GameSimulation.rulesVersion else {
      throw ReplayVerificationError.unsupportedRulesVersion(replay.rulesVersion)
    }
    guard zip(replay.commands, replay.commands.dropFirst()).allSatisfy({ $0.tick <= $1.tick })
    else {
      throw ReplayVerificationError.commandOrder
    }
    simulation = GameSimulation(
      seed: replay.seed,
      mode: replay.mode,
      configuration: configuration
    )
    commands = replay.commands
  }

  /// The recorded run as it stands now.
  public var currentSnapshot: GhostSnapshot {
    GhostSnapshot(
      tick: simulation.state.tick,
      position: simulation.state.ghost.position,
      score: simulation.state.session.score,
      isFinished: simulation.state.isGameOver
    )
  }

  /// Digest of the recorded run's state, for comparing two devices.
  public var digest: UInt64 { simulation.digest }

  /// Advances the ghost replay by one simulation tick and returns its new snapshot.
  @discardableResult
  public mutating func advance() -> GhostSnapshot {
    guard !simulation.state.isGameOver else { return currentSnapshot }
    let nextTick = simulation.state.tick + 1
    var actions: [InputAction] = []
    while commandIndex < commands.count, commands[commandIndex].tick == nextTick {
      actions.append(commands[commandIndex].action)
      commandIndex += 1
    }
    _ = simulation.step(InputFrame(actions: actions))
    return currentSnapshot
  }
}
