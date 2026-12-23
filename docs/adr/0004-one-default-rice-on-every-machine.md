# 0004: One default Rice on every machine

Status: accepted (2026-12-22)

## Context

The default Rice depended on the platform: `monochrome-43` on macOS,
`field-notebook` on Omarchy. The two desktops looked unrelated unless each
Mac opted in by hand, and a palette change showed up on the other machine
only after someone pulled and reloaded each tool. How see-through Ghostty is
was also set separately on each side, and the two values had drifted.

## Decision

- `rice_default` answers `field-notebook` on macOS and Omarchy.
- What both desktops share lives in one file that both load: colours in
  `palette/field-notebook.conf`, terminal opacity in `ghostty/glass.conf`.
- Git carries a change between machines. `dotfiles-sync` (launchd on macOS, a
  systemd user timer on Linux) and `dotfiles-update` run `bin/rice-apply`
  after a pull, which repaints the running desktop.

## Consequences

- A look change is one edit, but it has to be committed and pushed before
  another machine can see it. Pushing stays a deliberate step.
- `dotfiles-sync` skips a checkout with uncommitted changes, so a machine
  with local edits stays behind until they are committed.
- `rice.local` still overrides the default on one machine and is not synced.
- Field Notebook's painting is tracked, so both desktops show the same one. A
  wallpaper picked by hand on Omarchy stays through a sync.
