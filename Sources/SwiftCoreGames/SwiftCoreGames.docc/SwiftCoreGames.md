# ``SwiftCoreGames``

Game rules that run the same everywhere, without a renderer.

## Overview

A run is fixed by its rules version, its seed and its inputs. ``GameSimulation``
advances one tick at a time and returns the events a renderer shows;
``ReplayVerifier`` runs the same inputs again and compares the digest.

## Topics

### Simulation

- ``GameSimulation``
- ``SimulationConfiguration``
- ``GameState``
- ``GameEvent``
- ``InputFrame``
- ``InputAction``
- ``SemanticInputRouter``

### Slicing arcade

- ``SliceEngine``
- ``SliceEvent``
- ``ArcadeMode``
- ``ArcadePowerState``
- ``DuelScoreState``

### Replays

- ``GameReplay``
- ``ReplayVerifier``
- ``ReplayResult``
- ``GhostReplayPlayer``
- ``GhostSnapshot``

### Spawning and waves

- ``SpawnDirector``
- ``SpawnPlan``
- ``WaveComposer``

### Rules and progress

- ``GameRules``
- ``GameSession``
- ``ComboTracker``
- ``Leaderboard``
- ``PlayerProgress``
- ``ProgressionSystem``
- ``GameSettings``
