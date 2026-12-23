#!/usr/bin/env bats
#
# docs/feature-map.md is the list of what a user can reach. Every make target
# and bin/ script needs a table row there, or a line in the internal allowlist.

load 'test_helper/common'

# Print how to fix each make target and bin/ script that has neither, and fail
# if there is one. Only table rows count: a mention in prose is not a row.
unmapped() {
	local root="$1" rows internal entry name path status=0
	local map="docs/feature-map.md" list="test/allowlist/feature-map-internal.txt"
	rows="$(grep '^|' "$root/$map")"
	internal="$(sed 's/[[:space:]]*#.*//; /^$/d' "$root/$list")"
	for entry in $(
		grep -oE '^[A-Za-z0-9_-]+( +[A-Za-z0-9_-]+)*:([^=]|$)' "$root/Makefile" |
			cut -d: -f1 | tr ' ' '\n' | sort -u | sed 's/^/make:/'
		for path in "$root"/bin/*; do
			[[ -f "$path" && "$path" != *.md ]] && echo "bin/${path##*/}"
		done
	); do
		name="${entry/make:/make }"
		grep -qxF -- "$name" <<< "$internal" && continue
		grep -qE -- "\`$name[\` ]" <<< "$rows" && continue
		echo "$name is missing from $map: add a table row naming \`$name\`, or, if no user runs it, add '$name' to $list"
		status=1
	done
	return "$status"
}

# A checkout with one target and one script, neither in a table row.
fixture() {
	local root="$BATS_TEST_TMPDIR/checkout"
	mkdir -p "$root/bin" "$root/docs" "$root/test/allowlist"
	printf 'X := y\n.PHONY: newthing\nnewthing:\n\t@true\n' > "$root/Makefile"
	touch "$root/bin/new-script" "$root/bin/README.md"
	printf 'Prose: `make newthing`, `bin/new-script`.\n| `make newthing-else` | `bin/new-script-else` |\n' \
		> "$root/docs/feature-map.md"
	touch "$root/test/allowlist/feature-map-internal.txt"
	echo "$root"
}

@test "every make target and bin/ script is in the feature map or listed as internal" {
	run unmapped "$DOTFILES_DIR"
	echo "$output"
	assert_success
}

@test "a target or script with no row fails and says what to do" {
	run unmapped "$(fixture)"
	assert_failure
	assert_output --partial "make newthing is missing from docs/feature-map.md: add a table row"
	assert_output --partial "bin/new-script is missing from docs/feature-map.md: add a table row"
	assert_output --partial "test/allowlist/feature-map-internal.txt"
	[[ "$output" != *README* ]]
}

@test "a table row or an internal allowlist line satisfies the feature map check" {
	root="$(fixture)"
	echo '| New | `make newthing [x=1]` |' >> "$root/docs/feature-map.md"
	echo 'bin/new-script  # why no user runs it' > "$root/test/allowlist/feature-map-internal.txt"
	run unmapped "$root"
	assert_success
}
