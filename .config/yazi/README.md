# yazi

[Yazi](https://yazi-rs.github.io/docs), the primary terminal file manager.
`yazi.toml` is behaviour, `keymap.toml` the Vim-style bindings (press `~` in
yazi for the live list), `theme.toml` the colours.

## Why these choices

- **Hidden files shown, directories first, natural sort** (`file2` before
  `file10`), with sizes in the line mode.
- **Openers per platform:** `open` / `open -R` on macOS, `xdg-open` /
  `nautilus` on Linux; archives go through `ouch`, so one tool handles every
  format for both extract and compress.
- **Previews** use yazi's built-in previewers for code, images, video, PDF
  and archives; SVG, HEIC, AVIF and JXL go through ImageMagick (`magick`).
  Ghostty draws images natively.

## Shell integration

`y` (and `fm`), defined in `.config/zsh/aliases.zsh`, runs yazi and `cd`s to
wherever you quit it. Plain `yazi` does not.

## Gotchas

- yazi renames config sections between releases, and a config it cannot
  parse is silently replaced by stock defaults. 25.4 renamed `[manager]` to
  `[mgr]` and the `[open]` rules' `name` key to `url`;
  `test/test_tool_configs.bats` checks `yazi.toml` for both.
- The colours are the active rice's (ADR 0003). Each rice has a directory,
  `rices/<rice>/`, holding its `theme.toml` (rendered by `bin/rice-themes`;
  edit the template under `.config/palette/templates/`) beside links to the
  shared `yazi.toml` and `keymap.toml`; the shell sets `YAZI_CONFIG_HOME` to
  it (`.config/zsh/rice.zsh`). `theme.toml` here links to danse's, the
  fallback outside such a shell.
