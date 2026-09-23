# bat

`cat` with syntax highlighting, and the highlighting engine behind delta's
diffs. `cat` itself is not aliased to it; `catp` and `catl` are
(`.config/zsh/aliases.zsh`).

## Why these choices

- **The active rice's theme** (ADR 0003): `themes/<rice>.tmTheme`, one per
  rice, rendered by `bin/rice-themes` from
  `.config/palette/templates/bat.tmTheme`. The shell sets `BAT_THEME` to the
  rice's name (`.config/zsh/rice.zsh`); `config`'s `--theme="danse"` is the
  fallback outside such a shell. delta uses the same names
  (`syntax-theme` in `.config/git/delta/<rice>.gitconfig`), since it shares
  bat's engine and theme cache.
- **`--map-syntax`** gives the files this repo is full of a real grammar:
  zsh files as bash, `Brewfile`/`Caskfile` as Ruby, `*.conf` as INI.
- **`less -FR`** as the pager, so a short file prints and exits instead of
  opening a pager.

## Gotchas

- None of the rice themes is built in. bat reads them only from its compiled
  cache, so a fresh machine needs `bat cache --build` once after `make link`,
  and again after rendering a new or retuned rice. Until then bat prints
  `Unknown theme '<rice>', using default` and delta falls back the same way.
  Nothing in `make` runs it.
