#!/usr/bin/env bats
# bin/gh-merge-local-green - merges only when the check passes on the PR head
# merged with its base. A real origin holds the base and the PR head; a stub
# `gh` answers `pr view` from the variables below, which a check command can
# change mid-run by writing assignments to $PR_CHANGES, and logs every merge call.

load test_helper/common

GMLG="$DOTFILES_DIR/bin/gh-merge-local-green"

setup() {
    setup_test_env
    ORIGIN="$TEST_TEMP_DIR/origin.git"
    CLONE="$TEST_TEMP_DIR/clone"
    GH_LOG="$TEST_TEMP_DIR/gh.log"
    PR_CHANGES="$TEST_TEMP_DIR/pr-changes"
    DRAFT=false BASE=main BRANCH=feat/a FORK=false LABEL=bug
    export GH_LOG PR_CHANGES DRAFT BASE BRANCH FORK LABEL GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

    git init -q --bare -b main "$ORIGIN"
    git clone -q "$ORIGIN" "$CLONE" 2>/dev/null
    cd "$CLONE"
    echo base > file && git add file && git commit -qm base && git push -q origin main
    git checkout -qb feature
    echo feature > other && git add other && git commit -qm feature
    HEAD_SHA=$(git rev-parse HEAD)
    git push -q origin "HEAD:refs/pull/7/head"
    git checkout -q main
    export HEAD_SHA

    STUB_BIN="$TEST_TEMP_DIR/bin"
    mkdir -p "$STUB_BIN"
    cat > "$STUB_BIN/gh" <<'STUB'
#!/usr/bin/env bash
[ ! -e "$PR_CHANGES" ] || . "$PR_CHANGES"
case "$1 $2 $*" in
    "pr view"*)
        jq -n --arg head "$HEAD_SHA" --arg base "$BASE" --arg branch "$BRANCH" \
            --argjson draft "$DRAFT" --argjson fork "$FORK" --arg label "$LABEL" \
            '{headRefOid: $head, baseRefName: $base, headRefName: $branch, isDraft: $draft, isCrossRepository: $fork, labels: [{name: $label}]}' |
            jq -r "${@: -1}" ;;
    "repo view"*) echo main ;;
    "pr list"*"--base $BRANCH "*) [ -n "${CHILDREN:-}" ] && printf '%s\n' $CHILDREN ;;
    "pr merge"*|"pr edit"*) printf '%s\n' "$*" >> "$GH_LOG" ;;
esac
STUB
    chmod +x "$STUB_BIN/gh"
    export PATH="$STUB_BIN:$PATH"
}

teardown() { cleanup_test_env; }

@test "merges the exact head commit when the check passes on head plus base" {
    run "$GMLG" 7 -R o/r -C "$CLONE" -- test -f other
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $HEAD_SHA --squash --delete-branch" ]
}

@test "retargets PRs stacked on the merged branch before it is deleted" {
    CHILDREN="8" run "$GMLG" 7 -R o/r -C "$CLONE" -- true
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr edit 8 -R o/r --base main
pr merge 7 -R o/r --match-head-commit $HEAD_SHA --squash --delete-branch" ]
}

@test "leaves other PRs alone when the merged PR comes from a fork" {
    FORK=true CHILDREN="8" run "$GMLG" 7 -R o/r -C "$CLONE" -- true
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $HEAD_SHA --squash --delete-branch" ]
}

@test "leaves PRs based on the default branch alone when merging it elsewhere" {
    git push -q origin main:release
    BRANCH=main BASE=release CHILDREN="8" run "$GMLG" 7 -R o/r -C "$CLONE" -- true
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $HEAD_SHA --squash --delete-branch" ]
}

# Runs a passing check that also runs $1, then expects no merge and no retarget.
assert_stops_when() {
    CHILDREN="8" run "$GMLG" 7 -R o/r -C "$CLONE" -- bash -c "$1"
    [ "$status" -ne 0 ]
    [[ "$output" == *"while the check ran"* ]]
    [ ! -e "$GH_LOG" ]
}

@test "stops when the base branch moves during the check" {
    assert_stops_when "git -C '$CLONE' commit -q --allow-empty -m moved && git -C '$CLONE' push -q origin main"
}

@test "stops when the base branch is deleted during the check" {
    git push -q origin main:release
    BASE=release assert_stops_when "git -C '$CLONE' push -q origin :release"
}

@test "stops when the PR is retargeted during the check" {
    git push -q origin main:release
    assert_stops_when 'echo BASE=release > "$PR_CHANGES"'
}

@test "stops when the PR head changes during the check" {
    assert_stops_when 'echo HEAD_SHA=0123456789abcdef0123456789abcdef01234567 > "$PR_CHANGES"'
}

@test "stops when the PR becomes a draft during the check" {
    assert_stops_when 'echo DRAFT=true > "$PR_CHANGES"'
}

@test "stops when the PR is labelled hold during the check" {
    assert_stops_when 'echo LABEL=hold > "$PR_CHANGES"'
}

@test "refuses a PR labelled hold without running the check" {
    LABEL=hold CHILDREN="8" run "$GMLG" 7 -R o/r -C "$CLONE" -- touch "$TEST_TEMP_DIR/ran"
    [ "$status" -eq 1 ]
    [[ "$output" == *"is labelled hold"* ]]
    [ ! -e "$TEST_TEMP_DIR/ran" ]
    [ ! -e "$GH_LOG" ]
}

@test "runs the check against the current base tip, not the PR's fork point" {
    echo newer > later && git add later && git commit -qm later && git push -q origin main
    run "$GMLG" 7 -R o/r -C "$CLONE" -- test -f later
    [ "$status" -eq 0 ]
}

@test "--admin is passed to the merge, and only when asked for" {
    run "$GMLG" 7 -R o/r -C "$CLONE" --admin -- true
    [ "$status" -eq 0 ]
    [ "$(cat "$GH_LOG")" = "pr merge 7 -R o/r --match-head-commit $HEAD_SHA --squash --delete-branch --admin" ]
}

@test "--admin does not merge when the check fails" {
    run "$GMLG" 7 -R o/r -C "$CLONE" --admin -- false
    [ "$status" -ne 0 ]
    [ ! -e "$GH_LOG" ]
}

@test "does not merge when the check fails" {
    run "$GMLG" 7 -R o/r -C "$CLONE" -- false
    [ "$status" -ne 0 ]
    [[ "$output" == *"check failed"* ]]
    [ ! -e "$GH_LOG" ]
}

@test "does not merge a head that conflicts with its base" {
    echo clash > other && git add other && git commit -qm clash && git push -q origin main
    run "$GMLG" 7 -R o/r -C "$CLONE" -- true
    [ "$status" -ne 0 ]
    [[ "$output" == *"does not merge cleanly"* ]]
    [ ! -e "$GH_LOG" ]
}

@test "does not merge a draft" {
    DRAFT=true run "$GMLG" 7 -R o/r -C "$CLONE" -- true
    [ "$status" -ne 0 ]
    [ ! -e "$GH_LOG" ]
}

@test "refuses to run without a check command" {
    run "$GMLG" 7 -R o/r -C "$CLONE"
    [ "$status" -ne 0 ]
    [ ! -e "$GH_LOG" ]
}

@test "leaves no worktree behind" {
    run "$GMLG" 7 -R o/r -C "$CLONE" -- true
    [ "$(git -C "$CLONE" worktree list | wc -l)" -eq 1 ]
}
