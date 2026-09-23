# ghostty

[Ghostty](https://ghostty.org/docs/config), the primary terminal. Splits and
tabs are Ghostty's own (`Cmd`-based keybinds in `config`); Zellij runs inside
it when a session has to survive the window.

## Why these choices

- **Keybinds for many panes at once:** `Cmd+D` / `Cmd+Shift+D` split,
  `Cmd+H/J/K/L` move between splits, resize and equalize keys, and a zoom
  toggle to read one pane full-size. The full list is the `keybind` lines in
  `config`.
- **Frosted glass over a painting:** the desktop is _La Danse_
  (`bin/wallpaper`), so opacity is 0.86 rather than the usual 0.8, and
  `background-opacity-cells` stops cells with their own background from
  showing as opaque patches.
- **JetBrains Mono Nerd Font** (installed by the Caskfile) with ligatures on
  and 20% extra line height.
- **`macos-option-as-alt`**, so Option works as Meta in zsh, Neovim and
  Zellij.
- **Colours:** `theme = monochrome-43` loads `themes/monochrome-43`,
  generated from `.config/palette/monochrome-43.conf`: black ground, white
  text, the ANSI colours of [43PR/dotfiles](https://github.com/43PR/dotfiles)
  (MIT). Split chrome and the Dock icon use the same palette. Ghostty cannot
  read `~/.config/palette/rice.local`, so danse (`themes/danse`, still
  shipped) is opted into per machine: `echo 'theme = danse' >>
  ~/.config/ghostty/config.local`.

## Gotchas

- Changes need a config reload (`Cmd+Shift+,`) or a restart;
  `ghostty +validate-config` catches typos first.
- Background blur on Linux depends on the compositor.
- The config ends with two optional (`?`) includes, later wins: Omarchy's
  live theme colours (`~/.local/state/omarchy/current/theme/ghostty.conf`,
  only on Omarchy, so `omarchy theme set` keeps theming this terminal), then
  the gitignored `config.local`. On Omarchy, `omarchy/setup.sh` (step
  `ghostty`) puts one line in `config.local` that includes
  [`omarchy/ghostty.conf`](../../omarchy/ghostty.conf): `command =
  /usr/bin/zsh`, since Omarchy keeps bash as the login shell, plus the
  Omarchy defaults this file would otherwise drop. The Mac never reads it.
