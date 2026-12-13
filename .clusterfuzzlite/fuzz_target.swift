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
  return 0
}
