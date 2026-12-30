# Changelog

## [0.0.24] - 2026-12-30

### Added

- **Every public symbol is documented**: 438 had no comment. `make docs` builds the DocC reference and fails on a new one without a comment.
- **One command runs every check**: `make check` compares the public API with the last release, enforces 100% coverage, runs the README's own code in a new package, replays the fuzz corpus and rebuilds the release archive byte for byte. CI runs the same targets, and tests on Linux with Swift 6.2 and 6.4 for the first time.
- **Replays from strangers are fuzzed**: the fuzz target now decodes and verifies replays, reads settings and progress, and plays the slicing engine.
- CodeQL analysis of the Swift and workflow code.
- Migration guide, toolchain and packaging policies, issue forms, and a dependency baseline that may only shrink.
- Releases verify the signed tag before building, and carry an SPDX bill of materials.

### Changed

- **SwiftCore is required as 0.0.5 up to, not including, 0.1.0**: the open range picked a stray `v0.2.0` tag that is older code than 0.0.5.
- The README follows the portfolio template, and its Quick Start is a program CI runs.

### Fixed

- README, metadata and documents still used the package's old name, GameEngineLib, and links to it.
- `actionlint` findings no longer pass unnoticed.

## [0.0.23] - 2026-12-18

- Add `DuelScoreState` for two players on a split arena.

## [0.0.22] - 2026-12-18

- Add the Tux Arctic world.

## [0.0.21] - 2026-12-18

- Rename the package from GameEngineLib to SwiftCoreGames, and `FruitSliceEngine` to `SliceEngine`.
- Use `SeededRandomNumberGenerator` from SwiftCore.
- Add a short slow-motion window after a blitz combo.

## [0.0.20] - 2026-12-18

- Add kid mode, the sticker catalogue and the parental gate question.

## [0.0.19] - 2026-12-18

- A cursed boss splits into smaller pumpkins; quick moves leave a frost trail that slows bombs.

## [0.0.18] - 2026-12-18

- Add three worlds (`GameWorldTheme`) and player ranks.

## [0.0.17] - 2026-12-16

- Shorten the combo window to 0.18 s; add blitz, parry, soul harvest and boss finisher.

## [0.0.16] - 2026-12-16

- Move bombs that spawn too close to a pumpkin.

## [0.0.15] - 2026-12-16

- A collision with a pumpkin or a bomb costs the ghost a life.

## [0.0.14] - 2026-12-16

- Add waves from several angles and bosses that take several hits.

## [0.0.13] - 2026-12-15

- Add `FruitSliceEngine` with thrown targets; remove the blade's overheat lockout.

## [0.0.12] - 2026-12-15

- Add blade stamina, tighter hit areas, earlier cursed pumpkins and a penalty for dropped targets.

## [0.0.11] - 2026-12-15

- Add power pick-ups, blades, stages, swipe combos, critical slices and `GhostReplayPlayer`.

## [0.0.10] - 2026-12-13

- Count the mission reward in `ectoplasmAwarded`; remove force unwraps.
- Adopt the L3 repository standards, fuzz tests and the release workflow.

## [0.0.9] - 2026-10-13

### Added

- Sword slice mechanic (`InputAction.slice(from:to:)`) for 1:1 touch/pointer fruit-ninja slicing.
- Deterministic pumpkin slicing, combo tracking, and sweet collection without player damage penalties.
- Comprehensive unit test coverage for all slice behaviors, maintaining 100% line and function coverage.

## [0.0.8] - 2026-10-13

### Added

- Canonical README documentation conforming to repository gold standards.
- Project governance documentation including AGENTS.md and CODE_OF_CONDUCT.md.

### Changed

- Updated license grants to dual Apache-2.0 OR MIT with aligned SPDX identifiers.

## [0.0.7] - 2026-08-04

- Enforce 100% function and line coverage for the deterministic engine in CI.
- Add focused coverage for frenzy, replay validation, input routing, ranking, settings, and effects.

## [0.0.6] - 2026-08-03

- Fix a 32-bit integer shift trap when constructing seeded simulations on WebAssembly.

## [0.0.5] - 2026-08-03

- Add versioned player progression with missions, levels, rewards, and cosmetic unlocks.
- Add per-mode run summaries and replay digests for trusted score submission.
- Expand accessible control settings with legacy-save migration.
- Add bounded input sensitivity and assist-mode difficulty scaling.
- Add configurable simulation difficulty without coupling rules to display size.
- Enforce strict Swift formatting and collect test coverage in CI.

## [0.0.4] - 2026-08-03

- Add paced wave scheduling to the authoritative simulation.
- Add Classic Raid, Moon Rush, Spirit Zen, Daily Haunt, and Boss Raid rules.
- Add target, armored, and cursed pumpkin roles.
- Add near-miss rewards, frenzy multipliers, last-chance events, and statistics.
- Add deterministic sweet pickup and inventory-recharge lifecycles.
- Add a semantic input router for digital, pointer, touch, remote, and controller hosts.
- Validate 100,000 generated wave windows in the expanded test suite.

## [0.0.3] - 2026-08-03

- Add a deterministic fixed-timestep `GameSimulation`.
- Add semantic move, direct-move, dash, shriek, and pause input actions.
- Add renderer-independent game events and normalized game state.
- Add versioned replay recording and stable quantized state digests.
- Add seeded wave composition and reaction-window safety validation.
- Make `GameSession` codable for replay and persistence infrastructure.
- Expand deterministic, bounds, replay, action, and wave tests.

## [0.0.2] - 2026-07-31

- Add shuffled seven-lane spawn distribution.

## [0.0.1] - 2026-07-31

- Initial reusable rules, spawning, combo, settings, and leaderboard package.
