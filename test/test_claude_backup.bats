#!/usr/bin/env bats
# bin/claude-backup - Claude Code on whichever open model answers. curl and
# claude are stubs: no network, and the real key folder is never touched.

load test_helper/common

SCRIPT="$DOTFILES_DIR/bin/claude-backup"
KEY=sk-or-v1-abc123

setup() {
    setup_test_env
    export HOME="$TEST_HOME" STUB_LOG="$TEST_TEMP_DIR/log" UP="$TEST_TEMP_DIR/up"
    unset XDG_CONFIG_HOME BACKUP_MODEL BACKUP_ONLINE_URL
    mkdir -p "$TEST_TEMP_DIR/bin" "$UP"
    : > "$STUB_LOG"
    # A host is up when $UP/<host> exists; OpenRouter knows one key.
    cat > "$TEST_TEMP_DIR/bin/curl" <<'STUB'
#!/usr/bin/env bash
echo "curl $*" >> "$STUB_LOG"
url="${!#}"
case "$url" in
    https://openrouter.ai/api/v1/*)
        if ! grep -qx 'header = "Authorization: Bearer sk-or-v1-abc123"'; then echo '{"error":{"code":401}}'
        elif [[ "$url" == */key ]]; then echo '{"data":{"limit":null}}'
        elif [[ -e "$UP/online" ]]; then echo '{"type":"message"}'
        else echo '{"error":{"message":"No endpoints found"}}'; fi ;;
    *) host="${url#http://}"; [[ -e "$UP/${host%%:*}" ]] && echo '{"models":[{"name":"muse-glimmer-1.5:30b"}]}' ;;
esac
STUB
    cat > "$TEST_TEMP_DIR/bin/claude" <<'STUB'
#!/usr/bin/env bash
echo "url=$ANTHROPIC_BASE_URL token=$ANTHROPIC_AUTH_TOKEN key=[$ANTHROPIC_API_KEY] opus=$ANTHROPIC_DEFAULT_OPUS_MODEL context=${CLAUDE_CODE_MAX_CONTEXT_TOKENS:-}"
echo "args: $*"
STUB
    chmod +x "$TEST_TEMP_DIR/bin/"*
    export PATH="$TEST_TEMP_DIR/bin:/usr/bin:/bin"
}

teardown() {
    cleanup_test_env
}

save_key() { printf '%s\n' "$KEY" | "$SCRIPT" --key; }

@test "claude-backup with nothing set up says what to do and starts nothing" {
    run "$SCRIPT"
    assert_failure
    assert_output --partial "claude-backup --key"
    [[ "$output" != *url=* ]]
}

@test "claude-backup saves a good key for this user only, and never shows it" {
    run save_key
    assert_success
    [[ "$output" != *"$KEY"* ]]
    [[ "$(cat "$HOME/.config/claude-backup/key")" == "$KEY" ]]
    [[ "$(ls -l "$HOME/.config/claude-backup/key")" == -rw-------* ]]
    run grep -F "$KEY" "$STUB_LOG"
    assert_failure
}

@test "claude-backup saves no key that is refused or is not one" {
    run "$SCRIPT" --key <<< "sk-or-v1-wrong"
    assert_failure
    run "$SCRIPT" --key <<< 'hello"world'
    assert_failure
    [[ ! -e "$HOME/.config/claude-backup/key" ]]
}

@test "claude-backup uses this computer first, then the box, then online" {
    save_key
    "$SCRIPT" --box mybox
    run "$SCRIPT" -p hi
    assert_success
    assert_output --partial "url=https://openrouter.ai/api token=$KEY key=[] opus=z-ai/glm-5.3:free context="
    assert_output --partial "args: --model z-ai/glm-5.3:free --permission-mode default -p hi"
    touch "$UP/mybox"
    run "$SCRIPT" -p hi
    assert_output --partial "url=http://mybox:11435 token=ollama key=[] opus=muse-glimmer-1.5:30b context=65536"
    touch "$UP/127.0.0.1"
    run "$SCRIPT" -p hi
    assert_output --partial "url=http://127.0.0.1:11435"
    run "$SCRIPT" --online -p hi
    assert_output --partial "url=https://openrouter.ai/api"
    BACKUP_MODEL=z-ai/glm-5.3 run "$SCRIPT" --online
    assert_output --partial "--model z-ai/glm-5.3 --permission-mode default"
}

@test "claude-backup never sends your key to the box" {
    save_key
    touch "$UP/mybox"
    "$SCRIPT" --box mybox
    run "$SCRIPT"
    [[ "$output" != *"$KEY"* ]]
}

@test "claude-backup --check shows each model, and fails when the online one does" {
    save_key
    run "$SCRIPT" --check
    assert_failure
    assert_output --partial "No endpoints found"
    touch "$UP/online"
    run "$SCRIPT" --check
    assert_success
    assert_output --partial "ok       online: z-ai/glm-5.3:free"
    assert_output --partial "not set  Linux box"
}

@test "claude-backup --box refuses what is not a name" {
    run "$SCRIPT" --box 'a b;c'
    assert_failure
    run "$SCRIPT" --box
    assert_failure
    [[ ! -e "$HOME/.config/claude-backup/box" ]]
}
