<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

<p align="center">
  <img src="https://cloudcdn.pro/swiftcoregames/v1/logos/swiftcoregames.svg" alt="SwiftCoreGames logo" width="128" />
</p>

<h1 align="center">SwiftCoreGames</h1>

<p align="center">
  A deterministic, renderer-independent game engine in pure Swift, for Apple platforms, Linux and WebAssembly.
</p>

<p align="center">
  <a href="https://github.com/sebastienrousseau/SwiftCoreGames/actions"><img src="https://img.shields.io/github/actions/workflow/status/sebastienrousseau/SwiftCoreGames/ci.yml?style=for-the-badge&logo=github" alt="Build" height="28" /></a>
  <a href="https://swift.org/package-manager/"><img src="https://img.shields.io/badge/SwiftPM-compatible-fc8d62?style=for-the-badge&logo=swift" alt="SwiftPM" height="28" /></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/sebastienrousseau/SwiftCoreGames"><img src="https://img.shields.io/ossf-scorecard/github.com/sebastienrousseau/SwiftCoreGames?style=for-the-badge&label=OpenSSF%20Scorecard&logo=openssf" alt="OpenSSF Scorecard" height="28" /></a>
  <a href="https://www.bestpractices.dev/projects/18106"><img src="https://www.bestpractices.dev/projects/18106/badge" alt="OpenSSF Best Practices" height="28" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0%20OR%20MIT-blue.svg?style=for-the-badge" alt="License: Apache-2.0 OR MIT" height="28" /></a>
  <a href="docs/POLICIES.md"><img src="https://img.shields.io/badge/Swift-6.2%2B-93450a.svg?style=for-the-badge&logo=swift" alt="Swift 6.2+" height="28" /></a>
</p>

<p align="center">
  <img src="https://cloudcdn.pro/swiftcoregames/v1/images/demo-0.0.24.gif" alt="Terminal showing the Quick Start program of SwiftCoreGames and its output" width="100%" />
</p>

---

## Contents

**Getting started**

- [Install](#install): add the package with SwiftPM
- [Requirements](#requirements): platforms and the minimum toolchain
- [Quick Start](#quick-start): a program that runs as it is

**The SwiftCoreGames ecosystem**

- [The SwiftCoreGames ecosystem](#the-swiftcoregames-ecosystem): the packages around it

**Library reference**

- [Capabilities at a glance](#capabilities-at-a-glance): what each type is for
- [Ecosystem comparison](#ecosystem-comparison): what has and has not been compared
- [Benchmarks](#benchmarks): what is measured
- [Features](#features): what to expect from it
- [Configuration](#configuration): what can be set
- [Examples](#examples): more code

**Operational**

- [When not to use SwiftCoreGames](#when-not-to-use-swiftcoregames): limitations
- [Development](#development): one command for every check
- [Security](#security): reporting and supply chain
- [Documentation](#documentation): all reference documents
- [Stability guarantees](#stability-guarantees): what may change
- [License](#license): Apache-2.0 or MIT

---

## Install

### As a Swift package

```swift
dependencies: [
  .package(url: "https://github.com/sebastienrousseau/SwiftCoreGames.git", .upToNextMinor(from: "0.0.24")),
]
```

Then add `.product(name: "SwiftCoreGames", package: "SwiftCoreGames")` to your target. In
Xcode, use **File > Add Package Dependencies** with the same URL.

---

## Requirements

| Target | Needs |
| :--- | :--- |
| macOS 14, iOS 17, tvOS 17 or later | Swift 6.2 or later (Xcode 26) |
| Linux | Swift 6.2 or later |
| Browser | Swift 6.2 or later and its WebAssembly SDK |

### Minimum toolchain policy

| Toolchain | Minimum | Tested in CI | Raised by |
| :--- | :--- | :--- | :--- |
| Swift | 6.2 (`swift-tools-version`) | 6.2 and 6.4 on Linux, the current Xcode on macOS | A release that says so under **Changed** |
| Platforms | iOS 17, macOS 14, tvOS 17, Linux and WebAssembly | macOS and Linux run the tests | A release that says so under **Changed** |
| Python (checks only) | 3.10 | The runner's own version | Never affects users of the package |

---

## Quick Start

```swift
import SwiftCoreGames

var simulation = GameSimulation(seed: 42)
var replay = GameReplay(seed: 42, mode: simulation.state.mode)

for tick in 1...300 {
  let action = InputAction.move(x: tick % 60 < 30 ? 1 : -1, y: 0)
  replay.record(action, at: UInt64(tick))
  _ = simulation.step(InputFrame(actions: [action]))
}

let verified = try ReplayVerifier.run(replay, through: simulation.state.tick)
print("score \(simulation.state.session.score) after \(simulation.state.tick) ticks")
print("replay matches: \(verified.digest == simulation.digest)")
```

The seed and the inputs fix the whole run, so running them again gives the same
digest on every platform.

---

## The SwiftCoreGames ecosystem

The Swift packages under PumkinRaidApp build on each other and share one
[implementation plan](https://github.com/sebastienrousseau/PumkinRaidApp/blob/main/docs/IMPLEMENTATION-PLAN.md).

| Component | Purpose | Use case |
| :--- | :--- | :--- |
| [SwiftCore](https://github.com/sebastienrousseau/SwiftCore) | Clocks, random generators, digests, versioned storage | Anything that must give the same result twice |
| [SwiftCoreGames](https://github.com/sebastienrousseau/SwiftCoreGames) | Deterministic game rules without a renderer | Arcade games, replays, simulation servers |
| [SwiftCoreWave](https://github.com/sebastienrousseau/SwiftCoreWave) | WAV and PCM audio, waveforms, level meters | Players, editors, meters |
| [PumkinRaidApp](https://github.com/sebastienrousseau/PumkinRaidApp) | The game built on all three | iOS, macOS, tvOS, Linux, browser |

---

## Capabilities at a glance

| Area | Capability | Status |
| :--- | :--- | :--- |
| Simulation | Fixed-timestep `GameSimulation`, 60 ticks per second, events for the renderer | Stable |
| Slicing arcade | `SliceEngine`: tossed targets, bombs, bosses, combos, four worlds | Stable |
| Replays | `GameReplay`, `ReplayVerifier`, `GhostReplayPlayer` | Stable |
| Waves | `SpawnDirector` and `WaveComposer`, checked for a way through | Stable |
| Input | `SemanticInputRouter` for keys, touch, pointer, remote and controller | Stable |
| Progress | Missions, levels, cosmetics, leaderboards, settings | Stable |

---

## Ecosystem comparison

SwiftCoreGames has not been measured against another engine, so this README
makes no comparison. SpriteKit, Godot and Unity draw as well as simulate;
SwiftCoreGames only simulates, and works beside a renderer.

---

## Benchmarks

No timings are published yet. What the tests do prove: a simulated hour of
Spirit Zen keeps the state finite and bounded, and 100,000 generated wave
windows all leave a way through.

---

## Features

- **No renderer:** no dependency on SwiftUI, SpriteKit, UIKit or AppKit.
- **Reproducible:** a run is its rules version, seed and inputs. Frame rate does
  not change the result.
- **Verifiable scores:** a server can run a player's replay and compare digests.
- **Five raid modes:** Classic Raid, Moon Rush, Spirit Zen, Daily Haunt and Boss
  Raid.
- **Accessible settings:** assist mode, input sensitivity, reduced motion, high
  contrast and captions are part of the model.

---

## Configuration

There is no global configuration. `SimulationConfiguration` holds the tuning
values (ghost speed, hit radius, recharge times, difficulty) and clamps them to
usable ranges; `GameSettings` holds the player's preferences.

---

## Examples

Play a recorded run beside a live one:

```swift
var opponent = try GhostReplayPlayer(replay: replay)
let snapshot = opponent.advance()
print(snapshot.position, snapshot.score)
```

[PumkinRaidApp](https://github.com/sebastienrousseau/PumkinRaidApp) is a complete
game on this engine, with SpriteKit, SDL2 and browser renderers.

---

## When not to use SwiftCoreGames

- **You need 3D or rigid-body physics.** The engine moves and tests circles in
  2D.
- **You want drawing, audio or a scene editor.** The host application does those.
- **You need replays to survive an upgrade.** A replay runs only on the rules
  version that recorded it.

---

## Development

```bash
make help
make check
```

`make check` runs what CI runs; [DEVELOPMENT.md](DEVELOPMENT.md) says what it
needs.

---

## Security

The engine reads replays and saves that may come from another player. Decoding
and verification are fuzzed, and an input that crashes them is a vulnerability.
Report one as [`SECURITY.md`](SECURITY.md) says.

Commits and tags are signed with the key in [`KEYS.asc`](KEYS.asc);
[VERIFYING.md](docs/VERIFYING.md) shows how to check them. Each release carries
checksums, an SPDX bill of materials and build provenance. Actions are pinned to
commits, ClusterFuzzLite runs every day, and pinned packages are checked for
advisories every day.

---

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Migration guide](docs/MIGRATION.md)
- [Policies](docs/POLICIES.md): toolchain, API, coverage, packaging
- [Architecture decisions](docs/adr/)
- [Verifying releases](docs/VERIFYING.md)
- [Development](DEVELOPMENT.md) and [contributing](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)
- [Implementation plan](docs/IMPLEMENTATION-PLAN.md), shared with PumkinRaidApp

`make docs` builds the API reference with DocC.

---

## Stability guarantees

- **Versions** move in `0.0.1` steps. A release that breaks the public API says
  so in [MIGRATION.md](docs/MIGRATION.md); CI compares each change with the last
  release.
- **Results:** a change that alters the outcome of the same seed and inputs
  raises `GameSimulation.rulesVersion`.

---

## License

Copyright © 2026 <a href="https://sebastienrousseau.com/" rel="author">Sebastien Rousseau</a>. All rights reserved.

Licensed under the [Apache License, Version 2.0](LICENSE-APACHE) or the
[MIT License](LICENSE-MIT), at your option.
