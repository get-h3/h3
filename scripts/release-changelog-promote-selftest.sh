#!/usr/bin/env bash
# release-changelog-promote-selftest.sh — offline regression proof for the H3
# release driver's changelog and CI-on-tagged-SHA contracts (RELEASE-H3-015).
#
# Every repository used below is a disposable clone whose origin is a local bare
# repository. The gh executable is a fixture stub: it records every invocation,
# serves controlled workflow runs, and only creates fixture Release records. No
# network, real tag, real GitHub Release, or real workflow is touched.
#
# PASS arms
#   1. the live candidate-heading shape validates; dry-run reports preparation
#   2. the conventional heading validates; dry-run reports preparation
#   3. both fixtures promote, then cut only after local-origin CI matches the tag
#   4. an unsupported unreleased heading fails a dry-run before DRY-RUN COMPLETE
#
# FAIL arms
#   5. CI evidence for the pre-promote SHA fails AFTER the promote commit exists
#      but BEFORE any v0.2.0 tag or GitHub Release is created
#   6. the checkout containing this selftest is byte/state untouched by all arms
#
# Exit codes: 0 = every arm passed, 1 = at least one failed.
set -euo pipefail
# Hooks can export a temporary index/worktree for the outer commit. Never let
# fixture git commands inherit it: all git writes must stay inside the fixtures.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
DRIVER_SOURCE="$SCRIPT_DIR/release.sh"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/h3-release-promote-selftest.XXXXXX")
trap 'rm -rf "$TMP"' EXIT INT TERM

PASSES=0
FAILS=0
RUN_RC=0
FIXTURE=""

ok() { echo "  PASS: $*"; PASSES=$((PASSES + 1)); }
bad() { echo "  FAIL: $*" >&2; FAILS=$((FAILS + 1)); }

expect_rc() { # $1 label, $2 wanted rc, $3 actual rc, $4 output file
    if [ "$3" -eq "$2" ]; then
        ok "$1 exited $2"
    else
        bad "$1 exited $3, wanted $2"
        sed -n '1,35p' "$4" | sed 's/^/      /' >&2
    fi
}

expect_grep() { # $1 label, $2 fixed string, $3 file
    if grep -qF -- "$2" "$3"; then
        ok "$1 names '$2'"
    else
        bad "$1 lacks '$2'"
        sed -n '1,35p' "$3" | sed 's/^/      /' >&2
    fi
}

expect_not_grep() { # $1 label, $2 fixed string, $3 file
    if grep -qF -- "$2" "$3"; then
        bad "$1 unexpectedly contains '$2'"
        sed -n '1,35p' "$3" | sed 's/^/      /' >&2
    else
        ok "$1 does not contain '$2'"
    fi
}

# The fake gh understands exactly the read/write shapes scripts/release.sh uses.
# State rows are <run-id>|<workflow>|<headSha>; calls are logged as plain argv.
FAKE_BIN="$TMP/bin"
mkdir -p "$FAKE_BIN"
cat > "$FAKE_BIN/gh" <<'FAKE_GH'
#!/usr/bin/env bash
set -euo pipefail
: "${GH_STATE:?GH_STATE is required}"
: "${GH_CALL_LOG:?GH_CALL_LOG is required}"
: "${GH_CI_MODE:?GH_CI_MODE is required}"
printf 'gh' >> "$GH_CALL_LOG"
printf ' %s' "$@" >> "$GH_CALL_LOG"
printf '\n' >> "$GH_CALL_LOG"

if [ "${1:-}" = auth ] && [ "${2:-}" = status ]; then
    exit 0
fi

if [ "${1:-}" = workflow ] && [ "${2:-}" = run ]; then
    workflow=$3
    remote_sha=$(git ls-remote origin refs/heads/main | awk '{print $1; exit}')
    [ -n "$remote_sha" ] || { echo "fake gh: origin/main is absent" >&2; exit 1; }
    run_sha=$remote_sha
    if [ "$GH_CI_MODE" = pre-promote ]; then
        run_sha=$(git rev-parse "${remote_sha}^")
    fi
    case "$workflow" in
        pages.yml) id=101 ;;
        roundtrip.yml) id=102 ;;
        *) echo "fake gh: unknown workflow $workflow" >&2; exit 2 ;;
    esac
    printf '%s|%s|%s\n' "$id" "$workflow" "$run_sha" >> "$GH_STATE"
    echo "fake gh: dispatched $workflow as run $id on $run_sha"
    exit 0
fi

if [ "${1:-}" = run ] && [ "${2:-}" = list ]; then
    shift 2
    workflow=""
    jq_filter=""
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --workflow) workflow=$2; shift 2 ;;
            --jq) jq_filter=$2; shift 2 ;;
            --repo|--limit|--json) shift 2 ;;
            *) shift ;;
        esac
    done
    if printf '%s' "$jq_filter" | grep -q 'select(\.headSha'; then
        wanted=$(printf '%s\n' "$jq_filter" | sed -n 's/.*headSha == "\([^"]*\)".*/\1/p')
        if [ -f "$GH_STATE" ]; then
            while IFS='|' read -r id wf sha; do
                if [ "$wf" = "$workflow" ] && { [ "$sha" = "$wanted" ] || [ "$GH_CI_MODE" = pre-promote ]; }; then
                    printf '%s workflow_dispatch completed success\n' "$id"
                fi
            done < "$GH_STATE"
        fi
    elif [ -f "$GH_STATE" ]; then
        while IFS='|' read -r id wf sha; do
            if [ "$wf" = "$workflow" ]; then
                printf '%s headSha=%s completed/success\n' "$id" "$sha"
            fi
        done < "$GH_STATE"
    fi
    exit 0
fi

if [ "${1:-}" = run ] && [ "${2:-}" = view ]; then
    id=$3
    shift 3
    json_fields=""
    jq_filter=""
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --json) json_fields=$2; shift 2 ;;
            --jq) jq_filter=$2; shift 2 ;;
            --repo) shift 2 ;;
            *) shift ;;
        esac
    done
    row=$(awk -F'|' -v id="$id" '$1 == id { print; exit }' "$GH_STATE")
    [ -n "$row" ] || { echo "fake gh: unknown run $id" >&2; exit 1; }
    run_sha=${row##*|}
    case "$json_fields" in
        status,conclusion) printf 'completed success\n' ;;
        headSha) printf '%s\n' "$run_sha" ;;
        jobs)
            case "$jq_filter" in
                *'.steps[]'*) printf 'verify|1|offline fixture test|success\n' ;;
                *) printf 'verify|success\n' ;;
            esac
            ;;
        *) echo "fake gh: unsupported run-view fields $json_fields" >&2; exit 2 ;;
    esac
    exit 0
fi

if [ "${1:-}" = release ] && [ "${2:-}" = create ]; then
    tag=$3
    git rev-parse -q --verify "refs/tags/$tag" >/dev/null
    printf '%s\n' "$tag" > "$GH_STATE.release"
    echo "https://fixture.invalid/releases/$tag"
    exit 0
fi

if [ "${1:-}" = release ] && [ "${2:-}" = view ]; then
    tag=$3
    [ -f "$GH_STATE.release" ] && [ "$(cat "$GH_STATE.release")" = "$tag" ]
    exit $?
fi

echo "fake gh: unsupported invocation: $*" >&2
exit 2
FAKE_GH
chmod +x "$FAKE_BIN/gh"

make_fixture() { # $1 fixture directory, $2 heading shape
    local dir=$1 shape=$2
    FIXTURE="$TMP/$dir"
    git init -q --bare "$FIXTURE-origin.git"
    git clone -q "$FIXTURE-origin.git" "$FIXTURE" 2>/dev/null
    git -C "$FIXTURE" checkout -q -b main
    git -C "$FIXTURE" config user.name "H3 Release Fixture"
    git -C "$FIXTURE" config user.email "release-fixture@example.invalid"
    mkdir -p "$FIXTURE/scripts"
    cp "$DRIVER_SOURCE" "$FIXTURE/scripts/release.sh"
    cat > "$FIXTURE/Makefile" <<'FIXTURE_MAKE'
.PHONY: verify
verify:
	@echo "make verify: ALL PASS — disposable release fixture"
FIXTURE_MAKE
    case "$shape" in
        candidate) heading='## [Unreleased — v0.3.1 candidate] — 2026-11-24' ;;
        conventional) heading='## [Unreleased]' ;;
        malformed) heading='## [Unreleased v0.3.1 candidate] — 2026-11-24' ;;
        *) echo "unknown fixture heading shape: $shape" >&2; return 2 ;;
    esac
    cat > "$FIXTURE/CHANGELOG.md" <<FIXTURE_CHANGELOG
# Changelog

$heading

### Fixed
- exercise the release driver's offline promotion and CI-binding contract.

## [0.1.0] — 2026-09-18

### Added
- previous fixture release.
FIXTURE_CHANGELOG
    git -C "$FIXTURE" add Makefile CHANGELOG.md scripts/release.sh
    git -C "$FIXTURE" commit -q -m "test: seed $shape release fixture"
    git -C "$FIXTURE" tag -a v0.1.0 -m "fixture v0.1.0"
    git -C "$FIXTURE" push -q -u origin main
    git -C "$FIXTURE" push -q origin refs/tags/v0.1.0
}

run_driver() { # $1 output file, $2 CI mode, remaining driver args; sets RUN_RC
    local out=$1 ci_mode=$2
    shift 2
    if (
        cd "$FIXTURE"
        PATH="$FAKE_BIN:$PATH" \
        GH_STATE="$FIXTURE-gh-runs" \
        GH_CALL_LOG="$FIXTURE-gh-calls" \
        GH_CI_MODE="$ci_mode" \
        CI_MAX_POLLS=1 CI_DISCOVER_POLLS=1 CI_POLL_INTERVAL=0 CI_RUN_LIST_LIMIT=10 \
            bash scripts/release.sh "$@"
    ) > "$out" 2>&1; then
        RUN_RC=0
    else
        RUN_RC=$?
    fi
}

assert_successful_exact_sha_cut() { # $1 label, $2 output file
    local label=$1 out=$2 tag_sha remote_main remote_tag ci_bad=0
    expect_rc "$label execute" 0 "$RUN_RC" "$out"
    if [ "$RUN_RC" -ne 0 ]; then return; fi
    tag_sha=$(git -C "$FIXTURE" rev-list -n 1 v0.2.0)
    remote_main=$(git -C "$FIXTURE" ls-remote origin refs/heads/main | awk '{print $1; exit}')
    remote_tag=$(git --git-dir="$FIXTURE-origin.git" rev-parse 'refs/tags/v0.2.0^{}')
    if [ "$remote_main" = "$tag_sha" ] && [ "$remote_tag" = "$tag_sha" ]; then
        ok "$label local tag, origin/main and fixture origin tag all name $tag_sha"
    else
        bad "$label SHA mismatch: tag=$tag_sha origin/main=$remote_main origin tag=$remote_tag"
    fi
    if [ "$(wc -l < "$FIXTURE-gh-runs" | tr -d ' ')" -eq 2 ]; then
        ok "$label dispatched exactly two controlled workflow runs"
    else
        bad "$label did not produce exactly two controlled workflow runs"
    fi
    while IFS='|' read -r id workflow sha; do
        [ -n "${id:-}" ] || continue
        if [ "$sha" != "$tag_sha" ]; then
            bad "$label $workflow run $id graded $sha, not tagged $tag_sha"
            ci_bad=1
        fi
    done < "$FIXTURE-gh-runs"
    if [ "$ci_bad" -eq 0 ]; then
        ok "$label both workflow runs graded the exact tagged SHA"
    fi
    expect_grep "$label CI citation" "CI-GREEN on $tag_sha" "$out"
    expect_grep "$label final verdict" "release: PASS — v0.2.0 tagged at $tag_sha" "$out"
    expect_grep "$label release publication" "gh release create v0.2.0" "$FIXTURE-gh-calls"
    expect_grep "$label promoted notes" 'exercise the release driver' "$FIXTURE/CHANGELOG.md"
    if grep -q '^## \[Unreleased\] — ' "$FIXTURE/CHANGELOG.md" && \
       grep -q '^## \[0.2.0\] — ' "$FIXTURE/CHANGELOG.md"; then
        ok "$label promoted the section and re-opened canonical [Unreleased]"
    else
        bad "$label changelog promote/re-open shape is wrong"
    fi
}

SOURCE_STATE_BEFORE=$(git -C "$REPO_ROOT" status --porcelain)
SOURCE_TAGS_BEFORE=$(git -C "$REPO_ROOT" tag -l)

printf '%s\n' '== release-changelog-promote-selftest: candidate headings + CI on tagged SHA =='

printf '\n-- arm 1: candidate-heading dry-run is coherent and consumable\n'
make_fixture candidate-dry candidate
run_driver "$TMP/candidate-dry.out" match --dry-run --tag v0.2.0
expect_rc 'candidate dry-run' 1 "$RUN_RC" "$TMP/candidate-dry.out"
expect_not_grep 'candidate dry-run' 'release: DRY-RUN COMPLETE' "$TMP/candidate-dry.out"
expect_grep 'candidate dry-run' 'Unreleased — v0.3.1 candidate' "$TMP/candidate-dry.out"
if [ -z "$(git -C "$FIXTURE" status --porcelain)" ] && \
   [ "$(git -C "$FIXTURE" tag -l)" = v0.1.0 ]; then
    ok 'candidate dry-run created no commit or tag'
else
    bad 'candidate dry-run mutated its fixture'
fi

printf '\n-- arm 2: conventional-heading dry-run remains coherent\n'
make_fixture conventional-dry conventional
run_driver "$TMP/conventional-dry.out" match --dry-run --tag v0.2.0
expect_rc 'conventional dry-run' 1 "$RUN_RC" "$TMP/conventional-dry.out"
expect_not_grep 'conventional dry-run' 'release: DRY-RUN COMPLETE' "$TMP/conventional-dry.out"
expect_grep 'conventional dry-run' "changelog: promote '## [Unreleased]'" "$TMP/conventional-dry.out"

printf '\n-- arm 3: an unsupported heading never reports cut-ready dry-run PASS\n'
make_fixture malformed-dry malformed
run_driver "$TMP/malformed-dry.out" match --dry-run --tag v0.2.0
if [ "$RUN_RC" -eq 0 ]; then
    ok 'malformed dry-run unexpectedly exited 0; checking the required verdict suppression'
else
    ok "malformed dry-run refused with exit $RUN_RC"
fi
expect_not_grep 'malformed dry-run' 'release: DRY-RUN COMPLETE' "$TMP/malformed-dry.out"
expect_grep 'malformed dry-run' 'no promotable [Unreleased] heading' "$TMP/malformed-dry.out"
if [ "$(git -C "$FIXTURE" tag -l)" = v0.1.0 ]; then
    ok 'malformed dry-run created no tag'
else
    bad 'malformed dry-run changed the tag set'
fi

prepare_fixture() { # default execute promotes, then stops before CI/tag; push manually
    local label=$1 out=$2
    run_driver "$out" match --execute --tag v0.2.0
    expect_rc "$label prepare" 1 "$RUN_RC" "$out"
    expect_grep "$label prepare" 'changelog promotion is committed' "$out"
    if [ "$(git -C "$FIXTURE" tag -l)" = v0.1.0 ] && [ ! -f "$FIXTURE-gh-runs" ]; then
        ok "$label prepare created no tag and dispatched no CI"
    else
        bad "$label prepare created a tag or dispatched CI"
    fi
    git -C "$FIXTURE" push -q origin main
    run_driver "$out.dry" match --dry-run --no-changelog --tag v0.2.0
    expect_rc "$label prepared dry-run" 0 "$RUN_RC" "$out.dry"
    expect_grep "$label prepared dry-run" 'release: DRY-RUN COMPLETE' "$out.dry"
}

printf '\n-- arm 4: candidate-heading execute grades the exact tagged commit\n'
make_fixture candidate-execute candidate
prepare_fixture 'candidate' "$TMP/candidate-prepare.out"
run_driver "$TMP/candidate-execute.out" match --execute --no-changelog --tag v0.2.0
assert_successful_exact_sha_cut 'candidate execute' "$TMP/candidate-execute.out"

printf '\n-- arm 5: conventional-heading execute grades the exact tagged commit\n'
make_fixture conventional-execute conventional
prepare_fixture 'conventional' "$TMP/conventional-prepare.out"
run_driver "$TMP/conventional-execute.out" match --execute --no-changelog --tag v0.2.0
assert_successful_exact_sha_cut 'conventional execute' "$TMP/conventional-execute.out"

printf '\n-- arm 6: pre-promote CI evidence fails before a new tag exists\n'
make_fixture mismatch-execute conventional
prepare_fixture 'mismatch' "$TMP/mismatch-prepare.out"
LOCAL_TAGS_BEFORE=$(git -C "$FIXTURE" tag -l)
REMOTE_TAGS_BEFORE=$(git --git-dir="$FIXTURE-origin.git" tag -l)
run_driver "$TMP/mismatch-execute.out" pre-promote --execute --no-changelog --tag v0.2.0
if [ "$RUN_RC" -ne 0 ]; then
    ok "pre-promote CI execute refused with exit $RUN_RC"
else
    bad 'pre-promote CI execute unexpectedly exited 0'
fi
expect_grep 'pre-promote CI refusal' 'not on the intended' "$TMP/mismatch-execute.out"
LOCAL_TAGS_AFTER=$(git -C "$FIXTURE" tag -l)
REMOTE_TAGS_AFTER=$(git --git-dir="$FIXTURE-origin.git" tag -l)
if [ "$LOCAL_TAGS_AFTER" = "$LOCAL_TAGS_BEFORE" ] && \
   [ "$REMOTE_TAGS_AFTER" = "$REMOTE_TAGS_BEFORE" ]; then
    ok 'pre-promote CI refusal left local and remote tag lists unchanged'
else
    bad "pre-promote CI refusal moved tags: local before=[$LOCAL_TAGS_BEFORE] after=[$LOCAL_TAGS_AFTER]; remote before=[$REMOTE_TAGS_BEFORE] after=[$REMOTE_TAGS_AFTER]"
fi
expect_not_grep 'pre-promote CI refusal' 'gh release create' "$FIXTURE-gh-calls"

printf '\n-- arm 7: all fixture mutations stayed inside the disposable directory\n'
SOURCE_STATE_AFTER=$(git -C "$REPO_ROOT" status --porcelain)
SOURCE_TAGS_AFTER=$(git -C "$REPO_ROOT" tag -l)
if [ "$SOURCE_STATE_AFTER" = "$SOURCE_STATE_BEFORE" ]; then
    ok 'source checkout status is unchanged'
else
    bad 'source checkout status changed during the selftest'
fi
if [ "$SOURCE_TAGS_AFTER" = "$SOURCE_TAGS_BEFORE" ]; then
    ok 'source checkout tag list is unchanged'
else
    bad 'source checkout tag list changed during the selftest'
fi

printf '\n== release-changelog-promote-selftest: %s passed, %s failed ==\n' "$PASSES" "$FAILS"
if [ "$FAILS" -ne 0 ]; then
    echo 'RESULT: FAIL'
    exit 1
fi
echo 'RESULT: PASS'
exit 0
