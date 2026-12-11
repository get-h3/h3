#!/bin/sh
# Board-header self-consistency guard (H3-GAP-099).
#
# The JSONL board is the fleet's record of what happened, and its header
# (.coding-hermes/board/board.jsonl, a ONE-LINE object) is what every reader
# believes without checking:
#
#   last_commit  — the commit the board says it currently reflects
#   ticks_total  — how many foreman ticks have run
#
# Measured 2026-09-21 (h3 tick #469): BOTH fields had gone stale and NOTHING
# caught it. Last commit of tick #468 (8b43bf9) did not run the documented
# post-push sync, so the header kept last_commit=5c1d5f4 (three commits / two
# ticks behind) — and #468's own event described the tree as though the sync
# had happened. The same drift class had already been repaired by hand twice
# (tick #459: ticks_idle; tick #463: cooldown_s, where a Tier-2 judge caught the
# foreman reading the STALE HEADER instead of config) — each repaired by a third
# party, never by a guard. A header that lies is worse than a missing one: it
# silently sources wrong values into whatever reads it next.
#
# This guard makes both classes catchable with the data already in the repo:
#
#   A. last_commit must name the board state the header was written against:
#      it must resolve to a commit reachable from HEAD, and HEAD's history
#      since it must contain NO board change the header does not reflect.
#
#      RELEASE-H3-016 (2026-12-11): the old bound — last_commit must be HEAD
#      or HEAD's parent — was a one-commit window this repo falls out of
#      routinely, because `gitreins task complete` stamps .gitreins/tasks.yaml
#      as its own commit right after a board close, and that commit does not
#      pass through the close hook. The rule is now STALENESS, not recency.
#      Board path set: exactly the three files the close hook itself treats as
#      board files — .coding-hermes/board/{board,events,tasks}.jsonl. A commit
#      after the pin is tolerated when it touches none of them; a
#      board-touching commit is tolerated when it carries its own header
#      re-pin (its committed board.jsonl names the commit's own parent — the
#      shape the close hook produces, since a commit cannot contain its own
#      hash). A board change with no re-pin behind it is the writer defect and
#      still fails here, naming how far it drifted. An A PASS through the
#      tolerated path says so explicitly ("behind HEAD only by non-board
#      commits ..."), so an operator can tell a fresh pin from a tolerated
#      one.
#
#      QA-H3-18 — the two provenance contexts of A. A FULL clone's history is
#      provenance: if the header's hash does not resolve there, the value is
#      bogus and A FAILs as before. A SHALLOW or grafted copy (git clone
#      --depth, a synced snapshot) carries only PART of the history, so an
#      unresolvable hash can mean "the object was never fetched" — the honest
#      verdict for that case is a DEGRADED UNVERIFIED (exit 0, with a
#      greppable PUBLIC-HEAD-VERIFY-UNVERIFIED line), never a silent PASS and
#      never the stale-board FAILED, while B/C/D still run. A resolvable value
#      is judged strictly in BOTH contexts: the RELEASE-H3-016 staleness rule,
#      or A fails.
#
#      QA-H3-21 — the same provenance absence with a DIFFERENT fingerprint, the
#      one the shallow probe cannot see. The bunker FROZEN sync builds its copy
#      as `git archive HEAD | tar -x` followed by `git init && git add -A &&
#      git commit`, so the copy reports is-shallow-repository=false and has NO
#      .git/shallow file — yet it carries exactly ONE synthetic root commit, so
#      the upstream header's hash is not in that history either and A
#      hard-FAILED on a copy whose board was otherwise self-consistent. Fewer
#      than two commits is a HISTORY-LESS copy (0 = a git init that never
#      committed, 1 = the synthetic init commit), not a full clone refuting the
#      value: A degrades to UNVERIFIED there too. A history of two or more
#      commits was taken to BE provenance — QA-H3-20 measured that proxy and
#      found it false for the copy that gains a second LOCAL commit — so the
#      bound is now ANCHORING, not the commit count (next paragraph). The
#      degrade still never swallows a real board defect: every measured
#      recurrence of the WRITER defect leaves a RESOLVABLE value, so it falls
#      through to the hard FAIL and the fleet alert below regardless.
#
#      QA-H3-20 — the THIRD shape, and the one that made the class recur. A
#      commit COUNT is a proxy a history-limited copy stops satisfying the
#      moment any work lands in it. The bunker FROZEN sync (sync_repo in
#      bunker-qa.sh) builds its copy with `git archive HEAD | tar -x` followed
#      by `git init && git add -A && git commit`, so it starts at exactly ONE
#      local commit and the QA-H3-21 degrade catches it; the copy then gains a
#      second LOCAL commit (a tick, a battery artifact, act's push simulation)
#      and A flips to the hard FAIL "does not resolve to a commit" — on a copy
#      that still carries no upstream history at all. Measured on this repo at
#      a board-consistent HEAD: `git archive HEAD | tar -x` + `git init &&
#      git add -A && git commit` -> rc=0 UNVERIFIED; the SAME copy with one
#      more local commit -> rc=1 with B/C/D all PASS, while a full clone of the
#      same HEAD verifies green.
#
#      The honest bound is therefore not the commit count but ANCHORING: a copy
#      can REFUTE an absent last_commit only if its history is anchored to an
#      upstream, which is observable locally as a ref under refs/remotes/*
#      (an upstream lineage was actually fetched). Without one the copy's
#      history is purely its own — the archive/init fresh-install lineage — and
#      an unresolvable value may name a commit from a lineage this copy never
#      had, whatever its local commit count is. So shallow/grafted, fewer than
#      two commits, OR an unanchored history (no refs/remotes/*) is
#      provenance-unavailable -> degrade. A RESOLVABLE value is still judged
#      strictly in EVERY context (the RELEASE-H3-016 staleness rule, else the
#      behind FAIL and its fleet alert), and that is the class every measured
#      recurrence of
#      the writer defect belongs to, so the degrade cannot hide a stale header.
#
#      PRECEDENCE (QA-H3-21, measured): the degraded verdict is taken ONLY when
#      no check failed. A provenance gap says nothing about B/C/D, so if one of
#      them FAILS for real the verdict stays FAILED and exits 1 — and the
#      PUBLIC-HEAD-VERIFY-FAIL fleet alert still fires (the degraded exit used
#      to jump over it, silently swallowing both the failure and the alert on
#      any shallow/history-less copy whose header trailed the event log).
#   B. ticks_total must equal the highest tick number the event log actually
#      records. If they disagree, the header is publishable fiction.
#   C. every tick in the most recent window must have at least one event. A tick
#      with no record is a hole in the board's own history — the same class the
#      DuckBrain tick-chain census catches on the memory side.
#   D. the committed header must equal the working-tree header, so an uncommitted
#      header edit can never be the thing a later reader trusts.
#
# Tick numbers are read from BOTH shapes the board uses: a top-level
# `tick_number` field, and the `tick` field inside the JSON-encoded `detail`
# string (the older shape). Reading only one shape reports the other as a hole —
# an independent audit did exactly that on 2026-09-21 and reported four phantom
# missing ticks (457/458/463/466, all present). The guard reads both.
#
# DF-H3-25 added the THIRD shape the board writes: a top-level numeric `tick`
# on the event object itself (the current writer — the task_complete /
# judge_verdict rows of tick #481 carry `"tick": 481` and a detail that holds no
# tick at all). Until it was read here, a tick whose ONLY record used that shape
# was invisible to this guard: the header could not be sized from it, and the
# closeout's writer (scripts/sync-board-header.sh) would have disagreed with the
# checker checking it. Both sides now run the same three-shape program, in the
# same precedence order (tick_number, then tick, then detail.tick) — a row's own
# top-level tick identity wins over a tick number merely mentioned inside its
# detail. Sets were compared before/after the change over the real 543-line log:
# identical (219 ticks), so this closed a future hole without moving today's
# verdict.
#
# WHAT THIS DOES NOT DO: it cannot verify that last_commit names the CORRECT
# pushed commit (only that no board change after it went un-pinned, and that
# the value resolves in adjudicable history) — a fresh-but-wrong hash still
# passes. It is a staleness and
# hole guard, not a provenance proof. Say so when reporting it (QA-H3-1: a guard
# must not read as broader than it is).
#
# FLEET ALERT (DF-H3-25): a public clone whose header is BEHIND is a
# fleet-level signal, not a local one — the writer regressed five times (#459,
# #463/#464, #480/#481) while this guard caught every occurrence. When the
# behind class fires, the guard prints a loud, greppable line:
#
#   PUBLIC-HEAD-VERIFY-FAIL: board header is BEHIND the board it describes ...
#
# QA-H3-18 adds the degraded sibling for the missing-provenance class (a
# shallow/synced copy that lacks the header's commit object but is otherwise
# self-consistent):
#
#   PUBLIC-HEAD-VERIFY-UNVERIFIED: last_commit provenance unavailable ...
#
# Alert recipe — no external infrastructure, just the exit code and the line:
#
#   git clone --depth 1 https://github.com/get-h3/h3 /tmp/h3-public-check &&
#   cd /tmp/h3-public-check &&
#   if ! make verify > /tmp/h3-verify.log 2>&1; then
#       grep -F 'PUBLIC-HEAD-VERIFY-FAIL' /tmp/h3-verify.log && <page/alert>; fi
#
# On a shallow copy the header's commit object may be absent BECAUSE the copy
# is shallow (an unfetched ancestor), not because the board is stale — the
# guard then emits the UNVERIFIED line above and exits 0 (make verify stays
# green on an otherwise self-consistent copy, without claiming verification).
# On a FULL clone an unresolvable hash is a bogus value, not an unfetched
# ancestor: provenance is available and refutes the header, so the case is a
# real FAILED with the same FAIL lines it always had.
#
# (Or, on the tip of the working repo, before any clone:)
#   sh scripts/check-board-header-consistency.sh | grep -F 'PUBLIC-HEAD-VERIFY-FAIL'
#
# The line is printed ONLY for the behind class (A: stale last_commit;
# B: ticks_total behind the event log). It is deliberately not printed for C (a
# tick with no event) or D (an uncommitted header) — those are real failures
# with their own remedies, and an alert that fires on everything is an alert
# nobody reads. The remedy it names is the documented closeout step:
# `make board-close` before the board commit.
#
# EXIT CODES (sibling-guard convention):
#   0 = VERIFIED, or UNVERIFIED when the checks cannot run at all: an
#       unreadable board/header, a tree with no git history (QA-H3-17: a
#       tar/archive install is a degrade, not a FAILED verdict), or a
#       shallow/grafted copy where last_commit's object is absent (QA-H3-18:
#       provenance unavailable is a degrade, not a stale-board FAILED), or a
#       history-less copy carrying fewer than two commits (QA-H3-21: the
#       git-init single-root-commit shape — provenance unavailable again), or a
#       copy with an UNANCHORED history — no ref under refs/remotes/*, i.e. the
#       purely local lineage an archive+init fresh-install copy has however many
#       local commits it has since gained (QA-H3-20).
#       UNVERIFIED is taken only when NO check failed (QA-H3-21): a real
#       B/C/D failure outranks the degrade and exits 1.
#   1 = FAILED — one or more of A/B/C/D above, including an unresolvable
#       last_commit in a copy that DOES carry adjudicable history: two or more
#       commits AND an upstream anchor (refs/remotes/*)
#
# Output is grep-friendly: one fact per line, ending with the verdict line
#   VERDICT: VERIFIED | UNVERIFIED (<reason>) | FAILED (<reasons>)
#
# Env overrides (all optional, defaults shown):
#   H3_BOARD_HEADER_DIR=.coding-hermes/board     (relative to the repo root)
#   H3_BOARD_HEADER_INPUT=                       (read the header from this file
#                                                 instead of the working tree —
#                                                 used by the selftest and by
#                                                 callers that check a snapshot)
#   H3_BOARD_HEADER_SKIP=                        (comma-separated checks to skip
#                                                 by letter, e.g. "A" — a skip is
#                                                 always REPORTED, never silent)
#   H3_BOARD_HEADER_RECENT=12                    (width of the recent-tick window)
#
# Dependencies: POSIX sh, jq, git. jq or git missing degrades to UNVERIFIED.
# READ ONLY: this guard never writes to the board, git, or DuckBrain.

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
# H3_BOARD_HEADER_ROOT points the guard at ANOTHER repo whose git state and
# board are checked (the sibling repos carry boards too, and the selftest needs
# an isolated one). Defaults to this script's own repo.
ROOT=${H3_BOARD_HEADER_ROOT:-$ROOT}
[ -d "$ROOT" ] || { echo "check-board-header-consistency: UNVERIFIED — H3_BOARD_HEADER_ROOT is not a directory: $ROOT"; echo "VERDICT: UNVERIFIED (H3_BOARD_HEADER_ROOT is not a directory: $ROOT)"; exit 0; }

BOARD_REL=${H3_BOARD_HEADER_DIR:-.coding-hermes/board}
case $BOARD_REL in
    /*) BOARD_DIR=$BOARD_REL ;;
    *)  BOARD_DIR=$ROOT/$BOARD_REL ;;
esac
# D (committed==worktree) only applies to a board that lives inside the repo.
case $BOARD_DIR in
    "$ROOT"/*) BOARD_IN_REPO=1 ;;
    *)         BOARD_IN_REPO=0 ;;
esac
BOARD=$BOARD_DIR/board.jsonl
EVENTS=$BOARD_DIR/events.jsonl
HEADER_INPUT=${H3_BOARD_HEADER_INPUT:-}
SKIP=${H3_BOARD_HEADER_SKIP:-}
RECENT=${H3_BOARD_HEADER_RECENT:-12}

NAME=check-board-header-consistency

# RELEASE-H3-016: the BOARD path set for check A's staleness rule — exactly the
# three files the close hook itself treats as board files
# (scripts/pre-commit-board-close.sh). A commit touching any of them after the
# header's pin must carry its own header re-pin, or the header is stale.
H3_BOARD_PATH_RE='^\.coding-hermes/board/(board|events|tasks)\.jsonl$'

# UNVERIFIED is a first-class outcome, not a pass (QA-H3-1): it prints why and
# exits 0 so `make verify` stays runnable on a bare clone without jq/git state.
unverified() {
    echo "$NAME: UNVERIFIED — $1"
    echo "VERDICT: UNVERIFIED ($1)"
    exit 0
}

skipped() {
    case ",$SKIP," in *",$1,"*) return 0 ;; *) return 1 ;; esac
}

case $RECENT in
    '' | *[!0-9]*) unverified "H3_BOARD_HEADER_RECENT is not a non-negative integer: '$RECENT'" ;;
esac

command -v jq >/dev/null 2>&1 || unverified "jq not found on PATH — cannot read the board header"
command -v git >/dev/null 2>&1 || unverified "git not found on PATH — cannot resolve commits"

# QA-H3-17: a tar/archive install (or any extraction without .git) carries the
# board but no commit history. Check A would then FAIL on "last_commit does not
# resolve" and D's committed-header probe would silently report a misleading
# "not committed at HEAD" — missing history is not a defect of the board, and
# hard-failing on it turned every fresh-install-shaped battery cell red
# (bunker 9252c745, 2026-09-21). Degrade to UNVERIFIED with exit 0, matching
# the documented contract (exit 0 = VERIFIED or "cannot check"); this fires
# regardless of SKIP=A because D reads git state too — a skip is never a pass.
if ! git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    unverified "no git history in $ROOT (tar/archive or history-less extraction) — checks A/D need commits; run the header sync after the first real clone"
fi

# QA-H3-18: record the PROVENANCE CONTEXT. A shallow or grafted copy (git
# clone --depth, a synced snapshot with grafted history) carries only part of
# the history, so an unresolvable last_commit there can mean "the object was
# never fetched" — not "the value is bogus". A full clone's history IS the
# provenance, so the same unresolvable value there stays a real defect.
H3_GIT_DIR=$(git -C "$ROOT" rev-parse --absolute-git-dir 2>/dev/null) ||
    H3_GIT_DIR=$(git -C "$ROOT" rev-parse --git-dir 2>/dev/null) || H3_GIT_DIR=
case $H3_GIT_DIR in
    /*) : ;;
    ?*) H3_GIT_DIR=$ROOT/$H3_GIT_DIR ;;
esac
# QA-H3-20: the provenance shapes are decided below (shallow/grafted,
# history-less, unanchored); default the adjudication flags first so check A can
# always read them under `set -u`.
UNANCHORED=0
H3_LOCAL_COMMITS=
if git -C "$ROOT" rev-parse --is-shallow-repository 2>/dev/null | grep -q '^true' ||
    { [ -n "$H3_GIT_DIR" ] && [ -f "$H3_GIT_DIR/shallow" ]; }; then
    SHALLOW=1
    SINGLE_ROOT=0
    UNANCHORED=0
    H3_HEAD_COMMITS=
    H3_LOCAL_COMMITS=
    A_UNVERIFIED_CTX='shallow/grafted copy'
    echo "$NAME: git context — shallow/grafted copy: history is partial, so last_commit provenance may be unavailable (an unresolvable value may name an unfetched ancestor)"
else
    SHALLOW=0
    # QA-H3-21: the OTHER history-less shape, which the shallow probe above
    # cannot see. The bunker FROZEN sync builds its copy with
    # `git archive HEAD | tar -x` and then `git init && git add -A && git
    # commit`, so is-shallow-repository is false and no .git/shallow file
    # exists — but the copy carries exactly ONE synthetic root commit, and the
    # header's upstream commit is not in that history at all. Fewer than two
    # commits is a history-less copy, not provenance: 1 = the synthetic init
    # commit, 0 = a git init that never committed (an unborn HEAD, where no
    # hash can resolve either). Two or more commits is real history, so an
    # unresolvable last_commit there stays the hard FAIL.
    if git -C "$ROOT" rev-parse --verify --quiet HEAD >/dev/null 2>&1; then
        H3_HEAD_COMMITS=$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null) || H3_HEAD_COMMITS=
    else
        H3_HEAD_COMMITS=0
    fi
    case ${H3_HEAD_COMMITS:-} in
        0)
            SINGLE_ROOT=1
            UNANCHORED=0
            A_UNVERIFIED_CTX='history-less copy with no commits'
            echo "$NAME: git context — history-less copy: this repo has NO commits at all (a git init that never committed), so last_commit provenance is unavailable"
            ;;
        1)
            SINGLE_ROOT=1
            UNANCHORED=0
            A_UNVERIFIED_CTX='history-less single-commit copy'
            echo "$NAME: git context — history-less copy: HEAD is a single synthetic root commit (the git-init shape a FROZEN sync produces with 'git archive HEAD | tar -x' + 'git init && git add -A && git commit'), so last_commit provenance may be unavailable (an unresolvable value may name an upstream commit this copy never had)"
            ;;
        *)
            # QA-H3-20: two or more commits, not shallow — but that is only
            # adjudicable history if the copy is ANCHORED to an upstream. An
            # archive+init copy starts at one commit and gains purely LOCAL ones
            # (a tick, a battery artifact, act's push simulation), which is
            # exactly the copy that used to flip from UNVERIFIED to a hard FAIL
            # here. Observable anchor: a ref under refs/remotes/* (something was
            # actually fetched). With none, the copy's history is entirely its
            # own and cannot refute an absent value.
            SINGLE_ROOT=0
            H3_LOCAL_COMMITS=$H3_HEAD_COMMITS
            H3_HEAD_COMMITS=
            H3_UPSTREAM_REF=$(git -C "$ROOT" for-each-ref --format='%(refname)' refs/remotes 2>/dev/null | head -n 1 || true)
            if [ -z "$H3_UPSTREAM_REF" ]; then
                UNANCHORED=1
                A_UNVERIFIED_CTX='unanchored-history copy (no refs/remotes/*)'
                echo "$NAME: git context — UNANCHORED history: HEAD carries $H3_LOCAL_COMMITS purely local commit(s) and this copy has NO ref under refs/remotes/* (no upstream lineage was ever fetched — the archive+git-init fresh-install shape, which gains local commits as soon as any work lands in the copy), so last_commit provenance may be unavailable (an unresolvable value may name a commit from a lineage this copy never had)"
            else
                UNANCHORED=0
                A_UNVERIFIED_CTX=''
            fi
            ;;
    esac
fi

# ---- 1. read the header -----------------------------------------------------
if [ -n "$HEADER_INPUT" ]; then
    [ -f "$HEADER_INPUT" ] || unverified "header input is missing: $HEADER_INPUT"
    [ -r "$HEADER_INPUT" ] || unverified "header input is not readable: $HEADER_INPUT"
    HEADER=$(head -n 1 -- "$HEADER_INPUT")
    HEADER_SOURCE="file:$HEADER_INPUT"
else
    [ -f "$BOARD" ] || unverified "board header is missing: $BOARD"
    [ -r "$BOARD" ] || unverified "board header is not readable: $BOARD"
    HEADER=$(head -n 1 -- "$BOARD")
    HEADER_SOURCE="$BOARD_REL/board.jsonl line 1"
fi

printf '%s' "$HEADER" | jq -e 'type == "object"' >/dev/null 2>&1 ||
    unverified "board header line 1 is not a JSON object (source: $HEADER_SOURCE)"

TICKS_TOTAL=$(printf '%s' "$HEADER" | jq -r 'if (.ticks_total|type) == "number" then .ticks_total else empty end')
TICKS_IDLE=$(printf '%s' "$HEADER" | jq -r 'if (.ticks_idle|type) == "number" then .ticks_idle else empty end')
LAST_COMMIT=$(printf '%s' "$HEADER" | jq -r 'if (.last_commit|type) == "string" then .last_commit else empty end')

[ -n "$TICKS_TOTAL" ] || unverified "board header carries no numeric ticks_total (source: $HEADER_SOURCE)"
[ -n "$TICKS_IDLE" ] || unverified "board header carries no numeric ticks_idle (source: $HEADER_SOURCE)"
[ -n "$LAST_COMMIT" ] || unverified "board header carries no string last_commit (source: $HEADER_SOURCE)"

echo "$NAME: board=$BOARD_REL header=$HEADER_SOURCE ticks_total=$TICKS_TOTAL ticks_idle=$TICKS_IDLE last_commit=$LAST_COMMIT"

if [ -n "$SKIP" ]; then
    echo "$NAME: SKIP REQUESTED — checks '$SKIP' are NOT evaluated in this run (a skipped check is never a pass)"
fi

FAIL=0
BEHIND=0
# QA-H3-18: check A found the header's last_commit unresolvable in a
# shallow/grafted copy — provenance unavailable, degraded but not failed.
A_UNVERIFIED=0
fail() {
    FAIL=1
    echo "$NAME: FAIL — $1"
}
# The behind class (DF-H3-25): last_commit stale, or ticks_total trailing the
# event log. These two are what the write-back exists to prevent, so they raise
# the fleet-level line below.
fail_behind() {
    BEHIND=1
    fail "$1"
}

# ---- 2. A: last_commit is the commit the header is being written against -----
if skipped A; then
    echo "$NAME: A SKIPPED (last_commit freshness)"
elif [ -z "$LAST_COMMIT" ]; then
    fail "A: header carries no last_commit"
else
    if ! git -C "$ROOT" rev-parse --verify --quiet "${LAST_COMMIT}^{commit}" >/dev/null 2>&1; then
        if [ "$SHALLOW" -eq 1 ]; then
            # QA-H3-18: this copy carries only part of the history, so the
            # object may simply not have been fetched. Not proven, not failed:
            # degraded UNVERIFIED, with the reason on the final verdict.
            A_UNVERIFIED=1
            echo "$NAME: A UNVERIFIED — last_commit '$LAST_COMMIT' does not resolve in this shallow/grafted copy (the object was likely never fetched); freshness NOT verified"
        elif [ "$SINGLE_ROOT" -eq 1 ]; then
            # QA-H3-21: NOT shallow, but history-less — the git-init
            # single-root-commit (or zero-commit) copy. The header's upstream
            # commit is not in this history, so the value cannot resolve here
            # for the same reason it cannot in a shallow copy: provenance is
            # unavailable. Same degrade, its own reason.
            A_UNVERIFIED=1
            echo "$NAME: A UNVERIFIED — last_commit '$LAST_COMMIT' does not resolve in this history-less copy (HEAD carries ${H3_HEAD_COMMITS:-0} commit(s), so the header's upstream commit is not in this history); freshness NOT verified"
        elif [ "$UNANCHORED" -eq 1 ]; then
            # QA-H3-20: NOT shallow and NOT single-root — the copy has two or
            # more commits, but every one of them is LOCAL: this copy has no
            # ref under refs/remotes/*, so no upstream lineage was ever fetched
            # and its history is purely its own. The header names a commit from
            # the lineage the archive was taken from, which this copy never
            # carried, so the absence refutes nothing. Measured shape: the
            # archive+init sync copy AFTER any work lands in it (a tick, a
            # battery artifact) — before this bound it hard-FAILed here with
            # B/C/D all green.
            A_UNVERIFIED=1
            echo "$NAME: A UNVERIFIED — last_commit '$LAST_COMMIT' does not resolve and this copy's history is UNANCHORED (no ref under refs/remotes/*, HEAD carries ${H3_LOCAL_COMMITS:-0} purely local commit(s)), so the value cannot be refuted here (the archive+git-init fresh-install shape); freshness NOT verified"
        else
            fail "A: last_commit '$LAST_COMMIT' does not resolve to a commit in this repo"
        fi
    elif ! git -C "$ROOT" merge-base --is-ancestor "$LAST_COMMIT" HEAD 2>/dev/null; then
        fail "A: last_commit '$LAST_COMMIT' is not an ancestor of HEAD (it names a commit this branch does not contain)"
    else
        H_HEAD=$(git -C "$ROOT" rev-parse HEAD)
        V_FULL=$(git -C "$ROOT" rev-parse "$LAST_COMMIT^{commit}")
        if [ "$V_FULL" = "$H_HEAD" ]; then
            echo "$NAME: A PASS — last_commit $LAST_COMMIT is HEAD ($(git -C "$ROOT" log -1 --format=%h -s))"
        else
            # RELEASE-H3-016: A measures STALENESS, not a one-commit window.
            # Walk every commit between the pin and HEAD. A commit that touches
            # no board path (H3_BOARD_PATH_RE — the three files the close hook
            # itself treats as board files) cannot stale the header; this is
            # the routine shape of a `gitreins task complete` stamp commit,
            # which does not pass through the close hook. A board-touching
            # commit is tolerated only when it carries its own header re-pin —
            # its committed board.jsonl must name the commit's own parent,
            # which is exactly the shape the close hook produces (a commit
            # cannot contain its own hash, so the sync pins the parent it was
            # staged against). Any board change NOT accompanied by a re-pin is
            # the writer defect and keeps the existing behind FAIL + fleet
            # alert, verbatim — the alert recipe greps PUBLIC-HEAD-VERIFY-FAIL.
            SINCE=$(git -C "$ROOT" rev-list --count "$V_FULL..HEAD" 2>/dev/null || echo '?')
            A_STALE=0
            A_REPIN=
            A_LAST_BOARD=
            for A_C in $(git -C "$ROOT" rev-list "$V_FULL..HEAD" 2>/dev/null); do
                if git -C "$ROOT" diff-tree -m -r --no-commit-id --name-only "$A_C" 2>/dev/null |
                        grep -Eq "$H3_BOARD_PATH_RE"; then
                    A_LAST_BOARD=$A_C
                    A_C_PIN=$(git -C "$ROOT" show "$A_C:.coding-hermes/board/board.jsonl" 2>/dev/null |
                        jq -r 'if (.last_commit|type) == "string" then .last_commit else empty end' 2>/dev/null || true)
                    A_C_PIN_OK=''
                    if [ -n "$A_C_PIN" ]; then
                        A_C_PIN_OK=$(git -C "$ROOT" rev-parse --verify --quiet "${A_C_PIN}^{commit}" 2>/dev/null || true)
                    fi
                    A_C_PARENT=$(git -C "$ROOT" rev-parse --verify --quiet "${A_C}^" 2>/dev/null || true)
                    if [ -n "$A_C_PIN_OK" ] && [ "$A_C_PIN_OK" = "$A_C_PARENT" ]; then
                        A_REPIN=$A_C
                    else
                        A_STALE=1
                        break
                    fi
                fi
            done
            if [ "$A_STALE" -eq 1 ]; then
                fail_behind "A: last_commit '$LAST_COMMIT' is neither HEAD nor HEAD's parent — it is $SINCE commit(s) behind the board it claims to describe; the header write-back did not run in the board-writing closeout (run 'make board-close' before the board commit; the writer is scripts/sync-board-header.sh)"
            elif [ -n "$A_REPIN" ]; then
                echo "$NAME: A PASS — last_commit $LAST_COMMIT is behind HEAD only by non-board commits and self-re-pinning board commits ($SINCE commit(s) since; last board change: $(git -C "$ROOT" log -1 --format=%h -s "$A_LAST_BOARD"), which re-pinned the header to its own parent)"
            else
                echo "$NAME: A PASS — last_commit $LAST_COMMIT is behind HEAD only by non-board commits ($SINCE since; no board file changed in between)"
            fi
        fi
    fi
fi

# ---- 3. B + C: tick coverage from the event log ------------------------------
# Tick number shapes, in PRECEDENCE order: top-level numeric .tick_number, then
# top-level numeric .tick (the current writer), then numeric .tick inside the
# JSON-encoded detail string (the older shape). Reading one shape only is what
# produced a phantom-hole audit on 2026-09-21, and reading two is what made the
# current writer's top-level `tick` invisible until DF-H3-25. scripts/
# sync-board-header.sh runs this program VERBATIM: the writer must not be free
# to disagree with the checker that checks it.
if [ ! -r "$EVENTS" ]; then
    echo "$NAME: B/C SKIPPED — event log unreadable ($EVENTS)"
else
    TICK_TMP=$(mktemp "${TMPDIR:-/tmp}/h3-board-header.XXXXXX")
    trap 'rm -f "$TICK_TMP"' EXIT HUP INT TERM
    jq -r '
        if (.tick_number|type) == "number" then .tick_number|tostring
        elif (.tick|type) == "number" then .tick|tostring
        elif (.detail|type) == "string" then ((try (.detail|fromjson) catch null) | if (.tick|type) == "number" then .tick|tostring else empty end)
        else empty end
    ' "$EVENTS" 2>/dev/null | sort -n -u > "$TICK_TMP" || true

    MAX_TICK=$(tail -n 1 "$TICK_TMP" 2>/dev/null || echo '')
    COUNT_TICK=$(wc -l < "$TICK_TMP" | tr -d ' ')
    echo "$NAME: event-ticks recorded=$COUNT_TICK max=$MAX_TICK (shapes: tick_number + tick + detail.tick)"

    if [ -z "$MAX_TICK" ]; then
        echo "$NAME: B/C SKIPPED — no tick number found in $BOARD_REL/events.jsonl"
    else
        if [ "$TICKS_TOTAL" -lt "$MAX_TICK" ]; then
            fail_behind "B: ticks_total $TICKS_TOTAL is BEHIND the event log (highest recorded tick is $MAX_TICK) — the header is understating the board; run 'make board-close' before the board commit"
        elif [ "$TICKS_TOTAL" -gt "$MAX_TICK" ]; then
            echo "$NAME: B PASS — ticks_total $TICKS_TOTAL names the tick in flight (highest recorded tick $MAX_TICK; the header counts the running tick, whose event may not be written yet)"
        else
            echo "$NAME: B PASS — ticks_total $TICKS_TOTAL == highest recorded tick in the event log"
        fi

        if [ "$RECENT" -gt 0 ] && [ "$TICKS_TOTAL" -ge "$RECENT" ]; then
            WINDOW_START=$((TICKS_TOTAL - RECENT + 1))
            MISSING=$(seq "$WINDOW_START" "$TICKS_TOTAL" | while read -r n; do
                grep -qx "$n" "$TICK_TMP" || printf '%s\n' "$n"
            done | tr '\n' ' ' | sed 's/ $//')
            if [ -n "$MISSING" ]; then
                fail "C: tick(s) with NO event recorded in $BOARD_REL/events.jsonl: $MISSING (window $WINDOW_START..$TICKS_TOTAL)"
            else
                echo "$NAME: C PASS — every tick $WINDOW_START..$TICKS_TOTAL has at least one event"
            fi
        else
            echo "$NAME: C PASS — recent window not applicable (recent=$RECENT, ticks_total=$TICKS_TOTAL)"
        fi
    fi
fi

# ---- 4. D: the committed header equals the working-tree header ---------------
if [ -z "$HEADER_INPUT" ] && [ "$BOARD_IN_REPO" -eq 1 ] && [ -f "$BOARD" ]; then
    if git -C "$ROOT" cat-file -e "HEAD:$BOARD_REL/board.jsonl" 2>/dev/null; then
        COMMITTED=$(git -C "$ROOT" show "HEAD:$BOARD_REL/board.jsonl" | head -n 1)
        if [ "$COMMITTED" = "$HEADER" ]; then
            echo "$NAME: D PASS — the working-tree header equals the committed header at HEAD"
        else
            fail "D: the working-tree header differs from HEAD:$BOARD_REL/board.jsonl — an uncommitted header edit is live (commit it; a reader must never trust a value only one worktree has)"
        fi
    else
        echo "$NAME: D PASS — board header is not committed at HEAD (nothing to compare)"
    fi
elif [ -z "$HEADER_INPUT" ]; then
    echo "$NAME: D SKIPPED — board dir is outside the repo ($BOARD_DIR); no committed header to compare"
fi

# ---- 5. verdict -------------------------------------------------------------
if [ "$FAIL" -eq 0 ] && [ "$A_UNVERIFIED" -eq 0 ]; then
    echo "$NAME: PASS — header self-consistent (A freshness, B total, C tick coverage, D committed==worktree)"
    echo "VERDICT: VERIFIED (ticks_total=$TICKS_TOTAL last_commit=$LAST_COMMIT; scope: staleness + holes only — NOT provenance of the named commit)"
    exit 0
fi

# QA-H3-18/QA-H3-20/QA-H3-21: nothing failed, but check A could not verify
# freshness because this copy does not carry the header's commit object —
# shallow/grafted (QA-H3-18), history-less with fewer than two commits
# (QA-H3-21), or unanchored: two or more commits, all of them local, with no ref
# under refs/remotes/* (QA-H3-20 — the archive+git-init copy after any work has
# landed in it). Degraded,
# never a pass: the greppable line tells fleet tooling that provenance was
# unavailable, and the verdict says UNVERIFIED rather than VERIFIED — make
# verify stays usable on the copy without claiming a verification it did not
# perform. The reason text names which of the two contexts applied.
# PRECEDENCE (QA-H3-21, measured): this exit is taken ONLY when FAIL=0. A
# provenance gap says nothing about B/C/D, so when one of them failed for real
# the run falls through to the BEHIND alert and the FAILED verdict below — a
# degraded A must never swallow a real board defect, nor the fleet line that
# defect raises.
if [ "$A_UNVERIFIED" -eq 1 ] && [ "$FAIL" -eq 0 ]; then
    echo "PUBLIC-HEAD-VERIFY-UNVERIFIED: last_commit provenance unavailable (last_commit=$LAST_COMMIT does not resolve in this $A_UNVERIFIED_CTX) — board consistency checks that ran: PASS; commit freshness NOT verified here (fetch history or verify on a full clone). Alert recipe: see the FLEET ALERT block in the header comment of make verify's board-header guard."
    echo "VERDICT: UNVERIFIED (last_commit provenance unavailable: '$LAST_COMMIT' does not resolve in this $A_UNVERIFIED_CTX — B/C/D consistency held; run a full clone to verify freshness)"
    exit 0
fi

# The fleet-level line (DF-H3-25): only for the behind class, only when the
# header is behind the board it describes. Greppable on purpose — the alert
# recipe is in the header comment of this file. A clone whose public HEAD fails
# this is a writer regression, not a reader problem: the remedy is the
# closeout's unconditional write-back, `make board-close`, before the board
# commit.
if [ "$BEHIND" -eq 1 ]; then
    echo "PUBLIC-HEAD-VERIFY-FAIL: board header is BEHIND the board it describes (last_commit=$LAST_COMMIT ticks_total=$TICKS_TOTAL) — a fresh public clone of this repo FAILS make verify; the board-writing tick's closeout skipped 'make board-close' (scripts/sync-board-header.sh) before the board commit. Alert recipe: see the FLEET ALERT block in the header comment of make verify's board-header guard."
fi

echo "VERDICT: FAILED (board header and board state disagree — see the FAIL lines above)"
exit 1
