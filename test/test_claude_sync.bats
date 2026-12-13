#!/usr/bin/env bats
# bin/claude-sync - adds the tracked Claude Code marketplaces, plugins and
# user-scope MCP servers through the `claude` CLI, and merges the tracked
# hooks into settings.json. A logging stub stands in for `claude` and HOME is
# a temp dir, so nothing here touches the real ~/.claude or ~/.claude.json.

load test_helper/common

SYNC="$DOTFILES_DIR/bin/claude-sync"
HOOKS="$DOTFILES_DIR/.config/claude/hooks.json"

setup() {
    setup_test_env
    export HOME="$TEST_HOME"
    export XDG_CONFIG_HOME="$TEST_HOME/.config"
    unset CLAUDE_CONFIG_DIR
    # Not Omarchy, whatever the host is.
    export PLATFORM_OS_RELEASE="$TEST_TEMP_DIR/os-release"
    export PLATFORM_OMARCHY_SYSTEM_DIR="$TEST_TEMP_DIR/no-omarchy"
    : > "$PLATFORM_OS_RELEASE"

    STUB_BIN="$TEST_TEMP_DIR/bin"
    CLAUDE_LOG="$TEST_TEMP_DIR/claude.log"
    STUB_STATE="$TEST_TEMP_DIR/state"
    export CLAUDE_LOG STUB_STATE
    mkdir -p "$STUB_BIN" "$STUB_STATE"
    echo '[]' > "$STUB_STATE/marketplaces.json"
    echo '[]' > "$STUB_STATE/plugins.json"
    cat > "$STUB_BIN/claude" <<'STUB'
#!/usr/bin/env bash
case "$*" in
    "plugin marketplace list --json") cat "$STUB_STATE/marketplaces.json" ;;
    "plugin list --json") cat "$STUB_STATE/plugins.json" ;;
    *) printf '%s\n' "$*" >> "$CLAUDE_LOG" ;;
esac
STUB
    for tool in uv uvx npx godot; do
        printf '#!/bin/sh\nexit 0\n' > "$STUB_BIN/$tool"
    done
    chmod +x "$STUB_BIN"/*
    export PATH="$STUB_BIN:$PATH"

    export GIMP_MCP_DIR="$TEST_TEMP_DIR/gimp-mcp"
    mkdir -p "$GIMP_MCP_DIR"
    : > "$GIMP_MCP_DIR/gimp_mcp_server.py"
}

teardown() {
    cleanup_test_env
}

everything_present() {
    jq -n '[{name:"claude-plugins-official"},{name:"impeccable"},{name:"agent-browser"},{name:"godot-claude-skills"},{name:"claude-hud"},{name:"lorenzos-claude-code"}]' \
        > "$STUB_STATE/marketplaces.json"
    sed -n '/^readonly PLUGINS=/,/'"'"'$/p' "$SYNC" | sed "s/^readonly PLUGINS='//; s/'\$//" |
        jq -R '{id: .}' | jq -s . > "$STUB_STATE/plugins.json"
    jq -n '{mcpServers: {gimp:{}, blender:{}, godot:{}, discord:{}}}' > "$HOME/.claude.json"
    mkdir -p "$HOME/.claude"
    jq '{hooks: .}' "$HOOKS" > "$HOME/.claude/settings.json"
}

# Run the tracked PreToolUse hook on a Bash tool call for <command>.
hook_says() {
    jq -n --arg c "$1" '{tool_name: "Bash", tool_input: {command: $c}}' |
        bash -c "$(jq -r '.PreToolUse[0].hooks[0].command' "$HOOKS")"
}

# Run the tracked pace-gate hook on <input> (default: a plain Agent call), with
# the fleet's last reading at <used> (0-1) and <left> seconds to the weekly reset.
pace_gate_says() {
    local used="$1" left="$2" input="${3:-}"
    [[ -n "$input" ]] || input='{"tool_name":"Agent","tool_input":{}}'
    mkdir -p "$TEST_TEMP_DIR/fleet"
    jq -n --argjson u "$used" --argjson l "$left" \
        '{unifiedWindows: {seven_day: {utilization: $u, resetsAt: (now + $l)}}}' \
        > "$TEST_TEMP_DIR/fleet/claude-usage.json"
    FLEET_STATE="$TEST_TEMP_DIR/fleet" bash -c \
        "$(jq -r '.PreToolUse[] | select(.matcher == "Agent|Task|Workflow") | .hooks[0].command' "$HOOKS")" \
        <<< "$input"
}

@test "claude-sync --help prints usage" {
    run "$SYNC" --help
    assert_success
    assert_output --partial "Usage:"
}

@test "claude-sync rejects an unknown part" {
    run "$SYNC" --only everything
    assert_failure
}

@test "claude-sync dry run on a bare machine changes nothing" {
    run "$SYNC"
    assert_success
    assert_output --partial "Dry run"
    assert_output --partial "would   claude plugin install github@claude-plugins-official --scope user"
    [[ ! -e "$CLAUDE_LOG" ]]
    [[ ! -e "$HOME/.claude/settings.json" ]]
}

@test "claude-sync --apply adds marketplaces, plugins and MCP servers" {
    run "$SYNC" --apply
    assert_success
    grep -qx 'plugin marketplace add pbakaus/impeccable' "$CLAUDE_LOG"
    grep -qx 'plugin install superpowers@claude-plugins-official --scope user' "$CLAUDE_LOG"
    grep -qx 'plugin marketplace add gr8monk3ys/skills' "$CLAUDE_LOG"
    grep -qx 'plugin install founder-skill@lorenzos-claude-code --scope user' "$CLAUDE_LOG"
    grep -qx 'plugin install i-have-adhd@lorenzos-claude-code --scope user' "$CLAUDE_LOG"
    grep -qx 'mcp add --scope user blender -e DISABLE_TELEMETRY=true -- uvx --python 3.13 mcp-for-blender' "$CLAUDE_LOG"
    grep -qx "mcp add --scope user gimp -- uv run --python 3.13 --directory $GIMP_MCP_DIR gimp_mcp_server.py" "$CLAUDE_LOG"
    grep -qx 'mcp add --scope user discord --transport http http://127.0.0.1:8085/mcp' "$CLAUDE_LOG"
}

@test "claude-sync points godot-mcp at the platform's Godot" {
    [[ "$OSTYPE" == darwin* ]] && skip "the macOS path is /Applications/Godot.app"
    run "$SYNC" --apply --only mcp
    assert_success
    grep -qx "mcp add --scope user godot -e GODOT_PATH=$STUB_BIN/godot -- npx -y @coding-solo/godot-mcp@0.1.1" "$CLAUDE_LOG"
}

@test "claude-sync skips the Omarchy-only server off Omarchy" {
    run "$SYNC" --apply --only mcp
    assert_success
    assert_output --partial "skip    omarchy: Omarchy only"
    run grep -c 'mcp add --scope user omarchy' "$CLAUDE_LOG"
    assert_output "0"
}

@test "claude-sync skips gimp without a gimp-mcp checkout" {
    rm -rf "$GIMP_MCP_DIR"
    run "$SYNC" --apply --only mcp
    assert_success
    assert_output --partial "skip    gimp: no gimp-mcp checkout"
}

@test "claude-sync is idempotent: nothing to do when everything is present" {
    everything_present
    run "$SYNC" --apply
    assert_success
    assert_output --partial "Everything already in place."
    [[ ! -e "$CLAUDE_LOG" ]]
}

@test "claude-sync hooks dry run writes nothing" {
    mkdir -p "$HOME/.claude"
    echo '{"theme":"dark"}' > "$HOME/.claude/settings.json"
    run "$SYNC" --only hooks
    assert_success
    assert_output --partial "would   add PreToolUse Bash"
    [[ "$(< "$HOME/.claude/settings.json")" == '{"theme":"dark"}' ]]
}

@test "claude-sync --apply merges the hook and keeps other settings and hooks" {
    local settings="$HOME/.claude/settings.json"
    mkdir -p "$HOME/.claude"
    jq -n '{theme: "dark", hooks: {
        PreToolUse: [
            {matcher: "Bash", hooks: [{type: "command", command: "true"}]},
            {matcher: "Edit", hooks: [{type: "command", command: "echo edit"}]}],
        Stop: [{hooks: [{type: "command", command: "echo stop"}]}]}}' > "$settings"
    chmod 600 "$settings"
    run "$SYNC" --apply --only hooks
    assert_success
    run jq -e --slurpfile want "$HOOKS" '
        .theme == "dark"
        and .hooks.Stop == [{hooks: [{type: "command", command: "echo stop"}]}]
        and (.hooks.PreToolUse | length) == 3
        and .hooks.PreToolUse[1] == {matcher: "Edit", hooks: [{type: "command", command: "echo edit"}]}
        and .hooks.PreToolUse[2] == $want[0].PreToolUse[1]
        and .hooks.PreToolUse[0] == {matcher: "Bash", hooks:
            ([{type: "command", command: "true"}] + $want[0].PreToolUse[0].hooks)}' "$settings"
    assert_success
    # settings.json can hold env secrets; the rewrite must not widen its mode.
    [[ "$(ls -l "$settings" | cut -c1-10)" == "-rw-------" ]]
    [[ -z "$(find "$HOME/.claude" -name 'settings.json.*')" ]]
}

@test "claude-sync --apply creates settings.json when it is missing" {
    run "$SYNC" --apply --only hooks
    assert_success
    run jq -e --slurpfile want "$HOOKS" '. == {hooks: $want[0]}' "$HOME/.claude/settings.json"
    assert_success
}

@test "claude-sync hooks: a second --apply is a no-op" {
    "$SYNC" --apply --only hooks
    cp "$HOME/.claude/settings.json" "$TEST_TEMP_DIR/first.json"
    run "$SYNC" --apply --only hooks
    assert_success
    assert_output --partial "ok      PreToolUse Bash"
    assert_output --partial "Everything already in place."
    cmp -s "$TEST_TEMP_DIR/first.json" "$HOME/.claude/settings.json"
}

@test "claude-sync refuses a settings.json that is not a JSON object" {
    mkdir -p "$HOME/.claude"
    echo 'not json' > "$HOME/.claude/settings.json"
    run "$SYNC" --apply --only hooks
    assert_failure
    [[ "$(< "$HOME/.claude/settings.json")" == 'not json' ]]
}

@test "the tracked hook denies a raw gh pr merge and nothing else" {
    local cmd
    for cmd in 'gh pr merge 12 --squash' 'cd x && gh pr merge 12' '$(gh pr merge 3)'; do
        echo "command: $cmd"
        run hook_says "$cmd"
        assert_success
        assert_output --partial '"permissionDecision":"deny"'
    done
    for cmd in '~/.dotfiles/bin/gh-merge-green 12' 'gh pr view 12' 'gh pr merged-list' \
        'git commit -m "docs: mention gh pr merge"'; do
        echo "command: $cmd"
        run hook_says "$cmd"
        assert_success
        assert_output ""
    done
}

@test "claude-sync carries no secrets" {
    # Tokens come from the environment (gh auth token in .zshrc), never from
    # this file.
    run grep -nEi 'authorization|bearer|ghp_|github_pat_|api[_-]?key|--header' "$SYNC"
    assert_failure
}

@test "the pace gate denies fan-out exactly when weekly usage is ahead of pace" {
    local used left want
    for left in 600000 450000 300000 150000 3600; do
        for used in 0.05 0.25 0.45 0.65 0.78 0.82 0.95; do
            want=$(awk -v u="$used" -v l="$left" \
                'BEGIN { print (u >= 0.8 || u > 1 - l / 604800 + 0.15) ? "deny" : "allow" }')
            echo "used=$used left=$left want=$want"
            run pace_gate_says "$used" "$left"
            assert_success
            if [[ "$want" == deny ]]; then
                assert_output --partial '"permissionDecision":"deny"'
            else
                assert_output ""
            fi
        done
    done
}

@test "the pace gate stands down for haiku, an old reading, no reading, and the override" {
    run pace_gate_says 0.95 300000 '{"tool_name":"Agent","tool_input":{"model":"haiku"}}'
    assert_success
    assert_output ""

    run pace_gate_says 0.95 300000 '{"tool_name":"Workflow","tool_input":{"script":"x"}}'
    assert_output --partial '"permissionDecision":"deny"'

    run pace_gate_says 1 -60
    assert_success
    assert_output ""

    CLAUDE_PACE_GATE=off run pace_gate_says 0.95 300000
    assert_success
    assert_output ""

    rm "$TEST_TEMP_DIR/fleet/claude-usage.json"
    FLEET_STATE="$TEST_TEMP_DIR/fleet" run bash -c \
        "$(jq -r '.PreToolUse[] | select(.matcher == "Agent|Task|Workflow") | .hooks[0].command' "$HOOKS")" \
        <<< '{"tool_name":"Agent","tool_input":{}}'
    assert_success
    assert_output ""
}
