# CLAUDE.md

Personal dotfiles for macOS and Arch (incl. Omarchy). GNU Stow links `.config/`
into `~/.config/`; `make` drives install, link and verification.

## How we work

`.claude/settings.json` loads four plugins from the `lorenzos-claude-code`
marketplace (gr8monk3ys/skills), in every clone and every cloud session. Use
them every time, not only when one happens to trigger:

- **Matt Pocock's skills** (`mattpocock-skills`) for the engineering process:
  `grilling` before building something new, `tdd` for any behaviour change,
  `diagnosing-bugs` for bugs, `code-review` before calling work done and `pr`
  for the PR body. Prefer them over overlapping skills from other plugins.
- **Ponytail** is always on: the simplest code that works, no unrequested
  abstractions or dependencies. Run `ponytail-review` on the diff before
  opening a PR and cut what the task didn't need.
- **Plan first:** anything bigger than a quick fix starts as a one-page plan
  in `docs/plans/` (skill `plan-first`), then a fresh context builds from it.
- **Prove it:** a failing test first, `./scripts/verify` green, and the change
  seen running (skill `prove-it`). Set up what is missing yourself; stop only
  for a credential, API key or device.
- **Merging:** a green PR merges itself through the merge gate once
  `./scripts/verify` is green and the Claude review passed its head. Register
  the repo in orchestrator's `repos.yml` with `allow_reviewed: true`. Never arm
  GitHub's own auto-merge.
- **Secrets:** `.claude/settings.json` denies reading `.env` files and keys
  (examples and templates stay readable). Ask for a value; never work around
  the rule with a shell command.
- **Personal notes** go in `CLAUDE.local.md` (gitignored).
- **Tests:** `./scripts/verify` is the fast gate (`make verify` with
  `SKIP_DOCKER=1`, exactly what CI runs: shell syntax, shellcheck,
  markdownlint, the validators and BATS). A hook runs it before a session can
  finish and won't let it end while it fails. Still run `make verify` with
  Docker before a PR that touches the install path. Never skip, weaken or
  delete a test to get it green.

## Run / verify

- `make` — install + link for the platform `bin/platform detect` reports.
- `make link` / `make link-dry-run` / `make unlink` — `bin/link` apply /
  dry-run / undo. Links only; installs nothing but stow.
- `make verify` — the gate: `make lint` + `make test` + both Docker
  containers (`SKIP_DOCKER=1` skips those). `make test` is `bats test`.
  What each runs, and CI: `OPERATING.md` § Testing and verification.
- `bin/rice-themes render` after editing a template, a `<rice>.conf` or a
  `.roles` map; `test_palette.bats` fails on a stale or hand-edited output.

## Where things live

- `.config/<app>/` — one dir per tool, each with a README. `.zshenv` at the root
  is the only file linked into `$HOME` directly.
- `.config/palette/` — one `<rice>.conf` palette and `.roles` map per rice,
  `rice.sh` (which rice is active) and the role-written templates every
  tool's theme is rendered from. Rendered files are never hand-edited.
- `bin/` — `link`/`dotfiles-link`, `link-state`, `palette`, `rice-themes`,
  `wallpaper`, `manifest`, `install-kind`, `platform`, `dotfiles-*`, and the
  validators `check-alias-references`, `validate-doc-links`,
  `validate-config-live`; shared shell in `bin/lib/`. Index: `bin/README.md`;
  each answers `--help`.
- `install/` — manifests: `Brewfile`, `Caskfile[.extra]`, `npmfile`, `Rustfile`,
  `pacmanfile`, `Codefile`, `wingetfile`, plus `duti`. One package per line, its rationale
  and optional `cmd=`/`tier=` in the line's comment (`install/README.md`
  § Entry format).
- `windows/` — the Omarchy-style layer for Windows 11 (GlazeWM, Zebar, a Windows
  Terminal fragment). Not under `.config/`, because Stow would link it on macOS
  and Arch; `windows/setup.ps1` (Windows PowerShell 5.1, dry run by default) is
  its `make link`.
- `omarchy/` — the Omarchy 4.x layer: one directory per Rice under
  `omarchy/rices/` (theme, Hyprland module, packages, session scripts), plus pinned shell plugins, bar
  layout, idle timeouts, theme hooks and a Linux-only Ghostty include that
  runs zsh. Outside `.config/` because Omarchy owns
  `~/.config/hypr` and `~/.config/omarchy`; `omarchy/setup.sh` (dry run by
  default, `make omarchy apply=1`) places single files instead of stowing.
- `test/` — BATS, one `test_<module>.bats` per module, helpers in
  `test_helper/`, conventions in `test/README.md`.
- `OPERATING.md` — the runbook. `GLOSSARY.md` — the domain terms.

## Gotchas

- No identity or real hosts in tracked config. Git/jj identity and SSH hosts go in
  gitignored local files (`.config/git/config.local`, `.config/jj/conf.d/`,
  `.config/ssh/config.d/*.conf`); `test_dotfiles_init.bats` enforces it.
- Every unconditional alias must resolve to a manifest entry, builtin, or
  `test/allowlist/system-tools.txt` — `check-alias-references` fails otherwise.
- Portable shell only in anything sourced on macOS (no GNU-only flags).
- Conventional commits; one change per commit. A package is added with its
  rationale on the same manifest line (`test_packages.bats` fails without one);
  whether `dotfiles-doctor` probes it is `tier=` on that line.
- Tests never touch the real `$HOME`: fixture home via `setup_test_env`.
- Manifests under `install/` are read only through `bin/manifest`, never
  parsed inline.

## Agent skills

### Issue tracker

GitHub Issues on `gr8monk3ys/dotfiles`, via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical roles, label string equal to role name. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
