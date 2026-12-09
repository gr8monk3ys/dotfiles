# eza

The `ls` replacement: `ls`, `l`, `ll` and `lt` are eza with icons, Git
status and directories first when eza is installed, and plain `ls` when it
is not (`.config/zsh/aliases.zsh`).

## Colours

The active rice's (ADR 0003), in two places, both rendered per rice by
`bin/rice-themes`: `EZA_COLORS` in `.config/zsh/rices/<rice>.zsh`, and
`rices/<rice>/theme.yml`, which the shell finds through `EZA_CONFIG_DIR`
(`.config/zsh/rice.zsh`). `theme.yml` here links to danse's, the fallback
outside such a shell. Edit the templates under `.config/palette/templates/`,
not these files.

## Gotchas

- **`theme.yml` is inert on Homebrew's eza.** The bottle is built without
  theme support (`eza --version` lists only `[+git]`), and eza then ignores
  `theme.yml` silently, malformed YAML included. `EZA_COLORS` is what that
  build honours, so it is the one that applies on macOS (Arch's build
  ignores `theme.yml` too); `theme.yml` stays for builds that read it. `test_shell_boot.bats` asserts a booted shell's
  eza really colours directories from the palette.
- `EZA_COLORS` is set by the rice's zsh file, so eza run outside a zsh that
  read it is uncoloured.
