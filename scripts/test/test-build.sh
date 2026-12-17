#!/usr/bin/env sh
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)"
TEST_CFG_DIR="$(mktemp -d /tmp/steam-auto-proton-test-XXXXXX)"

cleanup() {
    rm -rf "$TEST_CFG_DIR"
}
trap cleanup EXIT INT TERM

cd "$PROJECT_DIR"
cargo build

XDG_CONFIG_HOME="$TEST_CFG_DIR" ./target/debug/steam-auto-proton-qt "$@"