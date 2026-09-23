# sketchybar

[SketchyBar](https://felixkratz.github.io/SketchyBar/), the status bar
(macOS) of the Monochrome 43 rice, whose Omarchy half lives in `omarchy/`, replacing the menu bar's role under AeroSpace. AeroSpace starts
it (`after-startup-command`), so it runs exactly when the window manager
does.

`sketchybarrc` sets the bar and sources one file per item from `items/`:
Apple menu, workspaces and the front app on the left; calendar, battery,
volume and CPU on the right. `plugins/` holds the scripts those items run
on their events.

## Why these choices

- **Workspace indicators are AeroSpace's**, not macOS Spaces: AeroSpace
  fires `aerospace_workspace_change` (`exec-on-workspace-change` in
  `aerospace.toml`) and `plugins/aerospacer.sh` highlights the focused one.
  `items/spaces.sh` draws 1–9, which is why `aerospace.toml` declares them
  persistent; `test_palette.bats` checks the two lists agree.
- **A slim flat strip, 28 points high**, flush with the top edge: white on
  black, an inverted active workspace, colour only for warning and error.
  AeroSpace's `outer.top` gap of 36 (28 + 8) leaves room for it.
- **Colours are role names** (`$BAR_COLOR`, `$FOREGROUND`, …) from
  `colors.sh`, which reads the active rice's palette (`rice.local` picks it).
- **danse is one word away:** `echo danse > ~/.config/palette/rice.local`,
  then `sketchybar --reload; killall borders; aerospace reload-config`,
  switches this bar (floating, rounded, blurred, 37pt, SF Pro), `borders` and
  the prompt. AeroSpace's gaps are not switched (TOML has no conditionals);
  set `inner.* = 8` and `outer.top = 45` by hand.

## Gotchas

- Labels are JetBrainsMono Nerd Font (the Caskfile's, the one Ghostty uses),
  SF Pro on danse. The icons in `icons.sh` are Nerd Font code points, so they
  draw only while a Nerd Font is installed.
- Changes need `sketchybar --reload`; a new item file does nothing until
  `sketchybarrc` sources it.
