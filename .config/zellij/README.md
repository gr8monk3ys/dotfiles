# zellij

[Zellij](https://zellij.dev/documentation/), the primary multiplexer. tmux
(`.config/tmux/`) is the backup for remote hosts.

## Why these choices

- **tmux muscle memory:** `keybinds clear-defaults=true` drops Zellij's own
  mode keys (which steal `Ctrl-p`, `Ctrl-n`, `Ctrl-o` and more from the
  programs inside) and replaces them with a single `Ctrl-Space` prefix, the
  same as `tmux.conf`, followed by tmux's keys: `|` and `-` split, `h/j/k/l`
  move, `c`/`n`/`p` for tabs, `d` detaches, `[` scrolls, `w` opens the
  session manager. The full list is `config.kdl`.
- **`default_layout "compact"`:** one status line instead of two bars.
- **`copy_on_select`** into the system clipboard, and a 50 000-line
  scrollback.
- **Colours** are the active rice's (ADR 0003): `themes/<rice>.kdl`, rendered
  by `bin/rice-themes` from `.config/palette/templates/zellij.kdl`. Zellij
  reads no theme from the environment, so the shell's bare `zellij` runs
  `zellij options --theme <rice>` (`.config/zsh/rice.zsh`); `config.kdl`'s
  `theme "danse"` is the fallback for a session started any other way.

## Gotchas

- `copy_command "pbcopy"` is macOS-only. On Linux, copying fails until it is
  changed to `wl-copy` or `xclip -selection clipboard`.
