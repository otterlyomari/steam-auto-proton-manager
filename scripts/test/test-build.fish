#!/usr/bin/env fish

set -l script_dir (path dirname (status filename))
set -l project_dir (path resolve "$script_dir/../..")
set -l test_cfg_dir (mktemp -d /tmp/steam-auto-proton-test-XXXXXX)

function cleanup --inherit-variable test_cfg_dir
    rm -rf "$test_cfg_dir"
end

function on_exit --on-event fish_exit
    cleanup
end

cd "$project_dir"
or exit $status

cargo build
or exit $status

set -lx XDG_CONFIG_HOME "$test_cfg_dir"
./target/debug/steam-auto-proton-qt $argv
set -l app_status $status

cleanup
exit $app_status