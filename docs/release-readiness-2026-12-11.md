# H3 release-readiness sweep — h3-releng-2026-12-11-09-36-26 (pass-04)

Target: `get-h3/h3`
Product checkout: `/home/kara/get-h3/h3`
Lane stand-in workdir: `/home/kara/.hermes/stand-in/releng-lane/h3` (its `.coding-hermes/board` symlink resolves to the product board)
Board: `/home/kara/get-h3/h3/.coding-hermes/board` (board.jsonl / tasks.jsonl / events.jsonl)
Release remote: `origin git@github.com:get-h3/h3.git`; forge `get-h3/h3`; default branch `main`
Delivery thread (scheduler `projects.deliver` for `h3-releng`): `telegram:-1003310984808:84802`

Candidate frozen for this pass: `50dd84d191286a4d7ee2c0e3e9fc325c36f4d951` (local HEAD, `origin/main`, `git fetch origin --tags` exit 0)
Prior release: annotated tag `v0.3.0`, tag object `b96c2f5c054083cf145cd725491460b0c8f3fbf6`, peeled commit `32196515a7cd986e1b6acce17b42e724848aa697`. Three tags exist at origin (`v0.1.0`, `v0.2.0`, `v0.3.0`) and `docs/releases.md`'s Tags table matches them (guard PASS).

## Decision: NO-GO — no tag, no Release object, no version bump

The cut is refused mechanically at the candidate: `make verify` exits 2 on the board-header
self-consistency guard. A second, independent gate — the owner version ruling — is also open
(`RELEASE-H3-014`). Nothing in this pass created, moved or deleted a tag or Release, and no
version, changelog or public artifact was mutated.

## Gate truth at the candidate (exact SHA, clean detached worktree `/home/kara/proj-wt-h3-releng-1211`)

| gate | measured | receipt |
|---|---|---|
| `make verify` | **exit 2 — FAILED** (all guards PASS except board-header) | `PUBLIC-HEAD-VERIFY-FAIL: board header is BEHIND the board it describes (last_commit=1296d32 ticks_total=586)`; guard line: `A: last_commit '1296d32' is neither HEAD nor HEAD's parent — it is 2 commit(s) behind`; `make: *** [Makefile:367: verify] Error 1` |
| board-header guard (isolated) | **exit 2 — FAILED** (check A only; B/C/D PASS) | `make verify-board-header` re-run alone reproduces exit 2 |
| DuckBrain tick-chain census | PASS — VERIFIED | `0 holes in 418..585; 0 unknown drift keys; 3 allowlisted known twin(s)`, 168/168 present, `/tick/586` present in flight |
| independent tree-census walker | PASS — VERIFIED | `present=168 missing=[] unknown_drift=[]` (3,702 leaf keys) |
| release-driver offline selftest | PASS — 50 arms / 0 failed | `release-changelog-promote-selftest: 50 passed, 0 failed` (the RELEASE-H3-015 fix at `14dcaa3`) |
| trace-marker census | OK | `CLASS A 0, CLASS B 0, TOTAL 0` |
| docs/spec/count/json-fence/qa-target/tags guards | PASS | `48` canonical count, 71 json blocks (4 allowlisted), tags table == origin |
| `make verify-roundtrip` | PASS — 6 passed / 0 failed | `QV-PROTO-04: Cross-language protocol round-trip verification PASSED` |
| `scripts/release.sh --dry-run` | **exit 1 — refused at step 2** | `release: FAIL — 'make verify' exited non-zero — the release is refused. Nothing was tagged, nothing was pushed, CHANGELOG.md is untouched.` |

The 2026-11-27 sweep's blocker (missing DuckBrain tick keys 576–578) is **cleared**: the chain
now verifies 418..585 with zero holes. The blocker moved, it did not lift.

## The new blocker (recurrence with a new trigger)

`make verify` is red at HEAD because `board.jsonl` line 1 names `last_commit=1296d32` while HEAD is
`50dd84d` — two commits ahead. Both intervening commits are non-product:

- `6ea858d` (03:13:44−05) `board: gitreins task-complete re-stamps + commit repoints` — wrote the board
  header while pinning it to the pre-commit HEAD (`1296d32`), which the guard accepts **for that commit
  only** (HEAD-or-HEAD's-parent window);
- `50dd84d` (03:14:53−05) `gitreins: tasks.yaml completion stamps` — touches only `.gitreins/tasks.yaml`,
  i.e. a non-board commit landing **after** the board close, which closes the parent window.

So a board close that pins to its own parent is correct at the moment it lands and goes red at the very
next non-board commit. On this repo that next commit is now routine: gitreins `task complete` stamps
`.gitreins/tasks.yaml` as its own commit (0.23 behaviour). This is the same class as `QA-H3-22`,
`QA-H3-22-R2`, `QA-H3-27`, `DF-H3-055`, `DF-H3-25/32` and `H3-REVIEW-20261014-01` (all closed), with a
new trigger worth naming: **the automated gitreins stamp commit**. Filed as `RELEASE-H3-016` (P1).

Scope note and disclosure: this pass's own board carrier runs `make board-close` before committing, so
the tip it pushes re-pins the header and the immediate red is cleared at that commit. The writer defect
is not fixed by re-pinning — the next `.gitreins`-only commit re-breaks it — which is what `RELEASE-H3-016`
is for. The red state documented above is the measured state at `50dd84d`, not a claim about the tip
carrying this artifact.

## Release-range census

Base = tag object `b96c2f5c054083cf145cd725491460b0c8f3fbf6` (v0.3.0), tip = `50dd84d…`.
Strict census via the skill's `conventional-commit-census.py`: **non-merge 552** — feat 1, fix 24,
perf 3, docs 67, chore 39, ci 2, style 1, test 1, other_conventional 383, non_conventional 31
(sum check 552); breaking subjects 0, `BREAKING CHANGE` footers 0; helper `bump_rule=minor`.

The single `feat` is `64edea3` (`feat: record verify guard telemetry — expose per-run outcomes`,
+154 lines in `scripts/verify-telemetry.sh`) — a real product change, so the driver-correct bump is
**MINOR v0.4.0**, not PATCH. The version itself is owned by `RELEASE-H3-014` (owner ruling: v0.4.0 vs
a v0.3.1 override); this pass restates the evidence and does not decide it.

Product-path delta since the prior certified candidate `32b2a00e658f8f42c64ec24d291d45d517be44b2`
(2026-11-27): 18 paths — `.github/workflows/pages.yml`, `CHANGELOG.md`, `CONTRIBUTING.md`, `Makefile`,
`README.md`, `docs/guide.html`, `docs/index.html`, `docs/integration.md`,
`docs/release-readiness-2026-11-27.md`, `docs/releases.md`, `docs/sdk.html`,
`docs/traceability-doctrine.md`, `scripts/release-changelog-promote-selftest.sh`, `scripts/release.sh`,
`scripts/test_trace_marker_census.py`, `scripts/trace_marker_census.py`,
`skills/h3-pm-usage/SKILL.md`, `skills/h3-usage/SKILL.md`. Not a bookkeeping-only move → this pass
re-ran the census and the product gates rather than carrying the 11-27 verdict.

## CI truth (per exact SHA, not "latest run on main")

- `gh api repos/get-h3/h3/commits/50dd84d…/check-runs` → **`total_count: 0`**. Exact-candidate hosted CI
  is **UNVERIFIED**, as in every prior sweep. `pages.yml` filters on `docs/**`, `scripts/**`, `*.md`, so a
  `.coding-hermes/**` + `.gitreins/**` tip legitimately produces no push run; the documented path is the
  driver's own `workflow_dispatch` at execute time (`RELEASE-H3-004`, closed).
- Newest runs in `gh run list --repo get-h3/h3 --limit 20`:
  - `48740942754` **Deploy to GitHub Pages** @ `35d7ae4`, `workflow_dispatch`, **success** — jobs
    `Compliance-test count guard` success, `deploy` success.
  - `48739271177` Deploy to GitHub Pages @ `e3424a4`, push, **failure** — failing job `deploy`, failing
    step `Remove github-pages artifacts from earlier attempts`; the `Compliance-test count guard` job
    passed. This is a **publisher** red (artifact-cleanup permissions), not a product red, and it was
    closed by `9396f25` (`INT-CI-42`: grant `actions: write`) and proven green by `48740942754` 20
    minutes later on the next dispatch.
- No run exists for the two tip commits, and none is expected for their path set.

## GitReins

No verdict is graded at `50dd84d`: `git grep -l 50dd84d191286a4d7ee2c0e3e9fc325c36f4d951
refs/gitreins/history` exits 1 (positive control: the same grep for `2cedd8148…` returns 50+ paths).
Nearest graded ancestor is `1296d32` (HEAD~2) with PASS/reduced-class verdicts `35fd6687`, `39050f29`,
`44cc06d7`, `d32ccbdf`. `git diff --name-only 1296d32 50dd84d` is exactly four bookkeeping paths
(`.coding-hermes/board/{board,events,tasks}.jsonl`, `.gitreins/tasks.yaml`), so those verdicts are
**BOUND-VIA-ANCESTOR with a zero product-path delta** — but they are task-scoped (INT-CI-42,
QA-H3-PERF-2, QA-H3-035), not release-readiness. The release-readiness verdict is still `c903ab5d`
graded at `2cedd8148` (2026-11-25) and is **historical**, not candidate-bound. Degraded pass classes
are carried as degraded: `pass_class=degraded` on all four, so tier-2 coverage is partly ungraded.

## Dogfood

Newest committed run is **run 23** `h3-dogfood-2026-12-10-03-16-49`, evidence
`.coding-hermes/evidence/h3-dogfood-2026-12-10-03-16-49/INDEX.md`, measured tree `130d3d4`. Its result:
the published TypeScript tab never serves (arm 1 rc=0, no listener), scores 47/48 once `serve()` is added,
and reaches 48/48 only with the SDK's documented partial-turn convention. Findings `DOC-54` and `DOC-55`
were filed and are now **complete**. `130d3d4` is 36 commits behind with 14 differing product paths, so
this evidence is **stale relative to the candidate** — no candidate-bound dogfood exists.

## Deployment / staleness

No binary, package or container artifact is produced by this umbrella repo; the deployed surface is
GitHub Pages. Probe: `https://get-h3.github.io/h3/sdk.html` → HTTP 200, 40,980 bytes, sha256
`228d024dee433e1cbbefafb6dab20b3d285ba85a9830f0a8a45ec5a72e367ec9`, **byte-identical** to
`git show 50dd84d:docs/sdk.html`. Deploy run `48740942754` @ `35d7ae4` succeeded, and
`git diff --name-only 35d7ae4 50dd84d` is board/evidence/gitreins only — so the published artifact
matches the candidate's docs tree. This is a stronger binding than prior sweeps could state: the
deployed revision is **fresh for the published surface**, byte-verified, not merely reachable.

## Release tooling inventory (repository-owned, used instead of any generic fallback)

`scripts/release.sh` (10-step driver: clean tree → `make verify` → exact-SHA CI → tag-unused →
changelog promote → tag → push → dispatch+grade both workflows → `gh release create` → `gh release view`),
`Makefile` `release` target (dry-run by default), `docs/releases.md` (tag convention, pin/verify recipe,
verification-target table, cut procedure), `scripts/release-changelog-promote-selftest.sh` (50 arms).
No `goreleaser.yml`, no `Dockerfile`, no `pyproject.toml`/`package.json` at the umbrella root — nothing to
cross-compile or publish beyond docs. `CHANGELOG.md` line 5 still reads
`## [Unreleased — v0.3.1 candidate] — 2026-11-24`; since `14dcaa3` the driver refuses that heading
honestly (exit 1, no `DRY-RUN COMPLETE`), so a cut needs the heading normalized **and** the version ruled.

## Open release blockers (ordered by the driver's own gate order)

1. **`make verify` exit 2** — board-header check A (mechanical, worker-fixable) → `RELEASE-H3-016`.
   This is the first gate the driver evaluates, so it refuses before any authorization check.
2. **Owner version ruling** — `RELEASE-H3-014` (P1, pending): v0.4.0 (driver-correct, 1 feat) vs a v0.3.1
   override. Its `defer_review_by` (2026-12-06) is past again.
3. **CHANGELOG heading non-promotable** — `## [Unreleased — v0.3.1 candidate]` cannot be promoted by the
   driver; normalization is cut-time work gated on (2), so no separate row was filed.
4. **Exact-tag CI not pretested** — by design: `--execute` dispatches both workflows on the exact tagged
   SHA and refuses on mismatch. Not a defect; the eventual cut must cite those run ids.

No open P0 exists. `RELEASE-H3-013` (P1, pending) remains the owner-gated cut row whose make-verify clause
went stale in both directions (cleared 2026-12-09, red again today for a different reason); an audit event
re-anchors it to this candidate rather than re-filing it.

## Mutations by this pass

- Board: one new row `RELEASE-H3-016` (P1 bug) + one audit event on `RELEASE-H3-013` + header re-pin via
  `make board-close` in the carrier commit.
- Repo: this artifact.
- None: no tag, no Release, no version file, no CHANGELOG edit, no workflow dispatch, no force-move.

Measured by tick `h3-releng-2026-12-11-09-36-26` (pass-04 of the h3-releng readiness family).
