#!/bin/bash
# Runs the quick tests. Options are passed on, for example: ./test.sh --filter DragGestureTests
set -euo pipefail
cd "$(dirname "$0")"
# With the Command Line Tools alone, Swift often fails to find the macros of its own testing library.
MACROS="$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
if [ -d "$MACROS" ]; then set -- -Xswiftc -plugin-path -Xswiftc "$MACROS" "$@"; fi
exec swift test "$@"
