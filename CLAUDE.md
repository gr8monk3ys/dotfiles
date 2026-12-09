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

- `make` — detect platform (`bin/platform detect`) and install + link.
- `make link` / `make link-dry-run` / `make unlink` — `bin/link`
  apply/dry-run/undo (stow, `.zshenv`, SSH Include, tool-owned dirs). Links
  only; installs nothing but stow.
- `make verify` — the gate: shell syntax, shellcheck, markdownlint, shell-surface
  tests, stale-ref grep, doc-link, tool-catalog and doctor-tool validators, BATS,
  and a Docker fresh-install (`SKIP_DOCKER=1`, `SKIP_LINTERS=1` to skip parts).
  It is a superset of CI. `make test` is just BATS (`bats test`).
- CI (`.github/workflows/ci.yml`) runs the same make targets, each once, plus
  the curl installer and a macOS fresh install; `Container (arch)` is the
  full `make arch` gate.

## Where things live

- `.config/<app>/` — one dir per tool, each with a README. `.zshenv` at the root
  is the only file linked into `$HOME` directly.
- `bin/` — `dotfiles-doctor/link/update/backup/restore/sync/why`, `platform`, and the
  validators `validate-doc-links`, `check-alias-references`; `manifest` reads `install/`.
- `install/` — manifests: `Brewfile`, `Caskfile[.extra]`, `npmfile`, `Rustfile`,
  `pacmanfile`, `Codefile`, `wingetfile`, `duti`. Each entry's rationale (and
  doctor tier) is the comment on its line — `install/README.md` § Entry
  format; `dotfiles-why` reads it.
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
- `test/` — BATS (`test_*.bats`, helpers in `test_helper/`).
- `OPERATING.md` — the runbook (install paths, profiles, troubleshooting, conventions).

## Gotchas

- No identity or real hosts in tracked config. Git/jj identity and SSH hosts go in
  gitignored local files (`.config/git/config.local`, `.config/jj/conf.d/`,
  `.config/ssh/config.d/*.conf`); `test_regressions.bats` enforces it.
- Every unconditional alias must resolve to a manifest entry, builtin, or
  `test/allowlist/system-tools.txt` — `check-alias-references` fails otherwise.
- Portable shell only in anything sourced on macOS (no GNU-only flags).
- Conventional commits; one change per commit. A package is added with its
  rationale on the same manifest line (`test_packages.bats` fails without one);
  whether `dotfiles-doctor` probes it is `tier=` on that line.
- Manifests under `install/` are read only through `bin/manifest`, never
  parsed inline.

## Agent skills

### Issue tracker

GitHub Issues on `gr8monk3ys/dotfiles`, via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical roles, label string equal to role name. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
