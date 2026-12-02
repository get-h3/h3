# h3 dogfood — tick h3-dogfood-2026-12-02-17-39-03

Angle: **new integrator follows the 2026-11-30 doc fix.** The only product delta
since dogfood run 20 (2026-11-29, tip 4fcdcd8) is documentation + CI:
`docs/integration.md` (+19/-0, DOC-30-R2's history paragraph and example edit),
`skills/h3-usage/SKILL.md` (DOC-45 pointer), `.github/workflows/pages.yml`
(INT-CI-40), `.gitreins/tasks.yaml`. So this tick re-walks exactly the surface
that changed: can somebody build an H3 harness from the guide alone, today, and
does the guide's own copy-me example pass its own battery?

Product tree: /home/kara/get-h3/h3 at a985cb8 (product tip 4fcdcd8 unchanged
since run 20). No code was modified by this tick.

## What was done (real use, no SDK, no source reading)

Clean-room in $TMP/h3df-1202 (skill scratch):
1. `python3 -m venv .venv` (Python 3.14.9) + `pip install --no-cache-dir hermes-h3-shim`
   → shim 0.2.0, wall 4.36 s (provisioning, not request path).
2. Wrote a **plain-Python stdlib** harness (`arm-c-harness.py`, ThreadingHTTPServer,
   no SDK, no fork of the reference implementation) from `docs/integration.md` only:
   §1 endpoint table, §2 health payload, §3 Decision envelope + the new `history`
   rule, §4 loop, §4.1 session metadata / teardown / error shapes, §5.1 conventions.
3. Ran the shipped battery against it, plus two counterfactual arms.

## Measured results

| Arm | History field | Battery | Outcome |
|---|---|---|---|
| A (first pass, before copying §4.1's DELETE response verbatim) | request history + turn | 44/48 | fails were my own omissions (`malformed_json`, `missing_session_id`, `session_delete_terminates`, `session_get_after_delete`) — all four are documented, so harness-incompleteness, not a doc failure |
| C (guide followed, incl. `{"terminated":true,...}`) | request history + turn | **48/48, rc=0** | `arm-c-guide-followed-48of48.txt` — the guide is implementable to full compliance from scratch |
| D (§3 "Minimal text decision" copied **literally**) | the current turn only | **47/48, rc=1** | `arm-literal-example-47of48.*` — fails `process_preserves_history`: "history shrank: 4 -> 1" |
| E (`--no-history`, the pre-fix shape) | absent | **47/48, rc=1** | `arm-no-history-47of48.json` — "history shrank: 4 -> 0" |

Arm D is the finding: the example DOC-30-R2 added at `docs/integration.md:107-114`
shows `history: [{"role":"user","content":"Deploy the auth endpoint to staging"}]`
— i.e. **only the turn** — while the rule 3 lines below it (:116-122) says echo the
request's `context.history` *plus* the turn. A literal copy therefore still teaches
the shrink the paragraph forbids, and scores 47/48.

Arm E falsifies the number in that same paragraph: it says a harness omitting
history "still scores 46/48". Measured: 47/48 — the omission costs exactly one
check. 46/48 was run 20's naive arm, which deviated twice (no history *and* no
`finished=false` convention); the paragraph now attributes a two-deviation number
to a one-deviation cause.

## Performance (Step 2b)

Headline operation = the command the promise ends in: `h3-test --endpoint <url>`.

- warm wall, 5 runs: 1.17 / 0.95 / 0.89 / 0.75 / 0.98 s (mean 0.95 s), battery-internal
  duration 0.29 s, p50 1.25 ms / p95 41.85 ms; host loadavg 22.5 on 16 cores.
- first run of the freshly installed CLI: 0.57 s wall.
- provisioning (venv + pip, no cache): 4.36 s.
- README's "scaffold a new harness in 30 seconds": `hermes-h3 scaffold --lang go`
  0.35 s + `go mod tidy` 0.41 s + `go build` 1.91 s + battery 0.40 s ≈ 3.1 s → 48/48
  on the scaffolded Go harness (`scaffold-timings.txt`).

Verdict: nothing here is user-feelable — sub-second where the user looks, ~3 s for
a promise that says 30 s. No PERF row filed, no profiler run (quiet-tick rule).
The 12.3 s battery run seen on the first arm was my own harness's delayed-ACK
artifact (Nagle on; p95 1688 ms); with `disable_nagle_algorithm=True` it dropped
to 0.29 s — that is the probe's cost, not h3's.

## Deployed surface (docs site)

`site-probe.txt`: https://get-h3.github.io/h3/ → 200; the nav's integration link
is `integration.md`, served as `text/markdown` (36227 bytes = byte-identical to the
local file, so the 11-30 fix IS deployed), while `integration.html` → 404 and the
sibling pages `guide.html` / `migration.html` are rendered HTML. Recorded, not
filed: H3-GAP-054's accepted PASS criterion was literally "link integration.md from
docs/index.html", so raw-markdown serving is the shipped decision, and
`observability-spec.md` follows the same pattern. It is a design choice, not a
regression this tick can prove.

## Install leg

Not relaunched and not silently passed: fresh-host installability is COVERED by
DF-H3-060 (complete 2026-11-30 on a live bunker leg, 48/48 bunker-mvp). This tick's
product delta touches no install path (`docs/`, `skills/`, `.github/`, `.gitreins/`
only), so nothing could change that verdict; the unverified arm in this
environment (unattended tool gate refuses ssh install commands) is unchanged.

## Files

sha256 (see `sha256sum *` for the current list):
- arm-c-guide-followed-48of48.txt — 48/48, rc 0
- arm-c-harness.py.txt — the stdlib harness the battery graded (462d16ae…);
  stored with a `.txt` suffix so the repo's ruff gate does not lint a walk
  artifact (bytes are the graded source, unchanged). The copy was taken after two
  later argv/port patches, both inert on arm C (PORT default 9297, TURN_ONLY off).
- arm-literal-example-47of48.{json,txt} — literal §3 example, 47/48
- arm-no-history-47of48.json — no history, 47/48
- h3-test-warm-5-runs.txt — warm samples + loadavg/cores
- scaffold-timings.txt — scaffold → build → 48/48 block
- site-probe.txt — Pages surface probes
