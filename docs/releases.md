# H3 Release Guide — Pinning and Verifying a Tagged Release

The umbrella repo (`get-h3/h3`) holds the specs, the cross-repo task board and
the docs guards. Its release tags are the anchors a consumer pins to: a tag names
one verified commit, so a fresh install has a fixed starting point and a
regression can be bisected with `git bisect` between two tags.

## Tag convention

- **Form:** `vX.Y.Z` (semver) — `v0.1.0`, `v0.2.0`, …
- **Kind:** annotated (`git tag -a`), so the release note travels with the tag.
- **Where:** cut on `main`, at a commit where `make verify` exits 0.
- **When:** at each docs-shipped milestone. A pushed tag is never moved — a
  mistake is a new tag, not a moved one.
- **Not the protocol version:** the changelog entry `[1.0.0] — 2026-07-19` is the
  protocol v1.0.0 record (`get-h3/protocol`); it is not an umbrella tag.

## Tags

| Tag | Date | Notes |
|-----|------|-------|
| `v0.1.0` | 2026-09-18 | First tagged release of the umbrella repo — spec hub, 46-test battery era |
| `v0.2.0` | 2026-09-20 | Second tagged release — release driver + docs guards era |
| `v0.3.0` | 2026-09-29 | Third tagged release — tick-chain census + board-guard hardening era |

List them from any clone with `git ls-remote --tags origin`.

## Pin and verify a release

```bash
git clone https://github.com/get-h3/h3 && cd h3
git checkout v0.1.0
make verify
```

Expected result: every guard prints PASS, the run ends with
`make verify: ALL PASS — umbrella repo is self-consistent`, and the exit code is
0 (`echo $?` → `0`) — on a bare clone of the tag: no venv, no network, no siblings.

## Verification targets — command and proof boundary

`make verify` is the docs/repo-consistency composite; it is not the whole
verification surface. A release operator needs to distinguish three proof
classes — docs/repo checks, DuckBrain verification (read-only over HTTP), and
cross-language code execution — plus the orchestration, write-side and
release-driver targets around them. The complete surface, per the current
`Makefile`:

**Docs/repo-consistency checks** (static — no SDK code is executed; the tool
baseline is `make`, `git`, `awk`, `jq`, `curl`, `python3`, POSIX
shell/coreutils and a usable temporary directory — no SDK toolchains, venv or
outbound network. When the DuckBrain substrate is absent, the census guards
report a disclosed SKIP/UNVERIFIED naming what was not proven, never a silent
pass):

| Target | Proves | Does not prove |
|--------|--------|----------------|
| `verify-docs` | every relative `.md` link in `README.md` and `specs/_index.md` resolves to a file in the repo | that linked files' content is correct |
| `verify-specs` | every spec file under `specs/` is listed in `specs/_index.md`, and every listed spec exists | that spec prose matches implementation |
| `verify-count` | the compliance-test count (48) in `scripts/test-count.txt` agrees with the sibling battery and the per-region lists in specs 05/09/25; no current-state doc quotes a retired count | that any listed test passes |
| `verify-tags` | the `## Tags` table in this file names exactly the tag set git reports — `git ls-remote --tags origin`, degrading to `git tag -l` when origin is unreachable (the verdict then reads `PASS (local degrade)`); a pushed tag missing from the table, or a table row naming a tag git does not have, fails. Negative proof: `sh scripts/check-tags-table.sh --selftest` | that a listed Release object exists (RELEASE-H3-002 is checked by the driver, not here) |
| `verify-json-fences` | every JSON fenced block in the tracked markdown parses, and an abbreviated payload says so on the failing line | that payloads are semantically correct |
| `verify-qa-target` | the QA target is a real checkout of THIS repo — zero cells is UNVERIFIED, never a pass | that QA cells exist or passed |
| `verify-release-changelog-promote-selftest` | runs the release driver against disposable local clones and a stubbed `gh`; checks candidate and conventional promotion, exact-SHA CI, and mismatch refusal | real hosted CI, publication, or release authorization |
| `verify-commit-msg` | the HEAD commit message carries no workflow-skip directive | that earlier commits are clean |

**DuckBrain verification** (read-only over HTTP; UNVERIFIED when their substrate
is absent — never silent green):

| Target | Proves | Does not prove |
|--------|--------|----------------|
| `verify-tick-chain` | the DuckBrain tick-key census (H3-GAP-098): the bare `/tick/<N>` chain is complete from 418 to the board's `ticks_total - 1`, and no unknown-shaped tick key exists — the #459 backfill twins 452/453 are allowlisted, the pre-#418 legacy series and timestamped slugs are reported non-fatally. Reports UNVERIFIED when DuckBrain, `jq`, `curl`, the token or the board header is absent. Negative proof: `make verify-tick-chain-selftest` | anything about DuckBrain content beyond key-shape/chain completeness |
| `verify-board-header` | the board-header self-consistency guard (H3-GAP-099): `last_commit` resolves and no board path changes after it without a header re-pin (non-board commits such as the `.gitreins/tasks.yaml` stamp do not stale it — RELEASE-H3-016), `ticks_total` never trails the highest event-log tick, every tick in the recent window has an event, working-tree header equals committed header. Negative proof: `make verify-board-header-selftest` | that the board content itself is correct |
| `verify-verdict-census` | the composite DuckBrain verdict census (DF-H3-41/DF-H3-46): the composite must not say ALL PASS over UNVERIFIED. Re-derives both DuckBrain guards' UNVERIFIED conditions read-only, prints `make verify: verdict census — N verified / M unverified (guard: <names>)`. `ALL PASS` only follows a clean census; `M > 0` fails the run naming the unverified guards. On a token-less machine degrades to the same disclosed SKIP the individual guards take. Negative proof: `make verify-verdict-census-selftest` | that an accepted local degrade (H3_ALLOW_UNVERIFIED=1) was verified |

**Orchestration** (run other targets; prove nothing themselves):

| Target | Composes |
|--------|----------|
| `verify-prereqs-early` | the seven docs/repo guards above + `verify-tick-chain` + `verify-board-header` (the early group) |
| `verify-prereqs` | `verify-prereqs-early` + `verify-verdict-census` — always last inside `verify` |
| `verify` | offline `verify-release-changelog-promote-selftest`, then `verify-prereqs` + the ALL PASS / SCOPE lines. It does **not** execute SDK code. Code-level verification is `make verify-roundtrip` (CI: `.github/workflows/roundtrip.yml`, which runs both the explicit-sibling job and a fresh-clone job) |
| `verify-all` | `verify` + `verify-roundtrip` — the complete surface: docs/repo checks, DuckBrain verification, and cross-language code execution |
| `verify-verdict-census` (standalone) | the census reruns on demand; inside `verify` it is the last prerequisite, waiting on the early group |

**Write-side and code execution** (not part of `make verify` — `verify` is
read-only and stays within the tool baseline listed above):

| Target | Proves | Does not prove |
|--------|--------|----------------|
| `board-close` | writes line 1 of the board header (DF-H3-25) — run after board edits and BEFORE the board commit | anything: it is the header WRITER, not a check (negative proof: `make verify-board-sync-selftest`) |
| `verify-roundtrip` | the cross-language round-trip suite executes against the sibling SDK repos (`integration/roundtrip/roundtrip.sh`), staged in a declared workspace at the revisions pinned in `integration/roundtrip/siblings.lock` (local checkouts reused when present); negative proof `make verify-roundtrip-selftest` | docs/repo consistency — this runs code, the guards above do not |

**Release driver:**

| Target | Proves | Does not prove |
|--------|--------|----------------|
| `release` | DRY-RUN by default: runs `make verify`, derives the next version from conventional commits, proves the tag is unused locally and at origin, prints the plan. Nothing is tagged, pushed or written (see "Cutting the next release" below) | that a cut happened — `--execute` is the explicit opt-in, and its verdict binds per-job CI evidence, not this table |

Self-tests (`verify-qa-target-selftest`, `verify-tick-chain-selftest`,
`verify-tree-census-selftest`, `verify-verdict-census-selftest`,
`verify-board-header-selftest`, `verify-board-sync-selftest`) are negative
proofs for their guards, not part of `make verify`.


One consequence of the split worth naming: a green `make verify` on a bare
clone is **not** proof the SDKs work — it proves the repo is self-consistent
and, when the DuckBrain substrate is present, that the tick chain and board
header verify. Only `verify-roundtrip` (or its CI equivalent) exercises code.

## Establishing "CI green on this commit"

A tag claims that the commit under it was verified. Here the commit-level
verification is CI — and CI in this repo is **path-filtered on purpose**, so the
run history alone cannot answer "is this commit green?". Two traps, both
measured on this repo:

**Trap 1 — an absent run is not a red.** The two push-triggered workflows fire on
narrow path filters:

| Workflow | Push `paths` |
|----------|--------------|
| `.github/workflows/pages.yml` | `docs/**`, `scripts/**`, `*.md` |
| `.github/workflows/roundtrip.yml` | `integration/roundtrip/**`, its own file |

A commit range that touches only `.coding-hermes/board/**` (board bookkeeping) or
only `specs/**` produces **zero** runs. That is deliberate: `specs/**` was
removed from `pages.yml` (H3-PM-007) because every specs-only push redeployed a
byte-identical artifact. So `gh run list` returning nothing for a sha means "this
change never needed a run" — the commit is **UNVERIFIED**: not failed, and not
green either. Measured: HEAD `b01fa7a` (a board-only commit) has no run in either
workflow, and the newest `pages.yml` run is on its parent `99f9811`.

**Trap 2 — a run-level `conclusion: success` is not evidence.** `pages.yml` has
exactly one `continue-on-error: true` and it wraps the sibling-shim checkout —
not a test job, but a step whose failure quietly degrades the count guard to
"parity skipped" while the run still reports green. The evidence is therefore
**per-job and per-step `success`**:

```bash
gh run view <run-id> --repo get-h3/h3 --json jobs \
  --jq '.jobs[] | .name as $j | .steps[] | "\($j) | \(.number) | \(.name) | \(.conclusion)"'
```

A step that `skipped` ran nothing (it proves nothing, and is tolerated); any
other non-`success` step fails the release.

### The dispatch, and the citation

Green on a path-filter-exempt commit is established by an **explicit
`workflow_dispatch` on that commit**:

```bash
gh workflow run pages.yml     --repo get-h3/h3 --ref main
gh workflow run roundtrip.yml --repo get-h3/h3 --ref main
```

`workflow_dispatch` always runs on a **branch head**, so this establishes green
for the sha `origin/main` currently points at — push first, then dispatch. Read
the runs back, per-job, and record the ids:

```bash
gh run list --repo get-h3/h3 --workflow pages.yml --limit 20 \
  --json databaseId,headSha,status,conclusion,event \
  --jq '.[] | select(.headSha == "<40-char sha>") | "\(.databaseId) \(.event) \(.status) \(.conclusion)"'
```

Worked example (2026-09-20): both workflows dispatched on
`dc225dc2a9c976159007f8c56c1d242adb4372ef` — `pages.yml` run `35502402177`
(jobs `Compliance-test count guard` ✓ and `deploy` ✓) and `roundtrip.yml` run
`35502403234` (job `Python ↔ Go Round-Trip` ✓).

The run ids are part of the release record, not a convenience. The tag must land
on a commit whose dispatch run ids are cited **per-job** green: record the tag sha
and its run ids together (step 7 below), and treat a cut without them as
unfinished in the same way a tag without a Release object is unfinished.
`scripts/release.sh` is the mechanism that enforces this — step 3 of a cut
(`--execute`) does the dispatch-and-cite and aborts on anything that is not
per-job/per-step green, and `bash scripts/release.sh --verify-ci` does exactly
that dispatch-and-cite **without** performing a cut.

One consequence worth knowing before you cut: promotion creates a new commit.
The driver never pushes `main`, so default `--execute` prepares and verifies
that commit, then stops with a non-zero status before any dispatch or tag. Review
and push the commit, then use `--execute --no-changelog --tag vX.Y.Z`: the driver
dispatches both workflows on that exact `origin/main` SHA, checks the read-back
run SHA and each job and step, and explicitly tags that same SHA. A mismatch
fails before tag creation; earlier CI on the parent is not evidence for the tag.

## Cutting the next release

Two paths, one destination: a tag **and** a published GitHub Release object.
A tag on its own is not a release (RELEASE-H3-002).

**The driver (preferred).** `scripts/release.sh`, exposed as `make release`:

```bash
make release                        # dry-run: reports preparation needed, no mutation
bash scripts/release.sh --verify-ci # dispatch + cite CI green on HEAD, then exit
bash scripts/release.sh --execute --tag vX.Y.Z # prepare changelog commit; stops before tagging
# Review the commit and push main through the normal authorized workflow.
bash scripts/release.sh --dry-run --no-changelog --tag vX.Y.Z
bash scripts/release.sh --execute --no-changelog --tag vX.Y.Z # exact-SHA CI and cut
```

The dry-run is the default deliberately — it runs `make verify`, derives the
next version from the conventional commits since the last tag (`feat` → MINOR,
breaking → MAJOR, otherwise PATCH), proves the tag is unused locally and at
origin, and prints every step a cut would take (at step 3: exactly which
workflows it would dispatch, on which sha, and whether that sha is dispatchable
at all). With promotion selected, a dry-run validates the heading and entries but
refuses to print cut-ready PASS because the future commit is not yet on main.
Default `--execute` promotes and commits the section, verifies it, then stops
without tagging; it does not push main. Once the operator has reviewed and pushed
that commit, `--execute --no-changelog` dispatches and verifies CI on its exact
SHA before tagging, pushes only the tag, and creates and verifies the Release
object. `--verify-ci` performs ONLY dispatch-and-cite, without a cut.
`--tag vX.Y.Z` overrides the proposed version; select it only after the release
decision is authorized.

The promotion accepts either `## [Unreleased]` or a candidate heading such as
`## [Unreleased — v0.3.1 candidate] — 2026-11-24`. It transfers the section's
entries into the chosen `[X.Y.Z]` section and reopens `[Unreleased]` as empty;
it does not change the candidate heading in the source until the operator runs
`--execute`. An absent, duplicate, unsupported or empty section is refused in
both dry-run and execute. `--no-changelog` instead requires an existing
substantive `[X.Y.Z]` section.

**By hand.** The same procedure, in order — it is not finished at step 5:

1. Update `CHANGELOG.md`: promote the `[Unreleased]` substance into a new
   `[X.Y.Z]` section **and RE-OPEN an empty `[Unreleased]` section above it**.
   The rule: `[Unreleased]` is always present, and after a cut it is empty again
   ("Nothing yet."). Commit that edit, review and push it to `main` before CI.
2. Run `make verify` on that exact commit.
3. Establish and record **CI green on that same commit** — dispatch both
   workflows and read them back per-job. `bash scripts/release.sh --verify-ci`
   does both and prints the ids:

   ```bash
   bash scripts/release.sh --verify-ci
   ```

   An absent push-event run is expected on a board-only or specs-only range and
   is not a red (Trap 1); a run-level `success` is not the evidence either
   (Trap 2) — every job and every step must be `success`. The two run ids are
   recorded with the tag at step 7.
4. `git tag -a vX.Y.Z -m "…"` on that commit (annotated, on `main`).
5. `git push origin vX.Y.Z` — the tag only, never the branch.
6. Publish the GitHub Release object — the tag alone is NOT one (RELEASE-H3-002:
   `v0.1.0` sat tag-only from 2026-09-18 until 2026-09-20, invisible to
   `gh release list` and anyone browsing the Releases tab):

   ```bash
   gh release create vX.Y.Z --title "vX.Y.Z" --notes-file <notes.md> --repo get-h3/h3
   gh release view vX.Y.Z --repo get-h3/h3   # must exit 0
   ```

   `gh release create` on an existing tag attaches the Release to that tag — it
   does not move or recreate it.
7. Only then record the tag's 40-char sha, its dispatch run ids **and** the
   Release URL on the cross-repo board. The cut is not done until step 6 has run:
   a procedure that stops at step 5 is exactly how the `v0.1.0` Release went
   missing for two days.
