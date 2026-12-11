# Traceability doctrine — tracing a claim in this repo

**The public trace contract.** Work in this repository is traceable through four
links: a board row id, the commits that landed it, the judge verdict recorded for
it, and a CI run over the resulting tree. This page names the artifacts and gives
the exact commands that walk the chain. It is the public counterpart of the
fleet-internal trace doctrine; nothing here requires fleet access — a clone of
`get-h3/h3`, `jq`, `git` and the `gh` CLI are enough.

Snapshot: **verified 2026-11-25** on `main` at `de4af57`. Every command below was
run on that tree and returns on any clone; re-run them rather than trusting this
page.

## 1. The artifacts

| Link | Artifact | Published |
|------|----------|-----------|
| Row | `.coding-hermes/board/tasks.jsonl` — one JSON object per task row | yes (git-tracked) |
| Lifecycle + verdicts | `.coding-hermes/board/events.jsonl` — lifecycle events where recorded, including `task_created`, `task_dispatched` and `task_completed` | yes (git-tracked) |
| Commits | `git log`; worker commit subjects end `Addresses <row-id>.` | yes |
| Judge verdict | recorded in the row's `task_completed` event (`judge_runs`, `judge`); raw run dirs under `.gitreins/history/<date>/<run-id>/` are judge-workspace-local and gitignored | verdict text yes, run dirs no |
| CI | GitHub Actions runs on `get-h3/h3` (`Deploy to GitHub Pages`, `H3 Cross-Language Round-Trip Verification`) | yes |

The board files are the canonical public record: a completed row's `commit_hash`
names the commit it closed at; where a `task_completed` event exists, it may
carry the judge verdict for that commit. Lifecycle events are not present per row.

On 2026-12-11, from the repository root, the following census measured 779 total
rows, 756 closed, 70 with a marker in the row, 77 with a marker on either
surface, 679 with neither, 291 with a completion event, 465 without, and 36
distinct event types. The explicit `.` selects this clone rather than the
script's host-local default:

```bash
python3 .coding-hermes/evidence/h3-docs-2026-12-09-10-23-45/census-markers.py .
```

```text
rows total: 779
closed(complete): 756
closed WITH a marker in the row record: 70
closed WITH a marker in the row record OR the closing commit: 77
closed with NEITHER surface: 679
closed rows with a task_completed event: 291
closed rows WITHOUT a task_completed event: 465
distinct event_type values: 36
  audit                361
  task_completed       339
  task_created         160
  task_updated         96
  None                 48
  tick                 41
```

### 1.1 The ch:trace marker

Added 2026-12-06 (row DOC-48). Rows closed from that adoption date onward
should carry a one-line trace marker, `ch:trace`, in the row's board record and
repeat it in the closing commit footer, stitching the four links into a single
greppable line. This is a forward-looking mandate, not a claim that all past
closures comply; earlier closures mostly do not. The 2026-12-11 census
(`python3 .coding-hermes/evidence/h3-docs-2026-12-09-10-23-45/census-markers.py .`)
found 779 rows, 756 closed, 70 marked in the row, 77 marked on either surface,
679 on neither, 291 with a completion event, 465 without, and 36 event types
(see the full output above). For a marked row, search its commit history:

```bash
git log --format=%B --grep='ch:trace row=DOC-46'   # every commit naming the row
```

The convention is real, not aspirational: 85 commits in this repo carried a
marker when this section was written. The form is one line with eleven fields
— `row`, `spec`, `wave`, `test`, `doc`, `prompt`, `evidence`, `witness`,
`verdict`, `commit`, `memory` — exactly as the commits carry them. Real
footer, commit `4bafee1` (files DOC-46 and DOC-47 from the docs-audit tick):

```
ch:trace row=DOC-46 spec=CONTRIBUTING.md#what-make-verify-does-not-cover wave=none:serial-docs-audit-tick test=none:doc-audit-no-test-arm doc=CONTRIBUTING.md prompt=.coding-hermes/evidence/h3-ops-2026-12-02-22-04-20/docs-audit-transcript.txt evidence=.coding-hermes/evidence/h3-ops-2026-12-02-22-04-20/docs-audit-transcript.txt witness=none:static-source-vs-doc-differential-captured-in-evidence-artifact verdict=none:open-finding commit=none:open memory=/docs-audit/h3-ops-2026-12-02-22-04-20
```

Field by field (values are the real ones from that footer):

| Field | Carries | In the real footer |
|-------|---------|--------------------|
| `row=` | board row id — the mandatory field | `DOC-46` |
| `spec=` | the spec/section the work implements (`path#anchor`) | `CONTRIBUTING.md#what-make-verify-does-not-cover` |
| `wave=` | dispatch-wave manifest step; serial work writes `none:<reason>` | `none:serial-docs-audit-tick` |
| `test=` | the test or gate that proves the change; `none:<reason>` when none exists | `none:doc-audit-no-test-arm` |
| `doc=` | the document the change landed in | `CONTRIBUTING.md` |
| `prompt=` | the brief or skill that produced the work (may be host-local) | the docs-audit skill path |
| `evidence=` | an artifact the author produced — a repo-relative path that must resolve in any clone | `.coding-hermes/evidence/h3-ops-2026-12-02-22-04-20/docs-audit-transcript.txt` |
| `witness=` | an out-of-band reading of the world (live endpoint, tag at origin); without one, `witness=none:<reason>` | `none:static-source-vs-doc-differential-captured-in-evidence-artifact` |
| `verdict=` | the judge verdict id, or `none:<reason>` while open | `none:open-finding` |
| `commit=` | the commit sha the verdict is bound to; `none:open` while unmerged | `none:open` |
| `memory=` | fleet memory key recording the run; `none:<reason>` when none was written | `/docs-audit/h3-ops-2026-12-02-22-04-20` |

Three rules of the contract:

1. **`evidence=` is an artifact, not a reference.** It is a repo-relative path
   to a file the author produced, one that resolves in any clone — the
   `4bafee1` footer's evidence transcript ships in this repo, so the link is
   checkable. It never names another row, verdict or marker: nothing closes by
   reference. No artifact produced? Write `evidence=none:<reason>`.
2. **Silence is not acceptable.** Every field is present in every marker; an
   inapplicable field says `none` explicitly instead of being dropped or left
   empty. A claim with no witness writes `witness=none:no-artifact-produced`
   (or a more specific `witness=none:<reason>`).
3. **For rows closed from 2026-12-06 onward, put one marker in the row and
   repeat it in the closing commit footer**, so a grep can find the trace.
   The 2026-12-11 census
   (`python3 .coding-hermes/evidence/h3-docs-2026-12-09-10-23-45/census-markers.py .`)
   found 779 rows, 756 closed, 70 marked in the row, 77 marked on either
   surface, 679 on neither, 291 with a completion event, 465 without, and 36
   event types (full output above); historical coverage is not universal.

A claimed verdict must stay bound: `verdict=<id>` pairs with `commit=<sha>`
for a commit reachable from the published tip. While a finding is open, the
honest shape is exactly the footer quoted above — `verdict=none:open-finding`
with `commit=none:open` — rather than a verdict citing nothing.

## 2. The chain, step by step

### 2.1 Row → commit

```bash
jq 'select(.id=="DOC-31") | {id, status, priority, commit_hash}' \
  .coding-hermes/board/tasks.jsonl
```

A `complete` row carries `commit_hash`: the commit the row closed at (for a wave,
the wave tip). To find the individual commits that name the row:

```bash
git log --oneline --grep='DOC-31' | head -5
```

Worker commits end their subject with `Addresses <row-id>.`; landing merges read
`merge: wt/<row-id> — ...`; board closeouts read `board: ...`.

### 2.2 Commit → what changed

```bash
git show --stat 8384041
```

### 2.3 Verdict

Judge verdicts are recorded in the event log, bound to the row's commit:

```bash
jq -c 'select(.event_type=="task_completed") | .detail | fromjson?
      | select(.commit_hash=="a1bcb71af39bce2421c73bba1985a2d2bbdb056e"
               and .judge_runs!=null and .judge_runs[0]=="c19cb2bf")
      | {worker_commit, judge_runs, judge, tick_number}' \
  .coding-hermes/board/events.jsonl
```

The `judge_runs` ids are run-directory ids: a judge run writes
`verdict.json`, `summary.md` and patch files under
`.gitreins/history/<date>/<run-id>/` **in its own workspace**. That directory is
gitignored runtime residue, not part of the published repo — what ships publicly
is the verdict line quoted in the event. If you operate the judge yourself
(GitReins), the run id matches your local history dir to the recorded verdict.

### 2.4 CI run

```bash
gh run list --commit a1bcb71af39bce2421c73bba1985a2d2bbdb056e --limit 5
# from outside a clone, add -R get-h3/h3
```

A trace ends at the run whatever its outcome — a red run is part of the record,
not a reason to stop. This repo keeps its own CI failures on the board (see
`INT-CI-38` in `tasks.jsonl`).

## 3. Worked example — DOC-31 end to end

Row `DOC-31` (P4): "DEPLOY.md 'Harness API keys' documents only the
`H3_API_KEY` env path; the config `identity:` block ... is documented only in
the sibling shim repo". Walked on 2026-11-25:

1. **Row** — `jq` (2.1) returns `status: complete`,
   `commit_hash: a1bcb71af39bce2421c73bba1985a2d2bbdb056e` (the
   2026-11-25 wave tip).
2. **Commits** — `git log --grep` finds the worker commit `8384041`
   (`DEPLOY.md`, +19/−3, subject ends `Addresses DOC-31.`), its landing merge
   `34f5c1a` (`merge: wt/DOC-31 — ...`), and the board closeout `2207872`.
3. **Verdict** — the row's `task_completed` event carries
   `judge_runs: ["c19cb2bf", "a9bb41b6"]`, `judge: "PASS (both runs)"`,
   `tick_number: 575`, bound to `a1bcb71...`.
4. **CI** — `gh run list --commit a1bcb71...` returns run `45581396930`
   ("Deploy to GitHub Pages", completed **failure** — the Pages deploy failed on
   this commit; tracked as board row `INT-CI-38`).

Every hop resolves on a public clone: the two board files, the commits, and the
Actions run.

## 4. What is deliberately not published

- **Judge run directories** (`.gitreins/history/`) — workspace-local; the
  verdict text is the published record.
- **Credentials** are withheld, but operator host paths are not: the git-tracked
  board and events contain them in row and event text. On 2026-12-11,
  `bash .coding-hermes/evidence/h3-docs-2026-12-09-10-23-45/census-host-paths.sh`
  reported 206 matching lines in `tasks.jsonl` and 70 in `events.jsonl`, plus
  zero on doctrine line 46 (276 total; exit 1). The script's fixed line 46 no
  longer points to the example marker, so that zero does not measure the marker.

## 5. Re-running the local gates

The checks that gate docs and board changes here are `make` targets, runnable in
any clone:

```bash
make verify        # composite: docs (verify-docs), specs (verify-specs), counts (verify-count), tags (verify-tags), json fences (verify-json-fences), board header (verify-board-header), QA target (verify-qa-target), tick chain (verify-tick-chain), commit message (verify-commit-msg), verdict census (verify-verdict-census)
make verify-docs   # docs checks only
```

A row that claims a docs fix closed green should re-verify under these targets
at the commit the row names.
