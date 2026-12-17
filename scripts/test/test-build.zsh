#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
PROJECT_DIR="${SCRIPT_DIR:h}"
TEST_CFG_DIR="$(mktemp -d /tmp/steam-auto-proton-test-XXXXXX)"

cleanup() {
    rm -rf "$TEST_CFG_DIR"
}
trap cleanup EXIT INT TERM

cd "$PROJECT_DIR"
cargo build

XDG_CONFIG_HOME="$TEST_CFG_DIR" ./target/debug/steam-auto-proton-qt "$@"