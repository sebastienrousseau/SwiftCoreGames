<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Migration guide

## 0.0.23 to 0.0.24

No source change is needed. `Package.resolved` may move SwiftCore from 0.2.0 to
0.0.5: that is newer code, under a lower number.

## GameEngineLib (0.0.20 or earlier) to SwiftCoreGames

| Before | After |
| :--- | :--- |
| `https://github.com/sebastienrousseau/GameEngineLib.git` | `https://github.com/sebastienrousseau/SwiftCoreGames.git` |
| `import GameEngineLib` | `import SwiftCoreGames` |
| `FruitSliceEngine` | `SliceEngine` |

A replay recorded with another `GameSimulation.rulesVersion` is refused, not
converted.

## Requirement form

Write the dependency with an upper bound:

```swift
.package(url: "https://github.com/sebastienrousseau/SwiftCoreGames.git", .upToNextMinor(from: "0.0.24"))
```

Versions move in `0.0.1` steps, so this keeps you on the 0.0.x series.
