# Bin Directory

Utility scripts for system management and dotfiles operations.

## Platform Detection

### [platform](platform)

Unified platform detection utility (replaces individual is-* scripts).

**Usage:**

```bash
# Detect OS
platform detect              # Output: macos, arch, linux, or unknown
platform describe            # For reports: "macOS 15.5", the distro's PRETTY_NAME

# Detect architecture
platform arch                # Output: arm64, x86_64, or unknown

# Boolean checks (exit codes)
platform is-macos            # Exit 0 if macOS
platform is-linux            # Exit 0 if Linux
platform is-arm64            # Exit 0 if ARM64

# Command existence
platform has brew            # Exit 0 if brew exists

# Platform-specific behaviour behind one interface
platform file-mode <path>    # Octal permission bits (BSD stat vs GNU stat)

# Value selection
platform select /opt/homebrew /usr/local "platform is-arm64"
```

**Examples:**

```bash
# Conditional logic
if platform is-macos; then
    echo "Running on macOS"
fi

# Homebrew prefix detection
HOMEBREW_PREFIX=$(platform select /opt/homebrew /usr/local "platform is-arm64")

# Check before running
platform has docker && docker ps
```

## Utility Scripts

### [dotfiles-doctor](dotfiles-doctor)

Comprehensive health check for your dotfiles installation.

**Usage:**

```bash
dotfiles-doctor [--verbose]
dotfiles-doctor --only sync      # one vocabulary: platform sync link manager tool shell local perms
dotfiles-doctor --states         # the state table: vocabulary, state, severity
# or
make doctor
```

**Checks:**

- System information (via `platform describe`)
- Checkout sync state (via `lib/git-sync.sh`)
- Link state of every managed path (via `link-state`)
- Package managers (Homebrew, npm, Cargo; pacman on Arch)
- Core tools (git, zsh, nvim, stow)
- Modern CLI tools (eza, bat, fd, rg, yazi, jj, etc.)
- Shell configuration
- Local configuration (via `dotfiles-init --status`)
- File permissions

Each section is a classifier emitting `state<TAB>subject<TAB>detail` rows; one
table maps each state to pass, info, warn, fail or skip. Exits 1 on any fail.
See [GLOSSARY.md](../GLOSSARY.md) § Reporter.

### [dotfiles-init](dotfiles-init)

Creates the gitignored local files `make` cannot: git identity, jj identity,
and a report on the SSH host snippets it can only look at. See
[GLOSSARY.md](../GLOSSARY.md) § Local config for the subjects and states.

**Usage:**

```bash
dotfiles-init                                    # prompts for what is missing
dotfiles-init --git-name Ada --git-email a@b.c   # non-interactive
GIT_USER_NAME=Ada GIT_USER_EMAIL=a@b.c dotfiles-init
dotfiles-init --check                            # exit 1 if anything is unconfigured
dotfiles-init --status                           # state<TAB>subject<TAB>detail rows
# or
make init
make init check=1
```

Every value takes a flag or an environment variable (`--git-name` /
`GIT_USER_NAME`, `--git-email` / `GIT_USER_EMAIL`, `--git-signing-key` /
`GIT_SIGNING_KEY`, `--jj-name` / `JJ_USER_NAME`, `--jj-email` /
`JJ_USER_EMAIL`), the flag winning. jj identity defaults to the git identity.
A missing value is prompted for on a terminal and is an error otherwise, so an
automated run fails loudly rather than hanging on a prompt.

Safe to re-run. An existing local file is never rewritten — not even to
complete it — because it is the one thing on the machine nothing else can
reproduce. `dotfiles-doctor` is a reporter over `--status` and carries no
detection of its own.

### [bin/link](link)

The front door to `dotfiles-link`: `link` (or `link dry-run`) previews,
`link apply` links (`make link`), `link undo` reverses it (`make unlink`).

### [dotfiles-link](dotfiles-link)

Links this checkout into `$HOME` — the steps behind `make link`: `~/.zshenv`
to the checkout's `.zshenv` (a real file there is moved to
`~/.zshenv.dotfiles-bak` first; `make unlink` puts it back), `stow` of
`.config/` into `$XDG_CONFIG_HOME`, the tool-owned dirs (`cava`, `mpd`)
linked unfolded so what the tool writes stays out of the checkout, `~/.ssh` (700) and `~/.ssh/config` (600)
with the `config.d` Include appended once, and `~/.local/runtime` (700). Dry
run by default, showing stow's own `LINK`/`UNLINK` lines; idempotent. The dry
run prints exactly the real run's lines, with `would` where it says `do`.
`--undo` is the reverse (stow, tool-owned links, `.zshenv` and its backup).

**Usage:**

```bash
dotfiles-link                # dry run (also --dry-run)
dotfiles-link --apply        # do it
dotfiles-link --undo --apply # the reverse
# or
make link-dry-run
make link
```

A stow conflict (a real file where a link should go) is reported by the dry
run and stops `--apply` before anything is stowed.

### [dotfiles-update](dotfiles-update)

Update all packages and configurations: the repository (fast-forward only;
a dirty checkout skips this step and nothing else), then `install-kind update`
for every manifest kind, then zinit and Neovim plugins.

**Usage:**

```bash
dotfiles-update [--skip <kind>]...   # e.g. --skip pacman; SKIP_KINDS works too
# or
make update
```

### [dotfiles-backup](dotfiles-backup)

Backup configurations and package lists.

**Usage:**

```bash
dotfiles-backup [--compress] [--cleanup]
# or
make backup
```

### [dotfiles-restore](dotfiles-restore)

Restore files from snapshots produced by `dotfiles-backup`.

**Usage:**

```bash
dotfiles-restore                              # restore latest backup
dotfiles-restore ~/dotfiles-backup/20260224_120000
dotfiles-restore --dry-run
# or
make restore
```

### [dotfiles-bench-shell](dotfiles-bench-shell)

Benchmark interactive zsh startup and enforce a maximum average startup budget.

**Usage:**

```bash
dotfiles-bench-shell --runs 7 --budget-ms 900
# or
make bench-shell runs=7 budget=900
```

### [dotfiles-worktree](dotfiles-worktree)

Create isolated git worktrees/branches for parallel sessions (for example,
multiple AI terminals working the same repository).

**Usage:**

```bash
dotfiles-worktree add ghostty-pass      # creates ../dotfiles-ghostty-pass on ai/ghostty-pass
dotfiles-worktree list                  # show active worktrees
dotfiles-worktree remove ghostty-pass   # remove by name
dotfiles-worktree prune                 # cleanup stale metadata
# or
make worktree-add name=ghostty-pass
```

### [dotfiles-sync](dotfiles-sync)

Lightweight automated sync for launchd (macOS) or a systemd user timer
(Linux). Designed for unattended execution — for interactive updates, use `dotfiles-update`.

**Behavior:**

- Pulls git changes if available
- Skips silently if uncommitted changes exist
- Repaints the desktop with `rice-apply` after a pull
- Shows a desktop notification only when something happens
- Silent when already up to date

**Usage:**

```bash
dotfiles-sync            # Run manually (typically invoked by the timer)
# or
make sync-install        # Enable daily auto-sync (10:00 AM)
make sync-uninstall      # Disable auto-sync
make sync-status         # Check sync service status
make sync-run            # Run sync manually
```

### [rice-apply](rice-apply)

Repaints the running desktop from the checked-out palette: SketchyBar,
borders and the wallpaper on macOS, the Omarchy theme and terminals on
Omarchy. `dotfiles-sync` and `dotfiles-update` run it after a pull. Ghostty
windows already open on macOS keep their colours until their config is
reloaded (`cmd+shift+,`). Where Spicetify is set up it also themes Spotify,
which shows the new look the next time it opens.

### [check-alias-references](check-alias-references)

Validates that every unconditional alias in `.config/zsh/aliases.zsh` resolves
to a known source: a shell builtin, an entry in `install/Brewfile`, `install/Caskfile`,
`install/Rustfile`, or `install/npmfile`, or an entry in
`test/allowlist/system-tools.txt`.

Aliases inside `if command -v X &> /dev/null; then ... fi` blocks are exempt
(the guard itself declares the dependency).

**Usage:**

```bash
check-alias-references  # Validate all unconditional aliases
# or
bats test/test_shell_surface.bats
```

**On failure:** Prints the offending alias's file:line, the unresolved command, and
three suggested fixes:

1. Add the command to a package manifest (Brewfile, etc.)
2. Wrap the alias with a guard condition
3. Add the command to `test/allowlist/system-tools.txt` if it's a base system tool

### [validate-doc-links](validate-doc-links)

Validates local Markdown links across repository documentation.

**Usage:**

```bash
validate-doc-links          # Validate links from current directory
validate-doc-links /path    # Validate from specific repo path
# or
make verify-doc-links
```

### [dotfiles-why](dotfiles-why)

Explains why a tool is part of these dotfiles, from the rationale on its
manifest line ([install/README.md](../install/README.md) § Entry format), read
through `manifest describe`.

**Usage:**

```bash
dotfiles-why                # fzf browser with entry preview
dotfiles-why ripgrep        # print one package's rationale
dotfiles-why rg             # the same, found by the command it provides
dotfiles-why --list         # list every package
```

### [gh-merge-green](gh-merge-green)

Merges a PR only after every check on its head has passed, and only that
head commit (`--match-head-commit`). Refuses a head with no checks, which
`gh pr checks --watch --required` treats as green on a repo with no required
checks, and a PR labelled `hold`. Stops if the PR gets a new head, a new base or
that label while the checks run.

**Usage:**

```bash
gh-merge-green 42                   # squash-merge #42 here, delete the branch
gh-merge-green 42 -R owner/repo     # another repo
gh-merge-green 42 --rebase          # your own merge flags instead
```

### [gh-merge-local-green](gh-merge-local-green)

The same guarantee when hosted CI cannot run. Runs the check you give it in a
throwaway worktree holding the PR head merged with the current base tip, and
squash-merges that exact head commit only if the check passes. Refuses a
draft, a conflict, a PR labelled `hold`, and a call with no check command, and
stops if the PR or its base branch changed, or it was put on hold, while the
check ran.

**Usage:**

```bash
gh-merge-local-green 42 -R owner/repo -- make check
gh-merge-local-green 42 -R owner/repo -C ~/src/repo -- bash -c 'bun install --frozen-lockfile && bun run check'
gh-merge-local-green 42 -R owner/repo --admin -- make check   # past required checks that cannot run
```

### [lib/ui.sh](lib/ui.sh)

Shared terminal UI helpers (`print_header`, `print_success`, `print_info`,
`print_warn`, `print_error`) sourced by the dotfiles-* scripts. Plain ANSI
output by default (stable for tests/CI); headers upgrade to styled
[gum](https://github.com/charmbracelet/gum) boxes when gum is installed and
stdout is a terminal.

**Usage (inside a script):**

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/ui.sh"
```

### [lib/snapshot.sh](lib/snapshot.sh)

The layout of a `dotfiles-backup` snapshot, described once. Backup writes a
snapshot and restore reads one; before this they each knew the filenames
separately and had drifted, so backup wrote nine artifacts and restore
handled two.

Artifacts have a class — `tree` (restore replays it), `record` (preserved,
never replayed) and `metadata`. See GLOSSARY.md § Snapshot for the table and
the reasoning. Rows may carry a legacy filename so older snapshots still
resolve after a rename.

```bash
snapshot_names_of_class tree      # configs, ssh
snapshot_class Brewfile           # record
snapshot_present "$dir" npm-global-list.txt   # path, or legacy name, or 1
```

### [lib/preamble.sh](lib/preamble.sh)

Checkout resolution (`DOTFILES_DIR`) and the `command_exists` predicate,
sourced by the `dotfiles-*` scripts. `SCRIPT_DIR` is deliberately _not_ here —
a script needs it to find this file — so every caller starts with:

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/preamble.sh"
```

Non-bash callers use `bin/platform has` for the same predicate; `install.sh`
keeps its own copy because it runs before the checkout exists.

### [lib/plan.sh](lib/plan.sh)

The dry-run / apply engine shared by `dotfiles-link`, `claude-sync`,
`hermes-offline` and `omarchy/setup.sh`: `APPLY`, the `ok`/`note`/`skip`/
`warn`/`die` reporters (`die` prefixed with `PLAN_NAME`), `change` (counts a
change and returns true only under `--apply`), `plan_backup` (a
`<path>.dotfiles-bak` name that does not exist yet), `plan_link` and the
closing `plan_summary`. The header of the file is the interface.

```bash
PLAN_NAME=my-script
source "$SCRIPT_DIR/lib/plan.sh"
change "write $file" && write_it
plan_summary
```

### [lib/ssh-include.sh](lib/ssh-include.sh)

`SSH_INCLUDE_LINE` and `SSH_INCLUDE_RE`: the `Include` that hands OpenSSH the
gitignored snippets in `~/.config/ssh/config.d/`, and the pattern that
recognises it. `dotfiles-link` appends it; `dotfiles-init` reports on it.

### [lib/git-sync.sh](lib/git-sync.sh)

Shared git fast-forward state machine, sourced by `dotfiles-update`,
`dotfiles-sync` and `dotfiles-doctor`. One module decides whether a checkout
is safe to fast-forward; each caller maps the resulting state to its own
output. See GLOSSARY.md § Sync state for the vocabulary.

Both entry points always return 0 — the result is `GIT_SYNC_STATE`, not the
exit code — and neither ever `cd`s or suppresses git's stderr (captured into
`GIT_SYNC_DETAIL` instead).

**Usage (inside a script):**

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/git-sync.sh"

git_sync_status "$DOTFILES_DIR"           # diagnose only; fetches
git_sync_status "$DOTFILES_DIR" no-fetch  # diagnose against the last fetch
git_sync_apply  "$DOTFILES_DIR"           # diagnose, then pull when safe

case "$GIT_SYNC_STATE" in
    "$GIT_SYNC_PULLED") echo "pulled $GIT_SYNC_BEHIND commit(s)" ;;
esac
```

### [manifest](manifest)

The single reader of the `install/` package manifests. Every consumer that
needs to know what this system installs asks here: `install-kind`,
`dotfiles-why`, `dotfiles-doctor`, `check-alias-references` and
`test/test_packages.bats`. Also parses each entry's rationale and `cmd=` /
`tier=` metadata ([install/README.md](../install/README.md) § Entry format):
`manifest entries`, `manifest describe <name|cmd>`, `manifest tier <tier>`. Replaced five separate parsers that disagreed
about tap-qualified names and which manifests to read.

```bash
manifest list <kind>   # one normalized package name per line
manifest kinds         # brew cask cask-extra npm rust pacman code winget
manifest taps          # Homebrew taps declared in the Brewfile
```

`list` exits non-zero on a line it cannot parse, or a name that breaks that
ecosystem's grammar — that strictness is what lets the format tests be a
single `assert_success`. Tap-qualified formulae are reduced to the last
segment (`oven-sh/bun/bun` -> `bun`), the name that lands on PATH.
`install/duti` is not a kind: it lists file associations, not packages.
Point it at another checkout with `DOTFILES_DIR`.

### [link-state](link-state)

Classifies the link state of every path this checkout manages, one
`state<TAB>path` row per path, sorted. `dotfiles-doctor` reports it and
`make clean` removes the `broken-ours` rows.

```bash
link-state                 # classify against $HOME
link-state /tmp/fixture    # classify against another root (used by tests)
link-state --states        # the state vocabulary
```

See GLOSSARY.md § Link state for the vocabulary. The directory list is derived
from what the checkout ships; doctor previously carried a hand-written list of
8 while stow links all 26.

### [install-kind](install-kind)

Installs, updates or records one manifest **kind**. How a kind installs —
which manifest, which command, whether to skip it, whether a failure is
fatal — used to be re-derived in six Makefile targets, how it updates again
in `dotfiles-update`, and how it is recorded again in `dotfiles-backup`,
each with its own skip flags.

```bash
install-kind brew          # trust taps, then brew bundle the Brewfile
install-kind code          # extensions, preferring codium over code
install-kind update npm    # upgrade npm itself and every global package
install-kind record rust ~/dotfiles-backup/20260922_120000   # cargo-installed.txt
SKIP_KINDS="rust pacman" install-kind rust   # skipped
STRICT_PACKAGES=1 install-kind npm           # a failure is fatal
```

`install` is the default verb, so `install-kind <kind>` is unchanged.
`update` upgrades everything the kind's tool manages, not only manifest
entries. `record` writes the files `lib/snapshot.sh` names, each stamped with
the command that produced it. The Makefile keeps every dependency edge between kinds — ordering
is what make is genuinely deep at. A missing tool is not a failure:
`install-kind rust` with no cargo warns and exits 0.

### [firefox-user-js](firefox-user-js)

Installs this checkout's `user.js` into the Firefox profiles that actually
read it. `make link` stows `.config/firefox/` to `~/.config/firefox/`, a path
Firefox never opens — `user.js` is per-profile, read at startup from inside
the profile directory. 81KB of arkenfox hardening sat at the stow target
taking effect on nothing.

```bash
firefox-user-js profiles      # role<TAB>path, one row per profile
firefox-user-js status        # state<TAB>path, one row per profile
firefox-user-js install       # symlink it into the default profile
firefox-user-js install --all --copy --dry-run
firefox-user-js --states      # the state vocabulary
# or
make firefox [profiles=all] [copy=1] [dry=1]
```

See GLOSSARY.md § Firefox profile state for the vocabulary. Three things it
does not do the obvious way, each for a reason:

- Profiles come from `profiles.ini`, never a `Profiles/*/` glob. An
  `[Install…]` section's `Default=` names the profile Firefox actually opens
  and beats a `[Profile N]` section's `Default=1`, which is only the legacy
  fallback. On the machine this was written for the two disagree, and the
  `Default=1` one has never been opened.
- It symlinks rather than copies, so editing the checkout's `user.js` reaches
  Firefox at its next start. That Firefox follows a symlinked `user.js` was
  tested, not assumed. `--copy` exists for sandboxed builds (Flatpak, Snap),
  which cannot see a path outside the sandbox.
- A `user.js` it did not write is moved to `user.js.bak.<timestamp>` before
  being replaced, and a profile already in the requested state is left
  untouched — so a second run takes no second backup.

`user.js` is read once, at startup, so `install` warns when Firefox is
running instead of quietly doing nothing visible.

### [claude-themes](claude-themes)

Installs this checkout's Claude Code themes into the directory Claude Code
reads them from. `make link` stows `.config/claude/` to `~/.config/claude/`, a
path Claude Code never opens — custom themes live in `themes/` inside its own
config directory (`~/.claude`, or `$CLAUDE_CONFIG_DIR`).

```bash
claude-themes status          # state<TAB>path, one row per theme
claude-themes install         # symlink every tracked theme
claude-themes install --copy --dry-run
claude-themes remove          # only the ones this checkout placed
claude-themes --states        # the state vocabulary
# or
make claude-themes [copy=1] [dry=1]
```

Each theme is placed on its own and the directory is never linked, so a theme
made with `/theme` stays local. A file of the same name that this checkout did
not write is moved to `<name>.json.bak.<timestamp>` first.

### [claude-sync](claude-sync)

Gives a machine this user's Claude Code marketplaces, plugins and user-scope
MCP servers by driving the `claude` CLI. `~/.claude` and `~/.claude.json` are
never tracked — they hold OAuth tokens and session state — so the script
holds the list and adds only what is missing. Dry run by default; idempotent.
The hooks in [.config/claude/hooks.json](../.config/claude/hooks.json) are
merged into `~/.claude/settings.json` the same way: only a missing command is
added, and every other hook and setting stays as it is.

```bash
claude-sync                   # dry run: ok / would per item
claude-sync --apply
claude-sync --only mcp        # marketplaces | plugins | mcp | hooks
# or
make claude-sync [apply=1] [only=mcp]
```

No tokens: the github plugin reads `$GITHUB_PERSONAL_ACCESS_TOKEN`, which
`.zshrc` exports from `gh auth token`. Machine-specific MCP servers are
skipped, with the reason, when their prerequisite is missing: `omarchy`
(OMCP; Omarchy only), `gimp` (a gimp-mcp checkout at `~/code/gimp-mcp` or
`$GIMP_MCP_DIR`, run on Python 3.13 via `uv`), `blender` (`uvx`, with
`DISABLE_TELEMETRY=true`), `godot` (`GODOT_PATH` is
`/Applications/Godot.app/Contents/MacOS/Godot` on macOS, `godot` on `PATH`
elsewhere). An MCP server that already exists is left as it is, not compared.
Plugins synced from a claude.ai account arrive with the login and are not
listed.

### [agent-backup](agent-backup)

Installs and checks what takes over when Claude's limit is reached, on the
Linux box: homelab's `host/agents.sh`, `pi-box`, T3 Code, Hermes Agent and
tmux. Shows the software factory's switch, never changes it. Dry run by
default; idempotent; exits 1 while a step is yours. See
[`docs/agent-backup.md`](../docs/agent-backup.md).

```bash
agent-backup [--apply]
make agent-backup [apply=1]
```

### [pi-box](pi-box)

The Pi coding agent on the local model, in a container that sees only the
folder you start it in. Needs docker, socat and the model on
`127.0.0.1:11435`.

```bash
cd ~/code/some-project && pi-box [pi arguments]
pi-box --build
```

### [hermes-offline](hermes-offline)

Points Hermes Agent at the local Ollama: sets `model.provider`,
`model.base_url`, `model.default` and `model.ollama_num_ctx` with
`hermes config set`, installing Hermes first if it is missing. Dry run by
default; idempotent. See [`docs/hermes.md`](../docs/hermes.md).

```bash
hermes-offline [--apply] [--pull]
make hermes-offline [apply=1] [pull=1]
```

### [validate-config-live](validate-config-live)

Asserts that tools actually honour the configs this repo tracks. `make link`
proves a file is in place and `bin/link-state` proves it resolves into the
checkout; neither proves the tool reads it — and twelve configs here were
tracked, linked, documented and applying to nothing.

```bash
validate-config-live          # every tool it knows
validate-config-live git bat  # just these
validate-config-live --list
```

Each probe must be offline, fast, and fail when the config is _not_ honoured.
Asserting a file exists is not a probe — that is the mistake this catches. An
absent tool is skipped, not failed. Tools with no probe meeting that bar are
deliberately absent rather than probed badly; `yazi` is the example, guarded
statically in `test_regressions.bats` instead.

Not part of `make verify`: several probes read discovery variables that a
login shell exports, and `make` does not run one. Use `make verify-config-live`.

### [ci-summary](ci-summary)

Turns one `make verify` run into a Markdown report, which CI appends to the
job's step summary: each prerequisite of `verify:` with its result (passed,
skipped and why, failed, not run), BATS counts per test file from the junit
report, and the seed every property test drew.

```bash
BATS_REPORT_DIR=/tmp/r SKIP_DOCKER=1 make verify 2>&1 | tee /tmp/verify.log
bin/ci-summary --log /tmp/verify.log --report /tmp/r
```

## Adding New Scripts

1. Create script with shebang (`#!/usr/bin/env bash`)
2. Make executable: `chmod +x script-name`
3. Document in this README
4. Test on target platforms

## Platform Compatibility

| Script | macOS | Linux | Arch |
| --- | --- | --- | --- |
| platform | ✓ | ✓ | ✓ |
| dotfiles-doctor | ✓ | ✓ | ✓ |
| dotfiles-init | ✓ | ✓ | ✓ |
| dotfiles-link | ✓ | ✓ | ✓ |
| dotfiles-update | ✓ | ✓ | ✓ |
| dotfiles-backup | ✓ | ✓ | ✓ |
| dotfiles-restore | ✓ | ✓ | ✓ |
| dotfiles-bench-shell | ✓ | ✓ | ✓ |
| dotfiles-worktree | ✓ | ✓ | ✓ |
| dotfiles-sync | ✓ | ✓ | ✓ |
| rice-apply | ✓ | ✓ | ✓ |
| firefox-user-js | ✓ | ✓ | ✓ |
| claude-themes | ✓ | ✓ | ✓ |
| claude-sync | ✓ | ✓ | ✓ |
| hermes-offline | ✓ | ✓ | ✓ |
| agent-backup | - | ✓ | ✓ |
| pi-box | - | ✓ | ✓ |
