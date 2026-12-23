#!/usr/bin/env bats
# The rice switch: ~/.config/palette/rice.local picks the look that
# sketchybar, borders and the starship prompt read at start-up. Monochrome 43
# is the default; `danse` is the one value that opts back in to the older look.
# Every consumer must agree on that, so each is booted against the same fake
# config dir here.

load test_helper/common

setup() {
    FAKE_XDG="$(mktemp -d)"
    mkdir -p "$FAKE_XDG/palette"
    # The palettes and the Rice module, but never rice.local: that file is the subject.
    for f in "$DOTFILES_DIR"/.config/palette/*.conf "$DOTFILES_DIR"/.config/palette/*.roles "$DOTFILES_DIR"/.config/palette/rice.sh; do
        ln -s "$f" "$FAKE_XDG/palette/"
    done
    STUB_BIN="$(mktemp -d)"
    # borders is macOS-only; the stub prints the options it was given.
    printf '#!/bin/sh\nprintf "%%s\\n" "$@"\n' > "$STUB_BIN/borders"
    chmod +x "$STUB_BIN/borders"
    # sketchybar likewise: the stub prints the arguments of every call.
    cp "$STUB_BIN/borders" "$STUB_BIN/sketchybar"
}

# bats-assert's assert_line is not in the fallback helpers; this is enough.
has_line() {
    grep -Fxq -- "$1" <<< "$output" || {
        echo "no line '$1' in:"
        printf '%s\n' "$output"
        return 1
    }
}

teardown() {
    rm -rf "$FAKE_XDG" "$STUB_BIN"
}

bar_colour() {
    XDG_CONFIG_HOME="$FAKE_XDG" bash -c \
        '. "$1/.config/sketchybar/colors.sh"; printf "%s %s\n" "$RICE" "$BAR_COLOR"' \
        _ "$DOTFILES_DIR"
}

border_options() {
    XDG_CONFIG_HOME="$FAKE_XDG" PATH="$STUB_BIN:$PATH" \
        bash "$DOTFILES_DIR/.config/borders/bordersrc"
}

# sketchybarrc as sketchybar runs it: CONFIG_DIR set, every call recorded.
bar_calls() {
    XDG_CONFIG_HOME="$FAKE_XDG" PATH="$STUB_BIN:$PATH" CONFIG_DIR="$DOTFILES_DIR/.config/sketchybar" \
        bash "$DOTFILES_DIR/.config/sketchybar/sketchybarrc"
}

@test "rice: sketchybar defaults to field-notebook with no rice.local" {
    run bar_colour
    assert_success
    assert_output "field-notebook $(PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get bg --format 0x)"
}

@test "rice: rice.local = danse puts sketchybar back on danse" {
    echo danse > "$FAKE_XDG/palette/rice.local"
    run bar_colour
    assert_success
    assert_output "danse 0xff282c34"
}

@test "rice: an unknown rice.local value falls back to field-notebook" {
    echo bogus > "$FAKE_XDG/palette/rice.local"
    run bar_colour
    assert_success
    assert_output --partial "field-notebook "
}

@test "rice: rice.local = monochrome-43 puts borders on the hairline" {
    echo monochrome-43 > "$FAKE_XDG/palette/rice.local"
    run border_options
    assert_success
    has_line "width=1.0"
    has_line "active_color=0xffffffff"
}

@test "rice: rice.local = danse puts borders back on the blue border" {
    echo danse > "$FAKE_XDG/palette/rice.local"
    run border_options
    assert_success
    has_line "width=5.0"
    has_line "active_color=0xff61afef"
}

@test "rice: the border colours are the palettes' own" {
    echo monochrome-43 > "$FAKE_XDG/palette/rice.local"
    run border_options
    has_line "active_color=$(PALETTE=monochrome-43 "$DOTFILES_DIR/bin/palette" get fg --format 0x)"
    has_line "inactive_color=$(PALETTE=monochrome-43 "$DOTFILES_DIR/bin/palette" get inactive --format 0x)"
    echo danse > "$FAKE_XDG/palette/rice.local"
    run border_options
    has_line "active_color=$(PALETTE=danse "$DOTFILES_DIR/bin/palette" get blue --format 0x)"
    has_line "inactive_color=$(PALETTE=danse "$DOTFILES_DIR/bin/palette" get surface --format 0x)"
}

@test "rice: borders defaults to the pen gradient" {
    run border_options
    assert_success
    pal() { PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get "$1" --format 0x; }
    has_line "active_color=gradient(top_left=$(pal pen),bottom_right=$(pal sage))"
    has_line "inactive_color=$(pal border)"
    has_line "width=2.0"
}

@test "rice: every macOS rice gives sketchybar every role as 0xAARRGGBB" {
    for rice in $(sh -c '. "$1/.config/palette/rice.sh"; rice_list macos' _ "$DOTFILES_DIR"); do
        echo "$rice" > "$FAKE_XDG/palette/rice.local"
        run env XDG_CONFIG_HOME="$FAKE_XDG" bash -c '
            . "$1/.config/sketchybar/colors.sh"
            for v in BAR_COLOR BAR_BORDER_COLOR BACKGROUND FOREGROUND ACCENT GREEN RED YELLOW BLUE \
                PEACH TEAL LAVENDER SUBTEXT OVERLAY ULTRAMARINE VIRIDIAN; do
                printf "%s\n" "$RICE $v ${!v:-unset}"
            done' _ "$DOTFILES_DIR"
        assert_success
        [[ "$(grep -cE "^$rice [A-Z_]+ 0x[0-9a-f]{8}$" <<< "$output")" -eq 16 ]] || {
            printf '%s\n' "$output"
            return 1
        }
    done
}

@test "rice: under field-notebook the bar is night paper and its accent is the pen" {
    echo field-notebook > "$FAKE_XDG/palette/rice.local"
    run env XDG_CONFIG_HOME="$FAKE_XDG" bash -c \
        '. "$1/.config/sketchybar/colors.sh"; printf "%s %s %s\n" "$RICE" "$ACCENT" "$BAR_COLOR"' _ "$DOTFILES_DIR"
    assert_success
    pal() { PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get "$1" --format 0x; }
    assert_output "field-notebook $(pal pen) $(pal bg)"
}

@test "rice: under field-notebook sketchybarrc sets the slim 28pt bar in BlexMono" {
    echo field-notebook > "$FAKE_XDG/palette/rice.local"
    run bar_calls
    assert_success
    has_line "height=28"
    grep -Fq "BlexMono Nerd Font" <<< "$output"
}

@test "rice: the shell on macOS wears field-notebook when rice.local says so" {
    command -v zsh > /dev/null || skip "zsh not installed"
    echo field-notebook > "$FAKE_XDG/palette/rice.local"
    run shell_rice macos
    assert_success
    assert_output "field-notebook $FAKE_XDG/starship/field-notebook.toml none"
    run shell_rice macos '$BAT_THEME $DELTA_FEATURES $ATUIN_THEME__NAME ${EZA_CONFIG_DIR#$XDG_CONFIG_HOME/} ${YAZI_CONFIG_HOME#$XDG_CONFIG_HOME/}'
    assert_success
    assert_output "field-notebook rice-field-notebook field-notebook eza/rices/field-notebook yazi/rices/field-notebook"
}

@test "rice: aerospace's top gap clears the monochrome bar plus the outer gap" {
    # TOML cannot read rice.local, so the gaps are the default rice's.
    toml="$DOTFILES_DIR/.config/aerospace/aerospace.toml"
    bar="$(sed -n '/RICE" = monochrome-43/,/^else/p' "$DOTFILES_DIR/.config/sketchybar/sketchybarrc" |
        grep -oE 'height=[0-9]+' | head -n1 | cut -d= -f2)"
    outer="$(grep -E '^outer\.left = ' "$toml" | grep -oE '[0-9]+')"
    top="$(grep -E '^outer\.top = ' "$toml" | grep -oE '[0-9]+')"
    [[ -n "$bar" && -n "$outer" ]]
    [[ "$top" -eq $((bar + outer)) ]]
    grep -qE '^inner\.horizontal = 4$' "$toml"
    grep -qE '^inner\.vertical = 4$' "$toml"
    grep -qE '^outer\.(left|right|bottom) = 8$' "$toml"
}

# shell_rice <platform> [expr]: boot rice.zsh as if on <platform> and print
# expr (default: the rice, the prompt config and the fastfetch alias).
shell_rice() {
    ln -sfn "$DOTFILES_DIR/.config/starship" "$FAKE_XDG/starship"
    ln -sfn "$DOTFILES_DIR/.config/zsh" "$FAKE_XDG/zsh"
    XDG_CONFIG_HOME="$FAKE_XDG" RICE_PLATFORM="$1" zsh -f -c '
        STARSHIP_CONFIG=default
        source "$1/.config/zsh/rice.zsh"
        eval "print -r -- \"$2\""
    ' _ "$DOTFILES_DIR" "${2:-$SHELL_RICE_DEFAULT}"
}
# shellcheck disable=SC2016  # expanded inside the booted zsh, not here
SHELL_RICE_DEFAULT='$DOTFILES_RICE $STARSHIP_CONFIG ${aliases[fastfetch]:-none}'


@test "rice: the shell keeps the default prompt under monochrome-43" {
    echo monochrome-43 > "$FAKE_XDG/palette/rice.local"
    command -v zsh > /dev/null || skip "zsh not installed"
    run shell_rice macos
    assert_success
    assert_output "monochrome-43 default none"
}

@test "rice: on Omarchy the shell wears field-notebook, the desktop's rice" {
    # The shell once asked for "any platform" and got monochrome-43 under a
    # Field Notebook desktop.
    command -v zsh > /dev/null || skip "zsh not installed"
    run shell_rice omarchy
    assert_success
    assert_output "field-notebook $FAKE_XDG/starship/field-notebook.toml none"
}

@test "rice: rice.local = danse switches the prompt, fastfetch and cava" {
    command -v zsh > /dev/null || skip "zsh not installed"
    echo danse > "$FAKE_XDG/palette/rice.local"
    run shell_rice macos
    assert_success
    assert_output "danse $FAKE_XDG/starship/danse.toml fastfetch -c $FAKE_XDG/fastfetch/danse.jsonc"
}

@test "rice: the shell points every CLI tool at the rice's own file" {
    command -v zsh > /dev/null || skip "zsh not installed"
    for platform in macos omarchy; do
        rice="$(XDG_CONFIG_HOME="$FAKE_XDG" sh -c '. "$1/.config/palette/rice.sh"; rice_select "$2"; printf %s "$RICE"' _ "$DOTFILES_DIR" "$platform")"
        run shell_rice "$platform" '$BAT_THEME $DELTA_FEATURES $ATUIN_THEME__NAME ${EZA_CONFIG_DIR#$XDG_CONFIG_HOME/} ${YAZI_CONFIG_HOME#$XDG_CONFIG_HOME/}'
        assert_success
        assert_output "$rice rice-$rice $rice eza/rices/$rice yazi/rices/$rice"
        # Each name resolves to a shipped file.
        for f in "bat/themes/$rice.tmTheme" "git/delta/$rice.gitconfig" "atuin/themes/$rice.toml" \
            "eza/rices/$rice/theme.yml" "yazi/rices/$rice/theme.toml" "yazi/rices/$rice/yazi.toml" \
            "yazi/rices/$rice/keymap.toml" "zellij/themes/$rice.kdl" "zathura/rices/$rice/zathurarc" \
            "zsh/rices/$rice.zsh"; do
            [[ -f "$DOTFILES_DIR/.config/$f" ]] || { echo "missing .config/$f"; return 1; }
        done
    done
}

@test "rice: the shell's highlight, fzf and eza colours are the rice's" {
    command -v zsh > /dev/null || skip "zsh not installed"
    run shell_rice omarchy '${ZSH_HIGHLIGHT_STYLES[command]} ${DOTFILES_FZF_COLORS%% *} ${EZA_COLORS%%:*}'
    assert_success
    sage="$(PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get sage)"
    fg="$(PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get fg)"
    assert_output "fg=$sage --color=bg:-1,fg:$fg,hl:$(PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get blue) di=38;2;$(PALETTE=field-notebook "$DOTFILES_DIR/bin/palette" get blue --format rgb)"
}

@test "rice: every file the danse switch points at is shipped" {
    for f in starship/danse.toml fastfetch/danse.jsonc cava/danse ghostty/themes/danse \
        btop/themes/danse.theme palette/danse.conf; do
        [[ -f "$DOTFILES_DIR/.config/$f" ]] || { echo "missing .config/$f"; return 1; }
    done
}

# The Rice module itself: one table, one default per platform.

rice_sh() { sh -c '. "$1/.config/palette/rice.sh"; shift; "$@"; printf "%s\n" "${RICE:-}"' _ "$DOTFILES_DIR" "$@"; }

@test "rice module: every platform defaults to the same rice" {
    # ADR 0004: one default, so a new look reaches every machine.
    for platform in macos omarchy ""; do
        XDG_CONFIG_HOME="$FAKE_XDG" run rice_sh rice_select "$platform"
        assert_output "field-notebook"
        run sh -c '. "$1/.config/palette/rice.sh"; rice_default; rice_available "$RICE" "$2"' \
            _ "$DOTFILES_DIR" "$platform"
        assert_success
    done
}

@test "rice module: all three rices ship on macOS" {
    run sh -c '. "$1/.config/palette/rice.sh"; rice_list macos' _ "$DOTFILES_DIR"
    assert_output "$(printf 'monochrome-43\ndanse\nfield-notebook')"
}

@test "rice module: a rice that does not ship on the platform falls back to its default" {
    echo danse > "$FAKE_XDG/palette/rice.local"
    XDG_CONFIG_HOME="$FAKE_XDG" run rice_sh rice_select omarchy
    assert_output "field-notebook"
    XDG_CONFIG_HOME="$FAKE_XDG" run rice_sh rice_select macos
    assert_output "danse"
    echo vaporwave > "$FAKE_XDG/palette/rice.local"
    XDG_CONFIG_HOME="$FAKE_XDG" run rice_sh rice_select macos
    assert_output "field-notebook"
}

@test "rice module: every rice has a palette file, under bash, sh and zsh alike" {
    local r
    for r in $(sh -c '. "$1/.config/palette/rice.sh"; rice_list' _ "$DOTFILES_DIR"); do
        [[ -f "$DOTFILES_DIR/.config/palette/$r.conf" ]] || { echo "no palette for $r"; return 1; }
    done
    command -v zsh > /dev/null || skip "zsh not installed"
    run zsh -c 'source "$1/.config/palette/rice.sh"; rice_list omarchy' _ "$DOTFILES_DIR"
    assert_output "$(printf 'monochrome-43\nfield-notebook')"
}

# bin/wallpaper's art follows the rice. magick and curl are stubs
# (CI has no image tools and no network); curl records every call.
wallpaper_build() {
    printf '#!/bin/sh\nfor a; do last=$a; done\n: > "$last"\n' > "$STUB_BIN/magick"
    printf '#!/bin/sh\necho "$*" >> "%s/curl.calls"\nwhile [ $# -gt 0 ]; do [ "$1" = -o ] && : > "$2"; shift; done\n' "$STUB_BIN" > "$STUB_BIN/curl"
    chmod +x "$STUB_BIN/magick" "$STUB_BIN/curl"
    HOME="$FAKE_XDG" XDG_CONFIG_HOME="$FAKE_XDG" XDG_DATA_HOME="$FAKE_XDG/data" XDG_CACHE_HOME="$FAKE_XDG/cache" \
        RICE_PLATFORM=macos WALLPAPER_WIDTH=2560 WALLPAPER_HEIGHT=1440 PATH="$STUB_BIN:$PATH" \
        "$DOTFILES_DIR/bin/wallpaper" build 2> /dev/null
}

@test "wallpaper: under field-notebook build prints the Monet and never fetches La Danse" {
    echo field-notebook > "$FAKE_XDG/palette/rice.local"
    run wallpaper_build
    assert_success
    assert_output "$DOTFILES_DIR/omarchy/rices/field-notebook/share/0-monet-green-reflections-night.jpg"
    [[ -s "$output" ]]
    [[ ! -e "$STUB_BIN/curl.calls" ]]
}

@test "wallpaper: under monochrome-43 and danse build prints the La Danse path" {
    echo monochrome-43 > "$FAKE_XDG/palette/rice.local"
    run wallpaper_build
    assert_success
    assert_output "$FAKE_XDG/data/wallpapers/danse-2560x1440.png"
    echo danse > "$FAKE_XDG/palette/rice.local"
    run wallpaper_build
    assert_success
    assert_output "$FAKE_XDG/data/wallpapers/danse-2560x1440.png"
}

@test "field-notebook backgrounds: --check wants the current painting, not just any image" {
    script="$DOTFILES_DIR/omarchy/rices/field-notebook/backgrounds"
    dir="$FAKE_XDG/backgrounds"
    mkdir -p "$dir"
    : > "$dir/1-field-notebook-topo.png"
    run "$script" --check "$dir"
    assert_failure
    cp "$DOTFILES_DIR"/omarchy/rices/field-notebook/share/0-monet-*.jpg "$dir/"
    run "$script" --check "$dir"
    assert_success
}
