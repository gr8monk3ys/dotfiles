#!/usr/bin/env bats
# Tests for .config/rex/init.lua.

load test_helper/common

@test "rex accepts its config" {
    command -v rex > /dev/null || skip "rex not installed"
    run rex config check "$DOTFILES_DIR/.config/rex/init.lua"
    assert_success
    [[ "$output" != *warning* ]]
}

@test "rex imports a theme that ships" {
    theme="$(sed -nE 's|.*home \.\. "/(\.config/ghostty/themes/[^"]+)".*|\1|p' "$DOTFILES_DIR/.config/rex/init.lua")"
    [[ -n "$theme" && -f "$DOTFILES_DIR/$theme" ]]
}
