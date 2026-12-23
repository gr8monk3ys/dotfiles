#!/usr/bin/env bats
# Tests for bin/rice-apply: which desktop commands run on which platform.
# Every command it can reach is a mock; the real desktop is never touched.

load test_helper/common

setup() {
    setup_test_env
    export XDG_CONFIG_HOME="$TEST_TEMP_DIR/xdg" CALLS="$TEST_TEMP_DIR/calls"
    mkdir -p "$TEST_TEMP_DIR/mockbin" "$XDG_CONFIG_HOME" "$TEST_TEMP_DIR/repo/bin"
    : > "$CALLS"
    for cmd in omarchy sketchybar borders pgrep; do
        cat > "$TEST_TEMP_DIR/mockbin/$cmd" <<'MOCK'
#!/bin/sh
[ "$*" = "theme current" ] && { echo "$MOCK_THEME"; exit 0; }
echo "${0##*/} $*" >> "$CALLS"
[ "${0##*/} $*" != "$MOCK_FAIL" ]
MOCK
        chmod +x "$TEST_TEMP_DIR/mockbin/$cmd"
    done
    # A checkout with a mock wallpaper, which would otherwise set the real one.
    cp "$DOTFILES_DIR/bin/rice-apply" "$TEST_TEMP_DIR/repo/bin/"
    ln -s "$DOTFILES_DIR/.config" "$TEST_TEMP_DIR/repo/.config"
    cp "$TEST_TEMP_DIR/mockbin/omarchy" "$TEST_TEMP_DIR/repo/bin/wallpaper"
    export PATH="$TEST_TEMP_DIR/mockbin:$PATH" MOCK_FAIL="" MOCK_THEME="Field Notebook"
}

teardown() {
    cleanup_test_env
}

apply() { RICE_PLATFORM="$1" run "$TEST_TEMP_DIR/repo/bin/rice-apply"; }

@test "rice-apply: Omarchy refreshes the theme, which keeps the wallpaper, and reloads terminals" {
    apply omarchy
    assert_success
    [[ "$(cat "$CALLS")" == $'omarchy theme refresh\nomarchy restart terminal' ]]
}

@test "rice-apply: Omarchy follows a change of rice" {
    MOCK_THEME="Monochrome 43" apply omarchy
    assert_success
    grep -qx "omarchy theme set field-notebook" "$CALLS"
}

@test "rice-apply: Omarchy fills the theme's backgrounds only when they are out of date" {
    rice="$TEST_TEMP_DIR/repo/omarchy/rices/field-notebook"
    mkdir -p "$rice"
    ln -s "$TEST_TEMP_DIR/mockbin/omarchy" "$rice/backgrounds"
    dir="$XDG_CONFIG_HOME/omarchy/themes/field-notebook/backgrounds"
    apply omarchy
    assert_success
    ! grep -qx "backgrounds $dir" "$CALLS"
    MOCK_FAIL="backgrounds --check $dir" apply omarchy
    assert_success
    grep -qx "backgrounds $dir" "$CALLS"
}

@test "rice-apply: Omarchy keeps a stock theme picked by hand" {
    MOCK_THEME="Tokyo Night" apply omarchy
    assert_success
    [[ ! -s "$CALLS" ]]
}

@test "rice-apply: macOS repaints the bar, the borders and the wallpaper" {
    apply macos
    assert_success
    grep -qx "sketchybar --reload" "$CALLS"
    grep -q "^borders style=round" "$CALLS"
    grep -q "^wallpaper" "$CALLS"
}

@test "rice-apply: one failing step is reported and the rest still run" {
    MOCK_FAIL="sketchybar --reload" apply macos
    assert_failure
    assert_output --partial "'sketchybar --reload' failed"
    grep -q "^wallpaper" "$CALLS"
}

@test "rice-apply: a machine with no known desktop is left alone" {
    apply ""
    assert_success
    [[ ! -s "$CALLS" ]]
}

spicetify_setup() {
    ln -s "$TEST_TEMP_DIR/mockbin/omarchy" "$TEST_TEMP_DIR/mockbin/spicetify"
    ln -s "$DOTFILES_DIR/spicetify" "$TEST_TEMP_DIR/repo/spicetify"
    mkdir -p "$XDG_CONFIG_HOME/spicetify/Themes"
    : > "$XDG_CONFIG_HOME/spicetify/config-xpui.ini"
}

@test "rice-apply: Spotify gets the rice's theme without being restarted" {
    spicetify_setup
    apply omarchy
    assert_success
    [[ -f "$XDG_CONFIG_HOME/spicetify/Themes/field-notebook/color.ini" ]]
    grep -qx "spicetify -q config current_theme field-notebook color_scheme Night" "$CALLS"
    [[ "$(tail -n 1 "$CALLS")" == "spicetify -q -n apply" ]]
}

@test "rice-apply: a Spotify update that wiped the theme gets a new backup" {
    spicetify_setup
    MOCK_FAIL="spicetify -q -n apply" apply omarchy
    assert_success
    [[ "$(tail -n 1 "$CALLS")" == "spicetify -q -n backup apply" ]]
}

@test "rice-apply: Spicetify is left alone where it was never set up" {
    spicetify_setup
    rm "$XDG_CONFIG_HOME/spicetify/config-xpui.ini"
    apply omarchy
    assert_success
    ! grep -q spicetify "$CALLS"
}
