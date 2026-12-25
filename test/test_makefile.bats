#!/usr/bin/env bats
#
# The Makefile's own preamble: how it finds its tools and hands PATH to
# recipes. Behaviour that belongs to a target lives with that target's module.

load 'test_helper/common'

@test "recipes run when a PATH entry contains a space" {
	# Regression: SHELL was `env PATH=$(PATH) /bin/bash`, unquoted, so one
	# spaced entry (the Claude desktop app adds several under
	# "Application Support") split the value and every recipe exited 127.
	mkdir -p "$BATS_TEST_TMPDIR/with space"
	PATH="$BATS_TEST_TMPDIR/with space:$PATH" run make -s -C "$DOTFILES_DIR" help
	assert_success
	[[ "$output" != *"No such file or directory"* ]]
}

@test "make -f from another directory still detects the platform" {
	# Regression: bin/platform was invoked relative to the cwd, so OS came out
	# empty and `link` depended on a target named `stow-`.
	cd "$BATS_TEST_TMPDIR"
	run make -f "$DOTFILES_DIR/Makefile" -n link
	assert_success
	[[ "$output" != *"stow-'"* ]]
}

# Regression: stow-arch depended on core-arch, so on Arch `make link-dry-run`
# — a preview — ran `pacman -Syu`. OS is forced so this holds on every runner.
@test "link-dry-run on Arch never upgrades the system" {
	run make -n -C "$DOTFILES_DIR" link-dry-run OS=arch
	assert_success
	[[ "$output" != *"-Syu"* ]]
}

@test "link on Arch never upgrades the system" {
	run make -n -C "$DOTFILES_DIR" link OS=arch
	assert_success
	[[ "$output" != *"-Syu"* ]]
}

@test "link on Arch installs only stow when stow is missing" {
	run make -n -C "$DOTFILES_DIR" link OS=arch HAVE_STOW=
	assert_success
	[[ "$output" == *"pacman -S --needed --noconfirm stow"* ]]
	[[ "$output" != *"-Syu"* ]]
}

# The upgrade itself is the pacman kind's update verb; test_install_kind.bats
# asserts that it runs `pacman -Syu --noconfirm`.
@test "make arch still runs the full upgrade" {
	run make -n -C "$DOTFILES_DIR" arch OS=arch
	assert_success
	[[ "$output" == *"install-kind update pacman"* ]]
}

# `verify:` repeats lint's targets instead of naming `lint`, for ci-summary's
# sake (see the Makefile); this keeps the two lists from drifting apart.
@test "verify runs every lint target, then the suite and the containers" {
	prereqs() { sed -n "s/^$1:[[:space:]]*//p" "$DOTFILES_DIR/Makefile"; }
	[[ "$(prereqs verify)" == "$(prereqs lint) verify-tests verify-docker" ]]
}

# $1: exit code of a stub `gitleaks version`; $2: of the scan itself.
# Callers pass HOMEBREW_PREFIX, whose bin the Makefile puts first on PATH: with
# the real one, an installed gitleaks ran instead of the stub.
stub_gitleaks() {
	mkdir -p "$BATS_TEST_TMPDIR/bin"
	printf '#!/bin/sh\n[ "$1" = version ] && exit %s\nexit %s\n' "$1" "$2" >"$BATS_TEST_TMPDIR/bin/gitleaks"
	chmod +x "$BATS_TEST_TMPDIR/bin/gitleaks"
	PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

@test "verify-secrets fails when gitleaks finds a secret" {
	stub_gitleaks 0 1
	run make -C "$DOTFILES_DIR" HOMEBREW_PREFIX="$BATS_TEST_TMPDIR" verify-secrets SKIP_LINTERS=
	assert_failure
}

@test "verify-secrets without a working gitleaks fails in CI and warns elsewhere" {
	stub_gitleaks 1 0
	run make -C "$DOTFILES_DIR" HOMEBREW_PREFIX="$BATS_TEST_TMPDIR" verify-secrets SKIP_LINTERS= CI=true
	assert_failure
	assert_output --partial "CI requires it"
	run make -C "$DOTFILES_DIR" HOMEBREW_PREFIX="$BATS_TEST_TMPDIR" verify-secrets SKIP_LINTERS= CI=
	assert_success
	assert_output --partial "SKIPPED"
}
