---
name: verify
description: Links this dotfiles checkout into a throwaway HOME with bin/dotfiles-link and checks the symlinks land and a second run is a no-op, without touching the real home directory.
---

# Verify the link step

`make link` on the real machine changes `~`. This runs the same script
(`bin/dotfiles-link --apply`) against a temp `HOME` instead.

1. Needs `stow` and `bash`; nothing to install from the repo. `bin/platform detect`
   prints the platform (`macos`, `arch`, `linux` or `unknown`).

2. Link into a throwaway home, twice:

   ```bash
   H="$(mktemp -d)"
   env HOME="$H" XDG_CONFIG_HOME="$H/.config" bin/dotfiles-link --apply | tail -3
   env HOME="$H" XDG_CONFIG_HOME="$H/.config" bin/dotfiles-link --apply | tail -1
   readlink "$H/.zshenv"; ls "$H/.config" | wc -l
   rm -rf "$H"
   ```

3. Expected:
   - First run ends with `do      mkdir -m 700 .../.local/runtime`.
   - Second run prints `Everything already in place.`
   - `readlink` prints this checkout's `.zshenv`, and `ls` counts one entry
     per non-hidden entry under `.config/` (32 today).

A `conflict` line means stow found a real file where it wants a link; in a
fresh temp home that is a bug in the checkout.
Nothing to stop; the `rm -rf` is the cleanup. The full gate is `make verify`
(add `SKIP_DOCKER=1` where Docker is not running).
