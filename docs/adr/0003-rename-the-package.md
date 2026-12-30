<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0003: Rename GameEngineLib to SwiftCoreGames

- **Status**: Accepted
- **Date**: 2026-12-18 (recorded 2026-12-30)

## Context

The package was published as `GameEngineLib`. SwiftCore became the shared
foundation of the portfolio, and the old name hid that this package builds on
it.

## Decision

Name the repository, the package, the module and the product `SwiftCoreGames`.

## Consequences

Code that imports `GameEngineLib` has to change its dependency and its import;
[MIGRATION.md](../MIGRATION.md) lists every change. The README, metadata and
documents kept the old name until 0.0.24, which corrects them.
