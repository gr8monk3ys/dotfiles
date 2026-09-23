# zathura

Keyboard-driven PDF viewer, with the MuPDF backend (`zathura-pdf-mupdf`). On
macOS it comes from the `homebrew-zathura` tap; on Arch from pacman.

## Why these choices

- **Colours follow the rice** (ADR 0003), rendered per rice by
  `bin/rice-themes` from `.config/palette/templates/zathurarc`. `recolor` is on, so pages
  are drawn in the terminal's own ground and foreground; `i` toggles it back
  to the document's real colours. `recolor-keephue` keeps figures and
  highlighted text recognisable while recoloured.
- **`J`/`K` zoom** rather than page, and `R` rotates, freeing `r` to reload a
  document that a build (latexmk) has just rewritten.
- **`selection-clipboard clipboard`**: a mouse selection goes to the system
  clipboard, not the X primary selection.
- **No GUI chrome** (`guioptions ""`): no status or input bar until needed.

## Gotchas

- The font is `inconsolata 15`, which no manifest installs, so zathura falls
  back to a default font until Inconsolata is present.
- The config is rendered per rice, whole: edit
  `.config/palette/templates/zathurarc`, then `bin/rice-themes render`. The
  shell's `zathura` function opens it with `-c` on the active rice's
  directory under `rices/`; `zathurarc` here links to danse's, so a PDF
  opened from a file manager (no shell) gets danse.
