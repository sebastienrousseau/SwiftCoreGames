// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

@_cdecl("LLVMFuzzerTestOneInput")
public func fuzzOneInput(_ data: UnsafePointer<UInt8>, _ size: Int) -> Int32 {
  let bytes = Array(UnsafeBufferPointer(start: data, count: size))
  guard !bytes.isEmpty else { return 0 }
  let seed = bytes.prefix(8).reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
  var simulation = GameSimulation(seed: seed, mode: .classicRaid)
  for byte in bytes.dropFirst(min(8, bytes.count)).prefix(64) {
    let moveX = Double(Int(byte & 0x03) - 1)
    let moveY = Double(Int((byte >> 2) & 0x03) - 1)
    var actions: [InputAction] = [.move(x: moveX, y: moveY)]
    if (byte & 0x10) != 0 { actions.append(.shriek) }
    _ = simulation.step(InputFrame(actions: actions))
  }

  playSlices(bytes, seed: seed)
  replayDecoded(Data(bytes))
  return 0
}

/// Slices along arbitrary lines, including ones far off the playfield.
private func playSlices(_ bytes: [UInt8], seed: UInt64) {
  let mode = ArcadeMode.allCases[Int(bytes[0]) % ArcadeMode.allCases.count]
  var engine = SliceEngine(seed: seed, mode: mode)
  var from = Vector2(x: 0.5, y: 0.5)
  for pair in stride(from: 0, to: min(bytes.count - 1, 128), by: 2) {
    let to = Vector2(x: Double(bytes[pair]) / 128 - 0.5, y: Double(bytes[pair + 1]) / 128 - 0.5)
    _ = engine.step(deltaTime: 0.05, ghostPosition: from)
    _ = engine.slice(from: from, to: to, isFreshFlick: bytes[pair] & 1 == 0)
    from = to
  }
}

/// Reads the input as a replay another player sent, and verifies it.
private func replayDecoded(_ data: Data) {
  _ = try? JSONDecoder().decode(GameSettings.self, from: data)
  _ = try? JSONDecoder().decode(PlayerProgress.self, from: data)
  guard let replay = try? JSONDecoder().decode(GameReplay.self, from: data) else { return }
  _ = try? ReplayVerifier.run(replay, through: 300)
}
