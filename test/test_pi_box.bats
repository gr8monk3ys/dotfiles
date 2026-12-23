#!/usr/bin/env bats
# bin/pi-box - what the container is given. docker and socat are stubs; the
# container itself is described in docs/agent-backup.md.

load test_helper/common

SCRIPT="$DOTFILES_DIR/bin/pi-box"

setup() {
    setup_test_env
    export HOME="$TEST_HOME"
    STUB_BIN="$TEST_TEMP_DIR/bin"
    export STUB_LOG="$TEST_TEMP_DIR/docker.log"
    PROJECT="$HOME/code/app"
    mkdir -p "$STUB_BIN" "$PROJECT"
    cat > "$STUB_BIN/docker" <<'STUB'
#!/usr/bin/env bash
[[ "$1 $2" == "image inspect" ]] && exit "${NO_IMAGE:-0}"
printf '%s\n' "$@" > "$STUB_LOG"
STUB
    printf '#!/usr/bin/env bash\nexec sleep 5\n' > "$STUB_BIN/socat"
    chmod +x "$STUB_BIN"/*
    export PATH="$STUB_BIN:$PATH"
    unset PI_BOX_MODEL
}

teardown() {
    cleanup_test_env
}

@test "pi-box mounts the project folder and nothing else of the home directory" {
    cd "$PROJECT"
    here="$(pwd -P)"
    run "$SCRIPT" -p "hello there"
    assert_success
    grep -qx "$here:$here" "$STUB_LOG"
    grep -qx 'PI_MODEL=muse-glimmer-1.5:30b' "$STUB_LOG"
    grep -qx 'hello there' "$STUB_LOG"
    run grep -E "^($HOME|$(cd "$HOME" && pwd -P)):" "$STUB_LOG"
    assert_failure
    run grep -E 'docker\.sock|\.ssh|--privileged|--network' "$STUB_LOG"
    assert_failure
}

@test "pi-box keeps git hooks and config read-only, so they cannot run code outside" {
    mkdir -p "$PROJECT/.git"
    touch "$PROJECT/.git/config"
    cd "$PROJECT"
    here="$(pwd -P)"
    run "$SCRIPT" -p hi
    assert_success
    grep -qx "$here/.git/hooks:$here/.git/hooks:ro" "$STUB_LOG"
    grep -qx "$here/.git/config:$here/.git/config:ro" "$STUB_LOG"
}

@test "pi-box refuses the home directory and the folders above it" {
    for dir in "$HOME" "$(dirname "$HOME")" /; do
        cd "$dir"
        run "$SCRIPT" -p hi
        assert_failure
        assert_output --partial "inside a project folder"
    done
    [[ ! -e "$STUB_LOG" ]]
}

@test "pi-box refuses the home directory when \$HOME is a link to it" {
    ln -s "$HOME" "$TEST_TEMP_DIR/home-link"
    cd "$HOME"
    HOME="$TEST_TEMP_DIR/home-link" run "$SCRIPT" -p hi
    assert_failure
    assert_output --partial "inside a project folder"
}

@test "pi-box says how to build a missing image" {
    cd "$PROJECT"
    NO_IMAGE=1 run "$SCRIPT" -p hi
    assert_failure
    assert_output --partial "pi-box --build"
}

@test "pi-box finds its files when started through a link" {
    ln -s "$SCRIPT" "$STUB_BIN/pi"
    cd "$PROJECT"
    run "$STUB_BIN/pi" --build
    assert_success
    grep -qx "$(cd "$DOTFILES_DIR" && pwd -P)/agents/pi" "$STUB_LOG"
}
