# dotfiles

[![CI](https://img.shields.io/github/actions/workflow/status/gr8monk3ys/dotfiles/ci.yml?branch=main&style=flat-square&logo=github)](https://github.com/gr8monk3ys/dotfiles/actions/workflows/ci.yml)

My macOS and Arch setup, Omarchy included: configs linked with GNU Stow, the packages they need, and one theme across all of it. Windows 11 gets the same layout from [`windows/`](windows/README.md).

![Colour strips of the three palettes: Field Notebook in dark greens, Monochrome 43 in black, white and greys with bright signal colours, Danse in slate with blue, vermilion and viridian](docs/assets/palettes.png)

Every package has to say why it is here. The reason sits on its line in the manifest, a test fails when one is missing, and a command reads it back:

```console
$ dotfiles-why procs
### procs

Readable, searchable ps; ps itself is not shadowed. Alternatives: ps.

- **Installed via:** brew, pacman
```

## Install

These are my settings, so look first:

```bash
git clone https://github.com/gr8monk3ys/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
make link-dry-run   # preview the symlinks
make                # install packages and link
make init           # your git and jj identity, from templates
make doctor         # check the result
```

On macOS, `make` installs Homebrew formulae, casks, npm and Cargo tools, then links. On Arch it runs pacman, then links. On any other Linux it only links.

<details>
<summary>One line, and unattended</summary>

```bash
curl -fsSL https://raw.githubusercontent.com/gr8monk3ys/dotfiles/main/install.sh | bash
```

Non-interactive, as CI runs it:

```bash
DOTFILES_ASSUME_YES=1 DOTFILES_MACHINE_TYPE=personal \
  curl -fsSL https://raw.githubusercontent.com/gr8monk3ys/dotfiles/main/install.sh | bash
make init GIT_USER_NAME="Your Name" GIT_USER_EMAIL=you@example.com
make init check=1   # report only; non-zero if anything is still unconfigured
```

</details>

Identity, SSH hosts and work overrides live in gitignored local files, listed in [OPERATING.md](OPERATING.md). A test checks that none of them end up in tracked config.

## What is in it

| Area | Tools |
| --- | --- |
| Windows and keys | AeroSpace, SketchyBar, Karabiner (vim-style navigation) |
| Terminal | Ghostty, Rex, zsh with zinit, Starship, Zellij, tmux as the backup |
| Editing and version control | Neovim with LSP, git with delta, Jujutsu, lazygit |
| Command line | yazi, eza, bat, ripgrep, fd, zoxide, atuin, dust, procs, bottom, broot, navi, ouch |
| Packages | Homebrew, pacman, mise, Cargo, npm |

`ls`, `cat` and `cd` are aliased to their replacements. `grep`, `find`, `du`, `ps` and `top` are not, on purpose. An alias that points at something no manifest installs fails the build.

## Theme

The colours are written down once, in [`.config/palette/`](.config/palette/README.md), and the desktop, the terminal, the prompt, Neovim and the CLI tools all read or are rendered from there. Each palette belongs to a **rice**, a whole desktop look:

- **Field Notebook**, the default: smoked glass over a Monet, one green accent.
- **Monochrome 43**: black, white and greys, with colour only where it means something. From [43PR/dotfiles](https://github.com/43PR/dotfiles).
- **Danse**: OneDark, tuned to Matisse's _La Danse_, which `bin/wallpaper` fetches and hangs as the desktop background.

Switching is one word in `~/.config/palette/rice.local`. A palette change that is pushed reaches my other machines through their daily `make sync-install` job.

## Checks

```bash
make test      # the BATS suite
make verify    # linters, secrets, stale references, doc links, tests, a fresh install in Docker
make doctor    # health of the linked machine
```

CI also runs the full install on macOS 15 and in an Arch container. One of the tests holds a second interactive zsh start under 900 ms.

## Layout

```text
.config/     one directory per tool, each with a README
bin/         doctor, update, backup, restore, sync, why, palette, wallpaper, validators
install/     one manifest per package manager
omarchy/     the Omarchy half of the rices
windows/     GlazeWM, Zebar and Windows Terminal
agents/      a container for the Pi coding agent
test/        the BATS suite
docs/        feature map, decisions, local agents for when the hosted one is out
```

[OPERATING.md](OPERATING.md) is the runbook. [CHANGELOG.md](CHANGELOG.md) has the history.

## License

GPL-3.0, see [LICENSE](LICENSE).
