#!/usr/bin/env bats
# bin/gh-merge-green - merges only when the PR head has checks and all pass.
# A stub `gh` answers from files and logs every merge call.

load test_helper/common

GMG="$DOTFILES_DIR/bin/gh-merge-green"
SHA=0123456789abcdef0123456789abcdef01234567

setup() {
    setup_test_env
    STUB_BIN="$TEST_TEMP_DIR/bin"
    GH_LOG="$TEST_TEMP_DIR/gh.log"
    N_CHECKS=2
    WATCH_RC=0
    CHILDREN=""
    BRANCH=feat/a
    FORK=false
    BASE=main
    LABEL=bug
    PR_CHANGES="$TEST_TEMP_DIR/pr-changes"
    WATCH_CHANGES=""
    export PR_CHANGES WATCH_CHANGES BASE LABEL
    export GH_LOG N_CHECKS WATCH_RC SHA CHILDREN BRANCH FORK
    mkdir -p "$STUB_BIN"
    cat > "$STUB_BIN/gh" <<'STUB'
#!/usr/bin/env bash
[ ! -e "$PR_CHANGES" ] || . "$PR_CHANGES"
case "$1 $2 $*" in
    "pr view"*)
        jq -n --arg head "$SHA" --arg branch "$BRANCH" --arg base "$BASE" --argjson fork "$FORK" --arg label "$LABEL" \
            '{headRefOid: $head, headRefName: $branch, baseRefName: $base, isCrossRepository: $fork, labels: [{name: $label}]}' |
            jq -r "${@: -1}" ;;
    "repo view"*) echo trunk ;;
    "pr list"*"--base $BRANCH "*) [ -n "$CHILDREN" ] && printf '%s\n' $CHILDREN ;;
    "pr checks"*--json*) echo "$N_CHECKS" ;;
    "pr checks"*--watch*) echo "$WATCH_CHANGES" > "$PR_CHANGES"; exit "$WATCH_RC" ;;
    "pr merge"*|"pr edit"*) printf '%s\n' "$*" >> "$GH_LOG" ;;
esac
STUB
    chmod +x "$STUB_BIN/gh"
    export PATH="$STUB_BIN:$PATH"
}

teardown() { cleanup_test_env; }

@test "merges the exact head commit once every check passes" {
    run "$GMG" 7 -R o/r
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $SHA --squash --delete-branch" ]
}

@test "retargets PRs stacked on this branch before deleting it" {
    CHILDREN="8 9" run "$GMG" 7 -R o/r
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr edit 8 -R o/r --base main
pr edit 9 -R o/r --base main
pr merge 7 -R o/r --match-head-commit $SHA --squash --delete-branch" ]
}

@test "leaves other PRs alone when the merged PR comes from a fork" {
    FORK=true CHILDREN="8" run "$GMG" 7 -R o/r
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $SHA --squash --delete-branch" ]
}

@test "leaves PRs based on the default branch alone when merging it elsewhere" {
    BRANCH=trunk CHILDREN="8" run "$GMG" 7 -R o/r
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $SHA --squash --delete-branch" ]
}

@test "refuses a PR labelled hold without waiting for its checks" {
    LABEL=hold CHILDREN="8" run "$GMG" 7 -R o/r
    [ "$status" -eq 1 ]
    [[ "$output" == *"is labelled hold"* ]]
    [ ! -e "$PR_CHANGES" ]
    [ ! -e "$GH_LOG" ]
}

@test "stops when the PR is retargeted, held or gets a new head during the watch" {
    for change in BASE=release LABEL=hold SHA=89abcdef0123456789abcdef0123456789abcdef; do
        rm -f "$PR_CHANGES"
        WATCH_CHANGES="$change" CHILDREN="8" run "$GMG" 7 -R o/r
        [ "$status" -ne 0 ]
        [[ "$output" == *"changed while the checks ran"* ]]
        [ ! -e "$GH_LOG" ]
    done
}

@test "leaves stacked PRs alone when the branch is kept" {
    CHILDREN="8" run "$GMG" 7 --squash
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 --match-head-commit $SHA --squash" ]
}

@test "refuses a head with no checks" {
    N_CHECKS=0 run "$GMG" 7
    [ "$status" -eq 1 ]
    [[ "$output" == *"has no checks"* ]]
    [ ! -e "$GH_LOG" ]
}

@test "refuses when a check fails" {
    WATCH_RC=1 run "$GMG" 7
    [ "$status" -eq 1 ]
    [[ "$output" == *"did not all pass"* ]]
    [ ! -e "$GH_LOG" ]
}

@test "passes merge flags through" {
    run "$GMG" 7 --rebase
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 --match-head-commit $SHA --rebase" ]
}

@test "needs a PR argument" {
    run "$GMG"
    [ "$status" -eq 1 ]
    [[ "$output" == *usage* ]]
}
