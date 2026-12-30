# Feature map

What a user can reach in this checkout, in the user's words: how to reach it
and how to check that it works. Checks were run on Arch in a throwaway `HOME`,
against a scratch clone, unless the row says "not run". A failing recipe makes
`make` exit 2, whatever code the script behind it returned.

Every `make` target and `bin/` script has a row here or a line, with its reason,
in [`test/allowlist/feature-map-internal.txt`](../test/allowlist/feature-map-internal.txt);
`test/test_feature_map.bats` fails otherwise.

| Feature | Where | How to reach it | How to check it works |
| --- | --- | --- | --- |
| One-line installer for macOS and Linux | `install.sh` | the `curl ... install.sh` line in `README.md` | `bash -n install.sh` parses it (not run: it clones the repo and installs packages; CI runs it on Ubuntu) |
| Windows layer (tiling, bar, terminal theme) | `windows/setup.ps1` | `.\windows\setup.ps1` (status), `-Apply`, `-Start`, `-Remove` | not run: Windows only; under `pwsh` on Arch it exits 1 with `Cannot bind argument to parameter 'Path' because it is null` |
| Install everything for this OS | `Makefile` | `make` or `make all` (`make macos`, `make arch`, `make linux`) | `make -n` prints the steps for the detected platform; `make linux` only links (installs not run) |
| Install one set of packages | `Makefile` | `make brew-packages`, `make cask-apps`, `make cask-apps-extra`, `make node-packages`, `make rust-packages`, `make vscode-extensions`, `make pacman-packages` | `make -n <target>` prints the steps (installs not run); `SKIP_KINDS=pacman make pacman-packages` prints `Skipping pacman (SKIP_KINDS)` |
| Install one manifest kind | `bin/install-kind` | `bin/install-kind <kind>` | `bin/install-kind --help`; `SKIP_KINDS=pacman bin/install-kind pacman` skips it (installs not run) |
| Read a package manifest | `bin/manifest` | `bin/manifest list <kind>` | `bin/manifest kinds` lists the kinds |
| Default applications on macOS | `Makefile` | `make duti` | without `duti` (Arch) it warns `duti not installed` and exits 0 |
| Upgrade or clean up Homebrew | `Makefile` | `make brew-update`, `make brew-cleanup` | `make -n brew-update brew-cleanup` prints the `brew` commands (not run) |
| Detect the platform | `bin/platform` | `bin/platform detect` | prints `macos`, `arch`, `linux` or `unknown` (`arch` here) |
| Preview linking configs into `$HOME` | `bin/dotfiles-link` | `make link-dry-run` or `bin/dotfiles-link` | starts `Dry run: nothing will change.`, lists `would link ...` lines, exit 0 |
| Link / unlink configs | `bin/link`, `bin/dotfiles-link` | `make link`, `make unlink` (`bin/link apply`, `bin/link undo`) | a second `make link` or `make unlink` reports `Everything already in place.`; bare `bin/link` is the dry run |
| Put back the `.zshenv` that linking replaced | `bin/dotfiles-link` | `make restore-zshenv` (same as `make unlink`) | `do      restore <backup> -> ~/.zshenv` |
| Which managed paths are linked | `bin/link-state` | `bin/link-state [home]` | one `state<TAB>path` row per path; `--states` lists the states |
| Remove broken links into this checkout | `Makefile` | `make clean` | prints `Removed <path>` per broken link, then `Cleanup complete` |
| Set up local git/jj identity | `bin/dotfiles-init` | `make init` | `make init check=1` names each unconfigured file and exits non-zero (`bin/dotfiles-init --check` exits 1) |
| Health check | `bin/dotfiles-doctor` | `make doctor` | ends with a `Summary` of issues and warnings; exits non-zero when an issue is found (`bin/dotfiles-doctor` exits 1) |
| Check that tools read their linked configs | `bin/validate-config-live` | `make verify-config-live`, after `make link` | one `ok`, `skip` or `fail` row per tool; exits non-zero on any `fail` (a throwaway `HOME` without shell setup or plugins has some) |
| List the make targets | `Makefile` | `make help` | prints `Available Commands` and the targets by group |
| Ask why a tool is installed | `bin/dotfiles-why` | `bin/dotfiles-why git` | prints the rationale on git's manifest line |
| Isolated worktree per task | `bin/dotfiles-worktree` | `make worktree-add name=<task> [base=<branch>]`, `make worktree-list`, `make worktree-remove name=<task>`, `make worktree-prune` | `bin/dotfiles-worktree list` prints `path sha [branch]` per worktree |
| Back up current configs | `bin/dotfiles-backup` | `make backup`, `make backup-compress`, `make backup-cleanup` (directly: `bin/dotfiles-backup -c`, `-C`) | writes `~/dotfiles-backup/<timestamp>`; compress adds a `.tar.gz`, cleanup keeps the latest 5 |
| Restore a backup | `bin/dotfiles-restore` | `make restore [backup=/path]` | `bin/dotfiles-restore --dry-run` lists `Would restore` lines; with no backup it exits 1 and prints nothing |
| Update packages and the repo | `bin/dotfiles-update` | `make update`; to skip parts run `bin/dotfiles-update` with `--skip-brew`, `--skip-npm`, `--skip-cargo` | `bin/dotfiles-update --help` lists the flags (update not run: it pulls and upgrades) |
| Unattended pull, then repaint | `bin/dotfiles-sync` | `make sync-run` or `bin/dotfiles-sync` (takes no arguments; always syncs) | exits 0 silently when up to date; after a pull it runs `bin/rice-apply` and notifies through `osascript` or `notify-send` |
| Schedule the daily pull | `Makefile`, `omarchy/systemd/` | `make sync-install`, `make sync-status`, `make sync-uninstall` | launchd on macOS, a systemd user timer on Linux; on Linux `make sync-status` prints the timer list |
| Zsh startup budget | `bin/dotfiles-bench-shell` | `make bench-shell [runs=7] [budget=900]` | ends `PASS: average startup ...ms is within budget 900ms` (with nothing linked it also warns `zsh exited with status 1`) |
| Claude Code plugins, MCP servers, hooks | `bin/claude-sync` | `make claude-sync [apply=1] [only=...]`, with `claude` on `PATH` | dry run prints `would   claude plugin marketplace add ...`; without `claude` it stops with `claude not found` |
| Claude Code themes | `bin/claude-themes` | `make claude-themes [copy=1] [dry=1]` | `bin/claude-themes status` prints `absent<TAB>path` per theme, `linked` after `make claude-themes` |
| Firefox `user.js` | `bin/firefox-user-js` | `make firefox [profiles=all] [copy=1] [dry=1]` | `bin/firefox-user-js status` names the missing `profiles.ini` and exits 1 when Firefox has none |
| Claude Code on another model at Claude's limit (any device) | `bin/claude-backup` | `claude-backup --check` | lists which model answers; exits 1 when none does |
| Local agents for Claude's limit (Linux box) | `bin/agent-backup`, `bin/pi-box`, `agents/pi/` | `make agent-backup [apply=1]` | dry run lists what is missing and exits 1 while a step is yours |
| Hermes Agent on local Ollama | `bin/hermes-offline` | `make hermes-offline [apply=1] [pull=1]` | dry run prints `would   hermes config set model.provider custom` |
| Omarchy rice and desktop settings | `omarchy/setup.sh` | `make omarchy [apply=1] [only=<step>] [rice=<name>]` | dry run starts `Dry run: nothing will change.`, then `rice: field-notebook` and the `would` lines |
| Look up a palette colour | `bin/palette` | `bin/palette get <name>`, `bin/palette names` | `bin/palette get blue` prints a `#rrggbb` value |
| Render rice themes from one template | `bin/rice-themes` | `bin/rice-themes render`, `check`, `list` | `check` exits 0 when every committed output is current |
| Repaint the desktop from the repo | `bin/rice-apply` | `bin/rice-apply` | exits 0 when every app present was repainted |
| Desktop wallpaper | `bin/wallpaper` | `bin/wallpaper` | `bin/wallpaper --help` (not run beyond help: it downloads a scan and sets the background) |
| Merge a green PR | `bin/gh-merge-green`, `bin/gh-merge-local-green` | `bin/gh-merge-green <pr>`, `bin/gh-merge-local-green <pr> -R owner/repo -- <check>` | each prints its usage line with no arguments (merging not run) |
| Alias check | `bin/check-alias-references` | `bin/check-alias-references` | `all aliases resolve` |
| Markdown link check | `bin/validate-doc-links` | `make verify-doc-links` | `Markdown links are valid.` |
| Verification report | `bin/ci-summary` | `bin/ci-summary --log <verify.log>` | writes a Markdown report of that run to stdout |
| Everything CI checks | `Makefile` | `make verify` (`SKIP_DOCKER=1`, `SKIP_LINTERS=1`) | exits non-zero if any part fails |
| The static checks only (what CI's Lint job runs) | `Makefile` | `make lint` | exits non-zero if a linter or validator fails; under `CI=true` a missing linter fails too |
| One part of the checks | `Makefile` | `make verify-shellcheck`, `make verify-markdown`, `make verify-secrets`, `make verify-stale-refs`, `make verify-doc-links`, `make verify-tests`, `make verify-docker` | each exits 0 when it passes; a missing linter or Docker is reported as skipped |
| Quick pre-push checks | `Makefile` | `make daily` | ends `Daily checks passed` |
| Test suites | `test/` | `make test`, `make test-docker`, `make test-docker-arch`, `make test-docker-interactive` | BATS summary (container targets not run) |
| Install the test dependencies | `Makefile` | `make test-setup` | prints `bats already installed` when it is (installing not run) |
