#!/usr/bin/env bats
# Tests for bin/ utility scripts

load test_helper/common

setup() {
    setup_test_env
}

teardown() {
    cleanup_test_env
}

@test "dotfiles-update detects missing dotfiles directory" {
    run env HOME="$TEST_HOME" DOTFILES_DIR="$TEST_HOME/nonexistent" \
        PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
        bash bin/dotfiles-update
    assert_failure
    assert_output --partial "not found"
}

@test "dotfiles-backup accepts --help flag" {
    run bin/dotfiles-backup --help
    assert_success
    assert_output --partial "Usage:"
}

@test "dotfiles-backup accepts --compress flag" {
    mkdir -p "$TEST_TEMP_DIR/backups"
    printf 'export TEST=1\n' > "$TEST_HOME/.zshrc"
    run env HOME="$TEST_HOME" BACKUP_DIR="$TEST_TEMP_DIR/backups" \
        PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
        bash bin/dotfiles-backup --compress
    assert_success
    assert_output --partial "Backup completed successfully!"
}

@test "dotfiles-backup accepts --cleanup flag" {
    mkdir -p "$TEST_TEMP_DIR/backups/20260101_000000"
    run env HOME="$TEST_HOME" BACKUP_DIR="$TEST_TEMP_DIR/backups" \
        PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
        bash bin/dotfiles-backup --cleanup
    assert_success
}

@test "dotfiles-restore accepts --help flag" {
    run bin/dotfiles-restore --help
    assert_success
    assert_output --partial "Usage:"
}

@test "dotfiles-restore restores files from a backup snapshot" {
    local backup_path="$TEST_TEMP_DIR/backups/20260101_010101"
    mkdir -p "$backup_path/configs" "$backup_path/ssh" "$TEST_HOME/.ssh"
    echo "export TEST_RESTORE=1" > "$backup_path/configs/.zshrc"
    echo "Host github.com" > "$backup_path/ssh/config"

    run env HOME="$TEST_HOME" BACKUP_DIR="$TEST_TEMP_DIR/backups" \
        bin/dotfiles-restore "$backup_path"
    assert_success
    [[ -f "$TEST_HOME/.zshrc" ]]
    [[ -f "$TEST_HOME/.ssh/config" ]]
}

@test "dotfiles-bench-shell accepts --help flag" {
    run bin/dotfiles-bench-shell --help
    assert_success
    assert_output --partial "Usage:"
}

@test "dotfiles-worktree accepts --help flag" {
    run bin/dotfiles-worktree --help
    assert_success
    assert_output --partial "Usage:"
}

@test "platform helper has proper shebang" {
    [[ "$(head -n1 bin/platform)" == "#!/"* ]]
}

# General script validation
@test "all bin scripts have execute permission" {
    for script in bin/*; do
        if [[ -f "$script" ]] && [[ "$script" != */README.md ]]; then
            [[ -x "$script" ]] || {
                echo "Script not executable: $script"
                return 1
            }
        fi
    done
}

# bin/README.md is an index that points at each script's --help rather than
# repeating it, so every script must answer --help, and must do it without
# acting: a script that ignored the flag would run for real here.
@test "every bin script prints help for --help and exits 0" {
    local script
    for script in bin/*; do
        [[ -f "$script" && "$script" != */README.md ]] || continue
        run env HOME="$TEST_HOME" "$script" --help </dev/null
        [[ "$status" -eq 0 && -n "$output" ]] || {
            echo "no --help: $script (status $status)"
            return 1
        }
    done
}

@test "no bin scripts have syntax errors" {
    for script in bin/*; do
        if [[ -f "$script" ]] && [[ "$script" != */README.md ]]; then
            if [[ "$(head -n1 "$script")" == *bash* ]]; then
                bash -n "$script" || {
                    echo "Syntax error in: $script"
                    return 1
                }
            fi
        fi
    done
}

# dotfiles-why tests
@test "dotfiles-why prints the rationale from the manifest line" {
    run bin/dotfiles-why ripgrep
    assert_success
    assert_output --partial "### ripgrep"
    assert_output --partial "Fast recursive grep"
    assert_output --partial "Installed via:** brew, pacman"
}

@test "dotfiles-why finds a package by the command it provides" {
    run bin/dotfiles-why rg
    assert_success
    assert_output --partial "### ripgrep"
    assert_output --partial "Command:** \`rg\`"
    # Only the Brewfile line names rg, but the pacmanfile installs ripgrep too.
    assert_output --partial "Installed via:** brew, pacman"
}

@test "dotfiles-why --list lists each package once" {
    run bash -c 'bin/dotfiles-why --list | sort | uniq -d'
    assert_success
    assert_output ""
    run bin/dotfiles-why --list
    assert_output --partial "ripgrep"
}

@test "dotfiles-why fails cleanly on unknown tool" {
    run bin/dotfiles-why this-tool-does-not-exist
    assert_failure
    assert_output --partial "No manifest entry"
}

@test "dotfiles-backup completes when a single config file is present" {
    mkdir -p "$TEST_TEMP_DIR/backups"
    printf 'export TEST_BACKUP=1\n' > "$TEST_HOME/.zshrc"

    run env HOME="$TEST_HOME" BACKUP_DIR="$TEST_TEMP_DIR/backups" \
        PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
        bash bin/dotfiles-backup
    assert_success
    assert_output --partial "Backup completed successfully!"

    local backup_path
    backup_path="$(find "$TEST_TEMP_DIR/backups" -maxdepth 1 -mindepth 1 -type d | head -n 1)"
    [[ -n "$backup_path" ]]
    [[ -f "$backup_path/MANIFEST.txt" ]]
    [[ -f "$backup_path/configs/.zshrc" ]]
}

@test "dotfiles-backup cleanup keeps the latest five backups" {
    mkdir -p \
        "$TEST_TEMP_DIR/backups/20260101_000000" \
        "$TEST_TEMP_DIR/backups/20260102_000000" \
        "$TEST_TEMP_DIR/backups/20260103_000000" \
        "$TEST_TEMP_DIR/backups/20260104_000000" \
        "$TEST_TEMP_DIR/backups/20260105_000000" \
        "$TEST_TEMP_DIR/backups/20260106_000000"

    run env HOME="$TEST_HOME" BACKUP_DIR="$TEST_TEMP_DIR/backups" \
        PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
        bash bin/dotfiles-backup --cleanup
    assert_success

    local backup_count
    backup_count="$(find "$TEST_TEMP_DIR/backups" -maxdepth 1 -mindepth 1 -type d -name '20*' | wc -l | tr -d '[:space:]')"
    [[ "$backup_count" -eq 5 ]]
}

# Regression: `dotfiles-why` with no args launched fzf without a TTY and hung.
@test "dotfiles-why without a terminal prints usage and exits 1" {
    run bash -c 'bin/dotfiles-why </dev/null'
    assert_failure
    assert_output --partial "Usage:"
}

@test "scripts and tests that run on macOS use no bash 4 builtins (macOS ships bash 3.2)" {
	# The pattern is split so this test's own source does not match it.
	run bash -c "git grep -nE '\\b(map)file\\b|\\b(read)array\\b|declare -[a-zA-Z]*A' \
		-- bin test install.sh | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#'"
	[[ -z "$output" ]] || {
		echo "bash 4 builtin found; macOS runs these under bash 3.2. Fill arrays with"
		echo "  while IFS= read -r x; do arr+=(\"\$x\"); done < <(producer)"
		echo "and replace associative arrays with parallel arrays or awk:"
		echo "$output"
		return 1
	}
}

# Prints file:line for every pipe into a quiet grep (grep, egrep or fgrep with
# -q, --quiet or --silent anywhere among its arguments). Lines continued with a
# trailing `|` or `\` are joined first; comment lines and `||` are not pipes.
find_pipes_into_quiet_grep() {
	awk '
		FNR == 1 { buf = "" }
		/^[[:space:]]*#/ { next }
		{
			if (buf == "") start = FNR
			buf = buf " " $0
			if ($0 ~ /(\||\\)[[:space:]]*$/) next
			if (buf ~ /(^|[^|])\|[[:space:]\\]*[ef]?grep([[:space:]]+[^|;&)[:space:]]+)*[[:space:]]+(-[A-Za-z]*q[A-Za-z]*|--quiet|--silent)([[:space:];&|)]|$)/)
				print FILENAME ":" start
			buf = ""
		}
	' "$@"
}

@test "the pipe-into-grep -q guard catches every form and spares the safe ones" {
	local p='|' f="$BATS_TEST_TMPDIR/sample.sh"
	printf '%s\n' \
		"echo a $p grep -q a" \
		"echo a $p grep -Fxq -- a" \
		"echo a $p grep --quiet a" \
		"echo a $p grep -F -e a -q" \
		"echo a $p egrep -q a" \
		"echo a $p" \
		"	grep -q a" \
		"echo a \\" \
		"	$p fgrep --silent a" \
		>"$f"
	run find_pipes_into_quiet_grep "$f"
	assert_output "$(printf '%s\n' "$f":{1,2,3,4,5,6,8})"

	printf '%s\n' \
		'grep -Fxq -- a <<< "$list"' \
		"[[ \$(echo a $p grep -c a) -eq 1 ]]" \
		"false $p$p grep -q a f" \
		"# echo a $p grep -q a" \
		"echo a $p grep -v q" \
		>"$f"
	run find_pipes_into_quiet_grep "$f"
	assert_output ""
}

@test "no command is piped into grep -q (SIGPIPE + pipefail makes a match read as a miss)" {
	# grep -q exits on the first match; a producer still writing gets
	# SIGPIPE, and under `set -o pipefail` the pipeline then fails. It only
	# bites when timing goes the wrong way, so it shows up as a flaky test.
	# Scoped to the trees that run under pipefail; plain-sh files have neither
	# pipefail nor here-strings.
	local f files=()
	while IFS= read -r f; do files+=("$f"); done < <(git grep -lI '' -- bin omarchy test install.sh)
	run find_pipes_into_quiet_grep "${files[@]}"
	[[ -z "$output" ]] || {
		echo "Pipe into grep -q found. Feed grep a here-string or a file instead:"
		echo "  grep -Fxq -- \"\$x\" <<< \"\$list\"    or    grep -q pat <<< \"\$(producer)\""
		echo "$output"
		return 1
	}
}
