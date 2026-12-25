# Where this Makefile lives, always. DOTFILES_DIR is the checkout being
# operated on and tests override it on the command line, so tools must be
# resolved from MAKEFILE_DIR and pointed at DOTFILES_DIR — not looked up
# inside the subject.
MAKEFILE_DIR := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))
DOTFILES_DIR := $(MAKEFILE_DIR)
PLATFORM := "$(MAKEFILE_DIR)/bin/platform"
OS := $(shell $(PLATFORM) detect)
HOMEBREW_PREFIX := $(shell $(PLATFORM) select /opt/homebrew /usr/local '$(PLATFORM) is-arm64')
PATH := $(HOMEBREW_PREFIX)/bin:$(DOTFILES_DIR)/bin:$(PATH)
# PATH is passed through env rather than exported because make 3.81 (macOS)
# resolves simple commands against its own PATH, not the exported one. The
# quotes are load-bearing: unquoted, one PATH entry with a space in it (the
# Claude desktop app adds several) splits the SHELL value and every recipe
# exits 127.
SHELL := env PATH='$(PATH)' /bin/bash
# Evaluated at parse time so `make -n link` shows exactly what would run:
# nothing extra when stow is present, the Homebrew bootstrap when it is not.
HAVE_STOW := $(shell $(PLATFORM) has stow && echo yes)

# Yes/no switches (SKIP_DOCKER, SKIP_LINTERS, …): `1` or `true` means yes,
# anything else means no. Testing for "non-empty" made SKIP_DOCKER=0 skip.
truthy = $(filter 1 true,$(strip $(1)))
export XDG_CONFIG_HOME = $(HOME)/.config
export STOW_DIR = $(DOTFILES_DIR)

.PHONY: all macos arch link unlink link-dry-run test test-setup lint verify \
        verify-config-live verify-shellcheck verify-markdown verify-secrets verify-stale-refs verify-doc-links verify-tests \
        doctor init update backup firefox claude-themes claude-sync hermes-offline agent-backup omarchy worktree-add worktree-list worktree-remove worktree-prune \
        backup-compress backup-cleanup bench-shell daily clean restore restore-zshenv brew-update brew-cleanup \
        brew git packages-macos packages-arch core-macos core-arch \
        stow-arch stow-macos stow-linux linux unknown cask-apps cask-apps-extra vscode-extensions node-packages \
        rust-packages duti pacman-packages brew-packages \
        help \
        sync-install sync-uninstall sync-status sync-run \
        test-docker test-docker-arch test-docker-interactive verify-docker

all: $(OS)

macos: core-macos packages-macos link vscode-extensions duti

arch: core-arch packages-arch link

# Generic Linux (Debian, Fedora, …): no package manifests here; link only.
linux: link

# bin/platform detect returns a fourth value, "unknown", and without a target
# for it `make` on an unsupported OS died with "No rule to make target". Only
# install.sh covered for that, which is why its dispatch could disagree with
# this one.
unknown: link
	@echo "Unknown platform: linked configs only, no package manifests apply."

core-macos: brew git

# pacman needs root. Escalate here rather than through a wrapper that shadows
# pacman on PATH (bin/pacman, now gone); install-kind does the same in bash.
AS_ROOT := $(if $(filter 0,$(shell id -u)),,sudo)

# The system upgrade is the pacman kind's update, so SKIP_KINDS=pacman skips it.
core-arch:
	@$(DOTFILES_DIR)/bin/install-kind update pacman

# `link`, `unlink` and `link-dry-run` depend on this, so it may only ensure
# stow is present. It used to depend on core-arch, which made even
# `make link-dry-run` run `pacman -Syu`: a preview that upgraded the system.
# The full upgrade belongs to `make arch` alone, which lists core-arch first.
ifeq ($(HAVE_STOW),yes)
stow-arch:
	@true
else
stow-arch:
	$(AS_ROOT) pacman -S --needed --noconfirm stow
endif

# Only pull in the Homebrew bootstrap when stow is actually missing, so
# `make link` on a machine that already has stow touches nothing else.
ifeq ($(HAVE_STOW),yes)
stow-macos:
	@true
else
stow-macos: brew
	brew install stow
endif

# Generic Linux: install stow with whatever package manager exists (needs sudo);
# otherwise say how.
stow-linux:
	@bin/platform has stow || { \
		if command -v apt-get >/dev/null 2>&1; then sudo apt-get install -y stow; \
		elif command -v dnf >/dev/null 2>&1; then sudo dnf install -y stow; \
		else echo "stow not found: install it with your package manager"; exit 1; fi; }

# bin/dotfiles-link owns the steps (.zshenv, stow, tool-owned dirs, ~/.ssh
# Include, runtime dir); `link-dry-run` is the same script without --apply and
# `unlink` is `bin/link undo`, its reverse.
link: stow-$(OS)
	@DOTFILES_DIR="$(DOTFILES_DIR)" "$(MAKEFILE_DIR)/bin/dotfiles-link" --apply

unlink: stow-$(OS)
	@DOTFILES_DIR="$(DOTFILES_DIR)" "$(MAKEFILE_DIR)/bin/link" undo

brew:
	bin/platform has brew || curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | bash

git: brew
	brew install git git-extras

packages-macos: brew-packages cask-apps node-packages rust-packages

packages-arch: pacman-packages

pacman-packages:
	@$(DOTFILES_DIR)/bin/install-kind pacman

brew-packages: brew
	@$(DOTFILES_DIR)/bin/install-kind brew

cask-apps: brew
	@$(DOTFILES_DIR)/bin/install-kind cask

# Optional apps (games, media production, misc). Not part of `make macos`.
cask-apps-extra: brew
	@$(DOTFILES_DIR)/bin/install-kind cask-extra

vscode-extensions: cask-apps
	@$(DOTFILES_DIR)/bin/install-kind code

# Node itself comes from the Brewfile (`brew "node"`), so npm is on PATH.
node-packages: brew-packages
	@$(DOTFILES_DIR)/bin/install-kind npm

rust-packages: brew-packages
	@$(DOTFILES_DIR)/bin/install-kind rust

duti:
	@if command -v duti >/dev/null 2>&1; then \
		echo "Setting default applications with duti..."; \
		duti -v $(DOTFILES_DIR)/install/duti; \
	else \
		echo "⚠️  duti not installed. Skipping default application setup."; \
		echo "   Install with: brew install duti"; \
	fi


test:
	@if ! command -v bats >/dev/null 2>&1; then \
		echo "Error: bats is not installed."; \
		echo "Run 'make test-setup' and then retry."; \
		exit 1; \
	fi
	@if [ -n "$(BATS_REPORT_DIR)" ]; then \
		dir="$(BATS_REPORT_DIR)"; case "$$dir" in /*) ;; *) dir="$$PWD/$$dir" ;; esac; \
		mkdir -p "$$dir" && : > "$$dir/prop-seeds.tsv"; \
		echo "bats test (TAP, junit and property seeds -> $$dir)"; \
		{ PROP_SEED_LOG="$$dir/prop-seeds.tsv" bats --formatter tap \
			--report-formatter junit --output "$$dir" test; \
		  echo $$? > "$$dir/bats.status"; } | tee "$$dir/bats.tap"; \
		exit "$$(cat "$$dir/bats.status")"; \
	else \
		echo "bats test"; bats test; \
	fi

# The one way the suite's prerequisites get installed: CI's Tests jobs and
# both container images call this rather than carrying their own recipe.
# bats-support/bats-assert are real prerequisites, not optional: without them
# test_helper/common.bash falls back to a three-function shim. zsh, stow and jq
# are what the suite exercises. Dispatches on $(OS), not on `command -v`: a
# Linux runner with Linuxbrew on PATH must still use apt.
# Idempotent, so it re-runs cheaply. Ubuntu before 24.04 ships a bats too old
# for the suite (it needs 1.5 for `run --separate-stderr`).
test-setup:
	@echo "Installing test dependencies (bats, bats-support, bats-assert, zsh, stow, jq)..."
	@case "$(OS)" in \
	arch) \
		$(AS_ROOT) pacman -S --needed --noconfirm bats bats-support bats-assert zsh stow jq ;; \
	macos) \
		brew install bats-core stow jq && \
		brew tap bats-core/bats-core && \
		{ brew trust bats-core/bats-core 2>/dev/null || true; } && \
		brew install bats-support bats-assert ;; \
	*) \
		if command -v apt-get >/dev/null 2>&1; then \
			sudo apt-get update && \
			sudo apt-get install -y --no-install-recommends bats bats-support bats-assert zsh stow jq; \
		else \
			echo "Could not auto-install bats on this platform."; \
			echo "Install bats-core, bats-support and bats-assert, then re-run 'make test'."; \
			exit 1; \
		fi ;; \
	esac

# The static checks: no bats, no packages, nothing platform-specific. CI's Lint
# job runs exactly this. `verify:` lists the same targets rather than `lint`,
# because bin/ci-summary reports each prerequisite of `verify:` by name.
lint: verify-shellcheck verify-markdown verify-secrets verify-stale-refs verify-doc-links

# No separate syntax or shell-surface steps: shellcheck parses every bin/
# script, and the suite (verify-tests) parses and sources the zsh surface.
# Both used to run here as well, so each check ran two or three times.
verify: verify-shellcheck verify-markdown verify-secrets verify-stale-refs verify-doc-links verify-tests verify-docker
	@echo "✓ Verification complete"

# The containers are the only local checks that run a platform's real `make`
# on a clean machine, and the only ones that run the suite on Linux. Arch is a
# supported platform, so its container installs the whole pacmanfile via
# `make arch` (about 1.2 GB of packages); Ubuntu is generic Linux, link only.
# Run when a Docker daemon is reachable; otherwise say so loudly and move on.
#
# Cost: upstream publishes no arm64 archlinux image, so on Apple Silicon the
# Arch container runs under linux/amd64 emulation and takes roughly 25
# minutes, against well under a minute for Ubuntu. SKIP_ARCH_DOCKER=1 drops
# it locally; CI's Container (arch) job runs it natively on every PR.
verify-docker:
	@echo "Running container tests..."
	@if [ -n "$(call truthy,$(SKIP_DOCKER))" ]; then echo "Skipping container tests (SKIP_DOCKER set)"; \
	elif docker info >/dev/null 2>&1; then \
		$(MAKE) test-docker && \
		if [ -n "$(call truthy,$(SKIP_ARCH_DOCKER))" ]; then echo "Skipping Arch container test (SKIP_ARCH_DOCKER set)"; \
		else $(MAKE) test-docker-arch; fi; \
	else echo "⚠️  Docker not reachable; fresh-install container tests SKIPPED (run 'make test-docker test-docker-arch' where Docker exists)"; fi

verify-stale-refs:
	@echo "Checking for stale migration references..."
	@PATTERN='OneHalfDark|base16-onedark|e06c75|d19a66|\.config/\.aliases|org\.alacritty|tokyonight|LF_ICONS|CODE_QUALITY_REPORT|lorenozsca7|oh-my-zsh|Oh My Zsh|111317|42a979|16181d|25272d|0d0f12|767c87|292c32|4fb986'; \
	SCAN_PATHS='README.md OPERATING.md CLAUDE.md .config bin .zshenv'; \
	if command -v rg >/dev/null 2>&1; then \
		if rg -n "$$PATTERN" $$SCAN_PATHS >/dev/null; then \
			echo "Found stale references:"; \
			rg -n "$$PATTERN" $$SCAN_PATHS; \
			exit 1; \
		fi; \
	else \
		if grep -R -nE "$$PATTERN" $$SCAN_PATHS >/dev/null; then \
			echo "Found stale references:"; \
			grep -R -nE "$$PATTERN" $$SCAN_PATHS; \
			exit 1; \
		fi; \
	fi

verify-doc-links:
	@echo "Validating markdown links..."
	@bin/validate-doc-links

# Run by `make lint`, which is all CI's Lint job does, so local and CI run the
# same linter invocation. SKIP_LINTERS=1 opts out. A missing linter warns
# locally, so a fresh checkout without npm still gets a usable `make verify`,
# but fails under CI (CI=true): a gate whose linter is absent must not pass.
verify-shellcheck:
	@echo "Running shellcheck on bin/..."
	@if [ -n "$(call truthy,$(SKIP_LINTERS))" ]; then \
		echo "Skipping shellcheck (SKIP_LINTERS set)"; \
	elif command -v shellcheck >/dev/null 2>&1; then \
		find bin -type f ! -name '*.md' -print0 \
			| xargs -0 grep -l '^#!.*\(bash\|sh\)' \
			| xargs shellcheck --severity=warning -x; \
	elif [ -n "$(call truthy,$(CI))" ]; then \
		echo "shellcheck not found, and CI requires it"; exit 1; \
	else \
		echo "⚠️  shellcheck not found; SKIPPED (CI runs it — brew install shellcheck)"; \
	fi

verify-markdown:
	@echo "Running markdownlint..."
	@if [ -n "$(call truthy,$(SKIP_LINTERS))" ]; then \
		echo "Skipping markdownlint (SKIP_LINTERS set)"; \
	elif command -v markdownlint >/dev/null 2>&1; then \
		markdownlint -c .markdownlint.json --ignore .github --ignore test "**/*.md"; \
	elif [ -x "$$(npm config get prefix 2>/dev/null)/bin/markdownlint" ]; then \
		"$$(npm config get prefix)/bin/markdownlint" -c .markdownlint.json --ignore .github --ignore test "**/*.md"; \
	elif [ -n "$(call truthy,$(CI))" ]; then \
		echo "markdownlint not found, and CI requires it"; exit 1; \
	else \
		echo "⚠️  markdownlint not found; SKIPPED (CI runs it — npm i -g markdownlint-cli)"; \
	fi

# Scans the commits behind HEAD, not just its tree: a secret that was committed
# and then deleted is still public. `gitleaks version` rather than `command -v`,
# which a version-manager shim satisfies with no gitleaks behind it.
verify-secrets:
	@echo "Scanning the git history for secrets..."
	@if [ -n "$(call truthy,$(SKIP_LINTERS))" ]; then \
		echo "Skipping gitleaks (SKIP_LINTERS set)"; \
	elif gitleaks version >/dev/null 2>&1; then \
		gitleaks git --no-banner --redact --verbose --log-opts=HEAD .; \
	elif [ -n "$(call truthy,$(CI))" ]; then \
		echo "gitleaks not found, and CI requires it"; exit 1; \
	else \
		echo "⚠️  gitleaks not found; SKIPPED (CI runs it — brew install gitleaks)"; \
	fi

# Not in `make verify`: the probes assert on discovery variables a login
# shell exports, and `make` does not run one. It is a machine check — run it
# after `make link` or when a tool stops behaving.
verify-config-live:
	@echo "Checking tracked configs are actually honoured..."
	@$(MAKEFILE_DIR)/bin/validate-config-live

verify-tests:
	@echo "Running the BATS suite..."
	@$(MAKE) test

## Run core pre-push checks (fast local confidence loop)
daily: verify-doc-links verify-tests
	@echo "✓ Daily checks passed"

doctor:
	@bin/dotfiles-doctor

## Create the gitignored local files `make` cannot: git and jj identity
# The values are named here rather than left to leak through the environment so
# that `make init GIT_USER_NAME=…` and `GIT_USER_NAME=… make init` behave the
# same, and so the documentation check in test_dotfiles_init.bats can see which
# variables this Makefile reads. Resolved from MAKEFILE_DIR like every other
# tool here, never looked up inside DOTFILES_DIR.
init:
	@GIT_USER_NAME="$(GIT_USER_NAME)" GIT_USER_EMAIL="$(GIT_USER_EMAIL)" \
	 GIT_SIGNING_KEY="$(GIT_SIGNING_KEY)" \
	 JJ_USER_NAME="$(JJ_USER_NAME)" JJ_USER_EMAIL="$(JJ_USER_EMAIL)" \
	 $(MAKEFILE_DIR)/bin/dotfiles-init $(if $(check),--check)

update:
	@bin/dotfiles-update

backup:
	@bin/dotfiles-backup

## Install this checkout's user.js into the Firefox profiles that read it
# Not folded into `link`: stow's target (~/.config/firefox/user.js) is a path
# Firefox never opens, and a browser profile is not something `make link`
# should reach into unasked. Resolved from MAKEFILE_DIR like every other tool
# here — never looked up inside DOTFILES_DIR, which tests point elsewhere.
firefox:
	@DOTFILES_DIR="$(DOTFILES_DIR)" $(MAKEFILE_DIR)/bin/firefox-user-js install \
		$(if $(filter all,$(profiles)),--all) $(if $(copy),--copy) $(if $(dry),--dry-run)

## Install this checkout's Claude Code themes into Claude's own config dir
# Not folded into `link` for the same reason as `firefox`: stow's target
# (~/.config/claude/themes) is a path Claude Code never opens. Themes are read
# from ~/.claude/themes (or $$CLAUDE_CONFIG_DIR/themes).
claude-themes:
	@DOTFILES_DIR="$(DOTFILES_DIR)" $(MAKEFILE_DIR)/bin/claude-themes install 		$(if $(copy),--copy) $(if $(dry),--dry-run)

## Add the tracked Claude Code marketplaces, plugins and MCP servers
# Dry run unless apply=1. Drives the `claude` CLI; ~/.claude and
# ~/.claude.json are never tracked (they hold tokens and session state).
claude-sync:
	@$(MAKEFILE_DIR)/bin/claude-sync $(if $(apply),--apply) $(if $(only),--only $(only))

## Point Hermes Agent at the local Ollama (dry run unless apply=1)
# ~/.hermes/config.yaml is never tracked; only four model keys are set.
hermes-offline:
	@$(MAKEFILE_DIR)/bin/hermes-offline $(if $(apply),--apply) $(if $(pull),--pull)

## Install and check everything that takes over at Claude's limit, Linux box only (dry run unless apply=1)
agent-backup:
	@$(MAKEFILE_DIR)/bin/agent-backup $(if $(apply),--apply)

## Install the Omarchy rice (see .config/palette/rice.sh) and desktop settings (dry run unless apply=1)
# Not folded into `link`: Omarchy owns ~/.config/hypr and ~/.config/omarchy,
# so omarchy/setup.sh places single files and drives Omarchy's own commands
# instead of stowing. On any other machine it says so and does nothing.
omarchy:
	@$(MAKEFILE_DIR)/omarchy/setup.sh $(if $(apply),--apply) $(if $(only),--only $(only)) $(if $(rice),--rice $(rice))

## Benchmark interactive zsh startup against a performance budget
bench-shell:
	@bin/dotfiles-bench-shell --runs "$(if $(runs),$(runs),7)" --budget-ms "$(if $(budget),$(budget),900)"

## Create an isolated worktree for a parallel session
worktree-add:
	@if [ -z "$(name)" ]; then \
		echo "Usage: make worktree-add name=<task> [base=<branch>]"; \
		exit 1; \
	fi
	@bin/dotfiles-worktree add "$(name)" "$(if $(base),$(base),main)"

## List active worktrees
worktree-list:
	@bin/dotfiles-worktree list

## Remove a worktree by name (or use path via script directly)
worktree-remove:
	@if [ -z "$(name)" ]; then \
		echo "Usage: make worktree-remove name=<task> [force=1]"; \
		exit 1; \
	fi
	@if [ -n "$(force)" ]; then \
		bin/dotfiles-worktree remove --force "$(name)"; \
	else \
		bin/dotfiles-worktree remove "$(name)"; \
	fi

## Prune stale worktree metadata
worktree-prune:
	@bin/dotfiles-worktree prune

backup-compress:
	@bin/dotfiles-backup --compress

backup-cleanup:
	@bin/dotfiles-backup --cleanup

# ============================================================================
# Automated Sync - Daily git pull via launchd (macOS) or systemd (Linux)
# ============================================================================

LAUNCH_AGENTS := $(HOME)/Library/LaunchAgents
SYNC_PLIST := com.dotfiles.sync.plist
SYNC_LOG := $(HOME)/Library/Logs/dotfiles-sync.log
SYSTEMD_USER := $(HOME)/.config/systemd/user

ifeq ($(OS),macos)

## Install automated daily sync service
sync-install:
	@echo "Installing dotfiles sync service..."
	@mkdir -p $(LAUNCH_AGENTS) $(HOME)/Library/Logs
	@sed -e "s|__DOTFILES_DIR__|$(DOTFILES_DIR)|g" -e "s|__SYNC_LOG__|$(SYNC_LOG)|g" \
	    .config/macos/$(SYNC_PLIST) > $(LAUNCH_AGENTS)/$(SYNC_PLIST)
	@plutil -lint $(LAUNCH_AGENTS)/$(SYNC_PLIST)
	@launchctl load $(LAUNCH_AGENTS)/$(SYNC_PLIST)
	@echo "✓ Sync service installed (runs daily at 10:00 AM)"
	@echo "  Run 'make sync-status' to verify"

## Remove automated sync service
sync-uninstall:
	@echo "Removing dotfiles sync service..."
	@launchctl unload $(LAUNCH_AGENTS)/$(SYNC_PLIST) 2>/dev/null || true
	@rm -f $(LAUNCH_AGENTS)/$(SYNC_PLIST)
	@echo "✓ Sync service removed"

## Check sync service status
sync-status:
	@echo "Sync service status:"
	@launchctl list | grep -E "PID|dotfiles.sync" || echo "  Service not loaded"
	@echo ""
	@if [ -s "$(SYNC_LOG)" ]; then \
		echo "Recent log ($(SYNC_LOG)):"; \
		tail -5 "$(SYNC_LOG)"; \
	else \
		echo "No log output yet ($(SYNC_LOG))"; \
	fi
else
sync-install:
	@mkdir -p "$(SYSTEMD_USER)"
	@for unit in dotfiles-sync.service dotfiles-sync.timer; do \
		sed -e "s|__DOTFILES_DIR__|$(DOTFILES_DIR)|g" "$(DOTFILES_DIR)/omarchy/systemd/$$unit" \
			> "$(SYSTEMD_USER)/$$unit" || exit 1; \
	done
	@systemctl --user daemon-reload
	@systemctl --user enable --now dotfiles-sync.timer
	@echo "✓ Sync service installed (runs daily at 10:00 AM)"

sync-uninstall:
	@systemctl --user disable --now dotfiles-sync.timer 2>/dev/null || true
	@rm -f "$(SYSTEMD_USER)/dotfiles-sync.service" "$(SYSTEMD_USER)/dotfiles-sync.timer"
	@systemctl --user daemon-reload
	@echo "✓ Sync service removed"

sync-status:
	@systemctl --user list-timers dotfiles-sync.timer --all
	@journalctl --user -u dotfiles-sync.service -n 5 --no-pager
endif

## Run sync manually (for testing)
sync-run:
	@bin/dotfiles-sync

# Removes only broken links that pointed into this checkout; broken links
# owned by other tools under ~/.config are left alone. The ownership rule
# (lexical resolution, because a broken link's target cannot be canonicalised
# on disk) lives in bin/link-state, which dotfiles-doctor reads too.
clean:
	@echo "Cleaning broken symlinks..."
	@DOTFILES_DIR="$(DOTFILES_DIR)" $(MAKEFILE_DIR)/bin/link-state | \
		awk -F'\t' '$$1 == "broken-ours" { print $$2 }' | \
		while IFS= read -r link; do rm -f "$$link"; echo "Removed $$link"; done
	@echo "✓ Cleanup complete"

## Restore files from a dotfiles-backup snapshot (default: latest)
restore:
	@bin/dotfiles-restore $(if $(backup),$(backup),)

## Restore the .zshenv backup made by `make link` (or the legacy .zshenv.bak)
# Restoring the backup is part of undo; this recipe's own copy moved the
# backup over whatever was at ~/.zshenv.
restore-zshenv: unlink

brew-update:
	@echo "Updating Homebrew..."
	@brew update && brew upgrade
	@echo "✓ Homebrew updated"

brew-cleanup:
	@echo "Cleaning up Homebrew..."
	@brew cleanup
	@echo "✓ Homebrew cleanup complete"

## Dry-run: Show what symlinks would be created without making changes
link-dry-run: stow-$(OS)
	@DOTFILES_DIR="$(DOTFILES_DIR)" "$(MAKEFILE_DIR)/bin/dotfiles-link"

## Docker-based testing (clean environment)
# One Dockerfile (test/Dockerfile), one pinned base image per distro. The
# container runs the platform's real `make` path, then the suite and doctor.
# Upstream publishes no arm64 archlinux image, so Arch always runs as
# linux/amd64: native on CI runners, emulated (and slow) on Apple Silicon.
DOCKER_BASE_ubuntu := ubuntu:24.04@sha256:008173c23f95b170204355c12626cb5a965d779a7e1283b09e9cffbb1bf33ca3
DOCKER_BASE_arch := archlinux:latest@sha256:bb1e5dd58eb79755e736ac530292074f4408572c0fbc4306cd62b431fdf356f0
DOCKER_PLATFORM_arch := --platform linux/amd64
docker_build = docker build $(DOCKER_PLATFORM_$(1)) --build-arg BASE=$(DOCKER_BASE_$(1)) \
	-t dotfiles-test-$(1) -f test/Dockerfile .

test-docker:
	@echo "Building and running the install + tests in an Ubuntu container..."
	$(call docker_build,ubuntu)
	docker run --rm dotfiles-test-ubuntu

test-docker-arch:
	@echo "Building and running make arch + tests in an Arch Linux container..."
	$(call docker_build,arch)
	docker run $(DOCKER_PLATFORM_arch) --rm dotfiles-test-arch

test-docker-interactive:
	@echo "Starting interactive Ubuntu container..."
	$(call docker_build,ubuntu)
	docker run -it --rm dotfiles-test-ubuntu /bin/bash

# ============================================================================
# Help
# ============================================================================

## Show available make targets
help:
	@echo "Lorenzo's Dotfiles - Available Commands"
	@echo ""
	@echo "Installation (Traditional):"
	@echo "  make              - Full installation for detected OS"
	@echo "  make macos        - macOS installation (Homebrew-based)"
	@echo "  make arch         - Arch Linux installation"
	@echo "  make link         - Create symlinks only"
	@echo "  make link-dry-run - Show what link would do without changing anything"
	@echo "  make unlink       - Remove symlinks"
	@echo ""
	@echo "Packages:"
	@echo "  make brew-packages    - Install Homebrew formulae"
	@echo "  make cask-apps        - Install day-one Homebrew casks (install/Caskfile)"
	@echo "  make cask-apps-extra  - Install optional casks (install/Caskfile.extra)"
	@echo "  make node-packages    - Install npm packages"
	@echo "  make rust-packages    - Install Cargo packages"
	@echo "  make vscode-extensions - Install Codefile extensions (VSCodium/VS Code)"
	@echo "  make duti             - Set macOS default apps from install/duti"
	@echo ""
	@echo "Maintenance:"
	@echo "  make init [check=1] - Create the gitignored local files (git/jj identity);"
	@echo "                      check=1 only reports and exits non-zero if unconfigured"
	@echo "  make doctor       - Run health check"
	@echo "  make update       - Update all packages"
	@echo "  make backup       - Backup configurations"
	@echo "  make firefox [profiles=all] [copy=1] [dry=1] - Install user.js into"
	@echo "                      the Firefox profiles that read it (bin/firefox-user-js status"
	@echo "                      reports where it landed)"
	@echo "  make claude-themes [copy=1] [dry=1] - Install the tracked Claude Code themes"
	@echo "                      into ~/.claude/themes (bin/claude-themes status reports them)"
	@echo "  make claude-sync [apply=1] [only=marketplaces|plugins|mcp|hooks] - Claude Code"
	@echo "                      plugins, user-scope MCP servers and hooks (dry run by default)"
	@echo "  make hermes-offline [apply=1] [pull=1] - Hermes Agent on the local Ollama"
	@echo "                      (docs/hermes.md; dry run by default)"
	@echo "  make agent-backup [apply=1] - The local agents for when Claude's limit is reached"
	@echo "                      (docs/agent-backup.md; dry run by default)"
	@echo "  make omarchy [apply=1] [only=<step>] [rice=<name>] - Omarchy rice + desktop settings"
	@echo "                      on Omarchy (omarchy/setup.sh; dry run unless apply=1)"
	@echo "  make restore [backup=/path] - Restore latest/specified backup snapshot"
	@echo "  make restore-zshenv - Same as unlink: undo links, restore the pre-link .zshenv"
	@echo "  make bench-shell [runs=7] [budget=900] - Benchmark zsh startup budget"
	@echo "  make daily        - Run core pre-push checks (shell, docs, tests)"
	@echo "  make worktree-add name=<task> [base=main] - New isolated worktree"
	@echo "  make worktree-list - List worktrees"
	@echo "  make worktree-remove name=<task> [force=1] - Remove worktree"
	@echo "  make worktree-prune - Prune stale worktree metadata"
	@echo "  make clean        - Remove broken symlinks"
	@echo "  make test-setup   - Install test dependencies (bats)"
	@echo "  make test         - Run test suite"
	@echo "  make test-docker  - Link + run test suite in an Ubuntu container"
	@echo "  make test-docker-arch - make arch (full pacmanfile) + test suite in an Arch container"
	@echo "  make lint         - Linters and validators only (what CI's Lint job runs)"
	@echo "  make verify       - Run full repository verification"
	@echo "  make verify-config-live - Check tracked configs are actually honoured"
	@echo ""
	@echo "Automated Sync (macOS):"
	@echo "  make sync-install   - Enable daily auto-sync"
	@echo "  make sync-uninstall - Disable auto-sync"
	@echo "  make sync-status    - Check sync service status"
	@echo "  make sync-run       - Run sync manually"
	@echo ""
	@echo "Environment:"
	@echo "  SKIP_KINDS=\"rust pacman\"  - Skip these manifest kinds"
	@echo "                          (brew cask cask-extra npm rust pacman code winget)"
	@echo "  STRICT_PACKAGES=1       - Make a package install failure fatal"
	@echo "  SKIP_DOCKER=1           - Skip both container tests in make verify"
	@echo "  SKIP_ARCH_DOCKER=1      - Skip only the Arch container (slow under"
	@echo "                          amd64 emulation on Apple Silicon; CI still runs it)"
	@echo "  SKIP_LINTERS=1          - Skip shellcheck/markdownlint/gitleaks in make verify"
	@echo "  BATS_REPORT_DIR=dir     - make test also writes bats.tap, junit report.xml"
	@echo "                          and property-test seeds there (CI's report)"
	@echo "  PROP_CASES=n            - Inputs per property test (default 40)"
	@echo "  GIT_USER_NAME=...       - Git identity for make init (else it prompts)"
	@echo "  GIT_USER_EMAIL=...      - Git email for make init"
	@echo "  GIT_SIGNING_KEY=...     - Optional GPG signing key for make init"
	@echo "  JJ_USER_NAME=...        - jj identity for make init (defaults to GIT_USER_NAME)"
	@echo "  JJ_USER_EMAIL=...       - jj email for make init (defaults to GIT_USER_EMAIL)"
	@echo ""
	@echo "See README.md for full documentation."
