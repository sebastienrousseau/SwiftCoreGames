#!/bin/sh
set -eu

swift test --enable-code-coverage

BIN_PATH="$(swift build --show-bin-path)"
PROFILE="$BIN_PATH/codecov/default.profdata"
TEST_BINARY="$BIN_PATH/SwiftCoreGamesPackageTests.xctest/Contents/MacOS/SwiftCoreGamesPackageTests"

REPORT="$(
  xcrun llvm-cov report "$TEST_BINARY" \
    -instr-profile="$PROFILE" \
    -ignore-filename-regex='(Tests|\.build)'
)"
printf '%s\n' "$REPORT"

TOTAL="$(printf '%s\n' "$REPORT" | awk '/^TOTAL/{print $0}')"
FUNCTION_COVERAGE="$(printf '%s\n' "$TOTAL" | awk '{print $7}')"
LINE_COVERAGE="$(printf '%s\n' "$TOTAL" | awk '{print $10}')"

if [ "$FUNCTION_COVERAGE" != "100.00%" ] || [ "$LINE_COVERAGE" != "100.00%" ]; then
  echo "Coverage gate failed: functions=$FUNCTION_COVERAGE lines=$LINE_COVERAGE" >&2
  xcrun llvm-cov show "$TEST_BINARY" -instr-profile="$PROFILE" -ignore-filename-regex='(Tests|\.build)' \
    | grep -E '\|[[:space:]]*0\|' | head -n 40 >&2 || true
  exit 1
fi

echo "Coverage gate passed: functions=100.00% lines=100.00%"
