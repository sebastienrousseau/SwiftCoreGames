/// A recorded run: its seed, mode and inputs.
public struct GameReplay: Equatable, Codable, Sendable {
  /// Rules version the run was recorded with.
  public let rulesVersion: Int
  /// Seed of the run.
  public let seed: UInt64
  /// Mode of the run.
  public let mode: GameMode
  /// The recorded inputs, in tick order.
  public private(set) var commands: [InputCommand]

  /// Creates a replay and sorts `commands` by tick.
  public init(
    rulesVersion: Int = GameSimulation.rulesVersion,
    seed: UInt64,
    mode: GameMode,
    commands: [InputCommand] = []
  ) {
    self.rulesVersion = rulesVersion
    self.seed = seed
    self.mode = mode
    self.commands = commands.sorted { $0.tick < $1.tick }
  }

  /// Appends an action; call it with ticks that never go back.
  public mutating func record(_ action: InputAction, at tick: UInt64) {
    commands.append(InputCommand(tick: tick, action: action))
  }
}

/// Why a replay cannot be verified.
public enum ReplayVerificationError: Error, Equatable, Sendable {
  /// The replay was recorded with rules this version does not run.
  case unsupportedRulesVersion(Int)
  /// The commands are not in tick order.
  case commandOrder
}

/// The outcome of running a replay.
public struct ReplayResult: Equatable, Codable, Sendable {
  /// State after the last tick that ran.
  public let finalState: GameState
  /// Digest of that state.
  public let digest: UInt64
}

/// Runs replays to check a claimed result.
public enum ReplayVerifier {
  /// Runs a replay up to `finalTick`, or to the end of the game if that comes first.
  public static func run(
    _ replay: GameReplay,
    through finalTick: UInt64,
    configuration: SimulationConfiguration = .standard
  ) throws -> ReplayResult {
    guard replay.rulesVersion == GameSimulation.rulesVersion else {
      throw ReplayVerificationError.unsupportedRulesVersion(replay.rulesVersion)
    }
    guard zip(replay.commands, replay.commands.dropFirst()).allSatisfy({ $0.tick <= $1.tick })
    else {
      throw ReplayVerificationError.commandOrder
    }

    var simulation = GameSimulation(
      seed: replay.seed,
      mode: replay.mode,
      configuration: configuration
    )
    var commandIndex = 0
    while simulation.state.tick < finalTick, !simulation.state.isGameOver {
      let nextTick = simulation.state.tick + 1
      var actions: [InputAction] = []
      while commandIndex < replay.commands.count, replay.commands[commandIndex].tick == nextTick {
        actions.append(replay.commands[commandIndex].action)
        commandIndex += 1
      }
      _ = simulation.step(InputFrame(actions: actions))
    }
    return ReplayResult(finalState: simulation.state, digest: simulation.digest)
  }
}
