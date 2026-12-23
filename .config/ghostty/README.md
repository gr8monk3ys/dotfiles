# Ghostty Terminal Configuration

[Ghostty](https://ghostty.org/) is a fast, feature-rich, and cross-platform terminal emulator built from the ground up in Zig by Mitchell Hashimoto (HashiCorp co-founder).

## Features

- **Native GPU Rendering** - Hardware-accelerated rendering for smooth performance
- **Built-in Multiplexing** - Native splits and tabs without tmux
- **Modern Architecture** - Written in Zig for performance and safety
- **Cross-Platform** - macOS, Linux (Windows coming)
- **Font Ligatures** - Full support for programming ligatures
- **Shell Integration** - Smart features like cursor tracking, sudo detection

## Installation

```bash
# macOS (via Homebrew)
brew install --cask ghostty

# Or download from https://ghostty.org/download
```

## Key Bindings

### Splits (Built-in Multiplexing)

| Key | Action |
| ----- | -------- |
| `Cmd+D` | Split right |
| `Cmd+Shift+D` | Split down |
| `Cmd+W` | Close split |
| `Cmd+H/J/K/L` | Navigate splits (vim-style) |
| `Cmd+Enter` | Toggle split zoom |

### Tabs

| Key | Action |
| ----- | -------- |
| `Cmd+T` | New tab |
| `Cmd+1-5` | Go to tab 1-5 |
| `Cmd+Shift+Left/Right` | Previous/Next tab |

### General

| Key | Action |
| ----- | -------- |
| `Cmd+F` | Toggle fullscreen |
| `Cmd++/-` | Increase/Decrease font size |
| `Cmd+0` | Reset font size |
| `Cmd+Shift+C` | Open config |

## Theme

`theme = monochrome-43` — [`themes/monochrome-43`](themes/monochrome-43) is
generated from [`.config/palette/monochrome-43.conf`](../palette/monochrome-43.conf):
black ground, white text, the ANSI colours of
[43PR/dotfiles](https://github.com/43PR/dotfiles) (MIT). Split chrome and the
Dock icon use the same palette.

UI/UX profile in this repo:

- Frosted-glass effect: `background-opacity` comes from
  [`glass.conf`](glass.conf), which Omarchy's Ghostty loads too, so both
  machines are equally see-through; `background-blur = 90`
- Comfortable spacing (`window-padding-x = 10`, balanced padding enabled)
- Clean native chrome (`macos-titlebar-style = hidden`)

On Linux, blur depends on compositor support.

### Other rices (opt in)

The default theme is [`themes/field-notebook`](themes/field-notebook). The
others are still shipped. Ghostty cannot read `~/.config/palette/rice.local`,
so choose one per machine:

```bash
echo 'theme = danse' >> ~/.config/ghostty/config.local
```

## Why Ghostty over Kitty?

1. **Performance** - Zig-based rendering is exceptionally fast
2. **Built-in Multiplexing** - No need for tmux for basic splits
3. **Modern Codebase** - Clean architecture, actively developed
4. **macOS Native** - Better macOS integration
5. **Configuration** - Simpler config format

## Migration from Kitty

Ghostty and Kitty have similar features. Main differences:

- Ghostty uses `=` for config assignments (not spaces)
- Keybindings use `keybind =` prefix
- Built-in splits use different terminology

## Configuration

Edit `~/.config/ghostty/config` to customize. Changes take effect on restart; `Cmd+Shift+C` opens the config file.

Validate config:

```bash
ghostty +validate-config --config-file ~/.config/ghostty/config
```

## Resources

- [Ghostty Documentation](https://ghostty.org/docs)
- [Ghostty GitHub](https://github.com/ghostty-org/ghostty)
- [Configuration Reference](https://ghostty.org/docs/config)

## Includes and Omarchy

The config ends with two optional (`?`) includes; a missing file is skipped,
so neither changes anything on a machine without it. Later wins.

1. Omarchy's live theme colours,
   `~/.local/state/omarchy/current/theme/ghostty.conf` — only exists on
   Omarchy, where it keeps `omarchy theme set` theming this terminal.
2. `config.local` — gitignored, per machine.

On Omarchy, `omarchy/setup.sh` (step `ghostty`) puts one line in
`config.local` that includes [`omarchy/ghostty.conf`](../../omarchy/ghostty.conf):
`command = /usr/bin/zsh` (Omarchy keeps bash as the login shell, see
OPERATING.md) plus the Omarchy defaults this file would otherwise drop
(font size, Linux-only keybinds, `async-backend`). The Mac never reads it.
