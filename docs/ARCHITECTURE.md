<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Architecture

SwiftCoreGames is one Swift module without a renderer. It depends on SwiftCore
for its random generator and state digest, and on Foundation.

## Source files

| File | Holds |
| :--- | :--- |
| `GameSimulation.swift` | The raid: one tick at a time, from an `InputFrame` to a list of `GameEvent` |
| `SliceEngine.swift` | The slicing arcade: thrown targets, bombs, bosses, combos |
| `ArcadeMechanics.swift` | Blades, stages, powers and swipe scoring, used by both engines |
| `SimulationModels.swift` | `GameState`, its parts, the events and the tuning values |
| `InputAction.swift` | Actions, and the router that turns keys, touch and pointers into them |
| `Replay.swift`, `GhostReplay.swift` | Recording, verifying and playing back a run |
| `SpawnDirector.swift`, `WaveComposer.swift` | Where and when targets enter |
| `GameRules.swift`, `GameSession.swift`, `ComboTracker.swift` | Scores, lives and charges |
| `Progression.swift`, `Leaderboard.swift`, `GameSettings.swift` | What is kept between runs |
| `GameWorldTheme.swift` | Worlds, ranks, daily challenge, stickers, parental gate, duel score |

## How it fits together

```mermaid
flowchart LR
  accTitle: From input to pixels
  accDescr: The host sends keys, touch and pointer input to the router. The router gives the engine one input frame per tick. The engine returns events and a state, which the host draws. The recorded frames can be verified later.
  host["Host application"] --> router["SemanticInputRouter"]
  router -- "InputFrame" --> engine["GameSimulation"]
  engine -- "GameEvent, GameState" --> host
  router -- "InputCommand" --> replay["GameReplay"]
  replay --> verifier["ReplayVerifier"]
  verifier -- "digest" --> server["Score server"]
```

**Figure 1.** One tick of a run, and how a server checks it afterwards.

Terms: a *tick* is 1/60 s of game time; the *digest* is a 64-bit FNV-1a hash of
the quantised state. The host owns time, drawing and sound. State is a value, so a
snapshot is a copy.

## Known limits

- `GameSimulation.swift` and `SliceEngine.swift` are longer than 500 lines, and
  their `step` and `slice` functions longer than 60. The family plan has the item
  that splits them.
- Determinism is tested on macOS and Linux. WebAssembly is built by PumkinRaidApp,
  not here.

## Decisions

Architectural decisions are recorded in [`docs/adr/`](adr/).
