#!/usr/bin/env bats
# bin/agent-backup - installs and checks the agents that take over at Claude's
# limit. Every tool it would install or call is a stub.

load test_helper/common

SCRIPT="$DOTFILES_DIR/bin/agent-backup"

stub() {
    mkdir -p "$(dirname "$1")"
    { echo '#!/usr/bin/env bash'; cat; } > "$1"
    chmod +x "$1"
}

setup() {
    [[ "$(uname -s)" == Linux ]] || skip "Linux only"
    ((EUID != 0)) || skip "agent-backup refuses root"
    setup_test_env
    export HOME="$TEST_HOME" STUB_LOG="$TEST_TEMP_DIR/log" STATE="$TEST_TEMP_DIR/state"
    export HOMELAB_DIR="$TEST_TEMP_DIR/homelab" ORCHESTRATOR_DIR="$TEST_TEMP_DIR/orchestrator"
    STUB_BIN="$TEST_TEMP_DIR/bin"
    mkdir -p "$STATE"
    touch "$STUB_LOG"
    stub "$HOMELAB_DIR/host/agents.sh" <<< 'echo "agents.sh $*" >> "$STUB_LOG"; exit "${AGENTS_RC:-0}"'
    stub "$ORCHESTRATOR_DIR/.venv/bin/python" <<< 'echo "backup: off"; echo "python $*" >> "$STUB_LOG"'
    mkdir -p "$ORCHESTRATOR_DIR/scripts/linux"
    touch "$ORCHESTRATOR_DIR/scripts/linux/backup.py"
    stub "$STUB_BIN/docker" <<'STUB'
[[ "$1 $2" == "image inspect" ]] && { [[ -e "$STATE/image" ]]; exit; }
[[ "$1" == build ]] && { echo "docker build" >> "$STUB_LOG"; touch "$STATE/image"; }
exit 0
STUB
    stub "$STUB_BIN/npm" <<'STUB'
echo "npm $*" >> "$STUB_LOG"
mkdir -p "$HOME/.local/bin"; printf '#!/bin/sh\n' > "$HOME/.local/bin/t3"; chmod +x "$HOME/.local/bin/t3"
STUB
    stub "$STUB_BIN/hermes" <<< '[[ "$2" == get ]] && echo "${HERMES_HAS:-muse-glimmer-1.5:30b}"; [[ "$2" == set ]] && echo "hermes $*" >> "$STUB_LOG"; exit 0'
    # The model answers, so claude-backup --check has nothing to ask for.
    stub "$STUB_BIN/curl" <<< 'echo "{\"models\":[{\"name\":\"muse-glimmer-1.5:30b\"}]}"'
    for tool in socat tmux ollama claude; do stub "$STUB_BIN/$tool" <<< 'exit 0'; done
    export PATH="$STUB_BIN:/usr/bin:/bin"
}

teardown() {
    cleanup_test_env
}

@test "agent-backup dry run changes nothing" {
    run "$SCRIPT"
    assert_output --partial "would   build the pi-box image"
    assert_output --partial "would   npm install t3@"
    grep -qx 'agents.sh --check' "$STUB_LOG"
    run grep -E 'docker build|npm|hermes' "$STUB_LOG"
    assert_failure
    [[ ! -e "$HOME/.local/bin/pi-box" ]]
}

@test "agent-backup --apply installs, and a second run has nothing to do" {
    run "$SCRIPT" --apply
    assert_success
    grep -qx 'agents.sh ' "$STUB_LOG"
    grep -q 'npm install --global --prefix' "$STUB_LOG"
    [[ -L "$HOME/.local/bin/claude-backup" ]]
    [[ -L "$HOME/.local/bin/pi-box" && -L "$HOME/.local/bin/pi" ]]
    : > "$STUB_LOG"
    run "$SCRIPT" --apply
    assert_success
    assert_output --partial "Everything already in place."
    run grep -E 'docker build|npm|hermes' "$STUB_LOG"
    assert_failure
}

@test "agent-backup leaves another pi alone" {
    stub "$STUB_BIN/pi" <<< 'exit 0'
    run "$SCRIPT" --apply
    assert_success
    assert_output --partial "runs outside the container"
    [[ ! -e "$HOME/.local/bin/pi" ]]
}

@test "agent-backup points a Hermes on another model at Muse's own server" {
    HERMES_HAS=gpt-oss:20b run "$SCRIPT" --apply
    grep -q 'hermes config set model.default muse-glimmer-1.5:30b' "$STUB_LOG"
    grep -q 'hermes config set model.base_url http://127.0.0.1:11435/v1' "$STUB_LOG"
}

@test "agent-backup only reads the factory's switch" {
    run "$SCRIPT" --apply
    assert_output --partial "backup: off"
    [[ "$(grep -c '^python' "$STUB_LOG")" == 1 ]]
    grep -q 'backup.py status$' "$STUB_LOG"
}

@test "agent-backup exits 1 and lists what is left while a step is yours" {
    AGENTS_RC=1 run "$SCRIPT" --apply
    assert_failure
    assert_output --partial "Still to do:"
    rm -r "$HOMELAB_DIR"
    run "$SCRIPT" --apply
    assert_failure
    assert_output --partial "pull the homelab repo"
}

@test "agent-backup on a Mac sets up claude-backup and nothing else" {
    stub "$STUB_BIN/uname" <<< 'echo Darwin'
    stub "$STUB_BIN/curl" <<< 'exit 7'
    run "$SCRIPT" --apply
    assert_failure
    assert_output --partial "claude-backup --key"
    [[ -L "$HOME/.local/bin/claude-backup" && ! -s "$STUB_LOG" ]]
}
