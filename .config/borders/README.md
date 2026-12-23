# borders

[JankyBorders](https://github.com/FelixKratz/JankyBorders) draws the
focused-window border macOS does not.

## Why

Under a tiling window manager the border is how you know where focus is.
AeroSpace moves focus with the keyboard, without moving the mouse, and macOS
gives an unfocused window almost no visual distinction — so without this, the
answer to "which window will my next keystroke go to" is a guess.

## Colours

By default Field Notebook, as on Omarchy's Hyprland: a 2px pen gradient on
the focused window. `bordersrc` reads the colours from
[`.config/palette/field-notebook.conf`](../palette/field-notebook.conf) when
it starts, so a palette change needs no edit here:

| Role | Palette name |
| --- | --- |
| Focused | `pen` to `sage`, top left to bottom right |
| Everything else | `border` |

### monochrome-43 (opt in)

With `monochrome-43` in `~/.config/palette/rice.local` the border is a 1px
hairline: `fg` `0xffffffff` focused, `inactive` `0xff333333` elsewhere.

### danse (opt back in)

With `danse` in `~/.config/palette/rice.local` (see the SketchyBar README)
the border is the older 5px one from
[`.config/palette/danse.conf`](../palette/danse.conf): `blue` `0xff61afef`
focused, `surface` `0xff3e4451` otherwise.

## Lifecycle

Launched from `aerospace.toml`'s `after-startup-command`, **not** as a brew
service, so window-manager chrome starts and stops with the window manager.
`brew services start borders` would leave borders drawn on a machine where
AeroSpace is not running, which is worse than no borders at all.

Restart it by restarting AeroSpace:

```bash
aerospace reload-config          # config only
killall borders; aerospace reload-config
```

## Gotchas

- Needs Screen Recording permission on first run — macOS asks, and until it is
  granted the process runs but draws nothing.
- `width` is in points, not pixels; `hidpi=on` is what makes it crisp on a
  Retina display.
