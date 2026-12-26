#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="${BUILD_DIR:-$PWD/.build}"
mkdir -p "$build"
swiftc -module-cache-path "$build/cache" Sources/SwitchLogic.swift Tests/LogicTests.swift -o "$build/LogicTests"
"$build/LogicTests"
swiftc -module-cache-path "$build/cache" Sources/SwitchLogic.swift Sources/Keyboard.swift \
    Tests/CallbackTests.swift -o "$build/CallbackTests"
"$build/CallbackTests"
case "${1:-}" in
    "") exit 0 ;;
    --layouts|--stress) suite=LayoutTests ;;
    --observer) suite=ObserverTests ;;
    *) echo 'Usage: test.sh [--layouts | --stress | --observer]' >&2; exit 2 ;;
esac
swiftc -module-cache-path "$build/cache" -O Sources/SwitchLogic.swift Sources/Keyboard.swift \
    Tests/Mapping.swift "Tests/$suite.swift" -o "$build/$suite"
"$build/$suite" "$1"
