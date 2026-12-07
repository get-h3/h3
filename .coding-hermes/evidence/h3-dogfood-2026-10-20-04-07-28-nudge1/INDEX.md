# Dogfood walk — interleaved multi-session concurrency on the reference echo

Tick: `h3-dogfood-2026-10-20-04-07-28-nudge1` (continuation delivery 1; the tick id's
run 16 on 2026-10-20 covered the CLI transport lifecycle — zero overlap with this angle).

## Angle (NEW surface)

The interleaved multi-session concurrency surface: different turns/results from
MANY sessions hitting ONE harness process at the same time. Three previous fires
(11-29 d4, 12-02 d2, 12-06 d3) explicitly left this NOT-WALKED; no board row owns
it (DF-H3-059 owned only the adjacent process-wide result-counting bug, fixed in
sdk-go 102b69f/04cebee). This walk is the first concurrent-interleaving drive of
the reference harness a user is told to diff against.

## Environment

- Product: get-h3/sdk-go fresh clone at **04cebee** (the DF-H3-059 fix tip, per-session echo state).
- Client: hermes-h3-shim 0.2.0 from PyPI (`--no-cache-dir`, pristine venv, Python 3.14.4) — `h3-test`.
- Harness: `go build ./examples/echo` (go1.26.5), served on **:19193** (`PORT` env, documented override).
- Probe: stdlib-only Python client (`probe-interleave.py.txt`), documented schemas only.
- See `ENVIRONMENT.txt` for versions and sha256 of every artifact.

## What was driven

1. **Baseline battery**: `h3-test --endpoint http://127.0.0.1:19193 --json` →
   **48/48 PASSED, rc=0** (`battery-48of48.json`).
2. **Phase A — interleaved ladder** (2 sessions, strictly alternating process/result
   calls, both sessions mid-chain at the same time): the DF-H3-059 regression check —
   session B's FIRST result must return text, not `end(task_complete)` merely because
   session A already served a result. **PASS.** Both sessions then end on their own
   second result with `task_complete`. History echo (2 entries), `finished:true`,
   correct decision chaining (echo-001 → echo-002 → echo-end) all verified.
3. **Phase B — 6 concurrent sessions** (threads, staggered starts, scrambled result
   order): all 24 requests 200; each session saw exactly one `end(task_complete)`,
   on its own result #2; zero cross-session bleed; wall 0.25 s. Session GET readback
   after end: 200, `status:"completed"`, `turn_count` correct.
   **Probe totals: 21 asserts, 21 PASS, 0 FAIL, rc=0** (`probe-final-21of21.txt`).

## Findings — recorded, NOT filed (owners already exist)

1. **Duplicate `/v1/result` for an already-resolved `decision_id` → 400
   INVALID_REQUEST "decision_id X has already been resolved for session Y".**
   This is the shipped fix of SDKGO-GAP-049/058 (both complete) working as designed;
   the per-session guard counts only accepted results (a rejected duplicate does not
   advance the counter). The behavior is documented NOWHERE a user looks
   (`docs/integration.md` and the sdk-go README both grep zero for it), and it has a
   retry implication: a client retrying a timed-out result POST gets a 400 instead of
   replayed semantics. **Not filed**: the re-POST/idempotency-semantics surface is
   already owned by pending protocol row **H3-REVIEW-20261014-03** ("every
   /v1/result re-POST replays…"); the guide-gap is a facet of that same surface.
2. **Per-session harness state persists process-lifetime**: a client reconnecting
   with a previously used `session_id` inherits that session's result counter (this
   walk's own re-used probe ids made a first result return `end`). Observed via
   `/v1/sessions/{id}` (`turn_count`, `status`). Reasonable semantics, discoverable
   through the documented session GET; recorded here, no row.

## Off-by-One pre-solve lab

- Discover for this class: `not_found` (fresh knowledge).
- The schema-400 class a fresh integrator hits (`message.timestamp` required by
  schema; `identity.platform` required; result chaining keys on the response's
  `decision_id`) was debugged non-trivially and **submitted post-debug**:
  `sub_7f6cde`, status `queued` (`off-by-one-submit-receipt.json`).

## Provenance

- Walk scratch: `~/.hermes/cache/scratch/h3-df-nudge1-c1/walk/` (venv, sdk-go clone,
  echo binary + log, probe sources).
- Harness torn down after the walk (kill by exact PID; :19193 verified free).
- Parity at closeout: HEAD == origin/main, `rev-list --left-right --count` 0/0.
