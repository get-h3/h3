# DOC-30-R2-R2 verification — independent battery run, 2026-12-06

Worker verification for the DOC-30-R2-R2 doc fix in `docs/integration.md` §3.
Executed independently of `.coding-hermes/evidence/h3-dogfood-2026-12-02-17-39-03/`
(that run guided the method: stdlib harness from the guide alone, battery from
PyPI shim); no bytes were reused from it.

## Environment

- Python 3.14.9 (host default)
- `python3 -m venv .venv` + `pip install --no-cache-dir hermes-h3-shim`
  → **h3-test 0.2.0** (per §5's own install path)
- Harness: stdlib `ThreadingHTTPServer` only (no SDK), written from
  `docs/integration.md` §1/§2/§3/§4/§4.1/§5.1 — implementing the CORRECTED
  history rule literally: top-level `history` on every decision =
  the request's `context.history` echoed back PLUS the turn just appended.

## Arms (one fresh harness process each; battery ~0.3 s per run)

| Arm | History on decisions | Endpoint | Battery | rc | Failing test |
|---|---|---|---|---|---|
| 1 — guide-followed | request history + turn | :9321 | **48/48 PASSED** | 0 | none |
| 2 — omission-only | `history` key ABSENT | :9322 | **47/48 FAILED** | 1 | `process_preserves_history` — "history shrank: 4 -> 0" |

Arm 2 is the measured basis for the corrected doc claim: omitting `history`
costs exactly the one `test_2_8_process_preserves_history` check → 47/48, not
the 46/48 the paragraph previously stated.

## Files

sha256 (see `sha256sum *`):
- `harness.py.txt` — the graded harness source, stored with a `.txt` suffix so
  source gates do not lint a walk artifact (bytes are the graded source).
- `arm1-48of48.txt` / `.json` — text + JSON battery reports, 48/48, `all_passing: true`.
- `arm2-omit-history-47of48.txt` / `.json` — text + JSON reports, 47/48,
  `all_passing: false`; the JSON names the failed test and its detail.

Note (report format): the text report prints per-category tallies only and
never names the failing test — the test name + detail live in the `--json`
report (known battery reporting gap, DF-H3-54). Both reports are kept.

## Provenance notes

- An earlier arm-2 attempt accidentally re-graded the still-running arm-1
  server (kill hit the session wrapper, not the python child; the bind error in
  the server log proved the port was still held). That invalid capture was
  discarded; arm 2 was re-run against a fresh `--omit-history` process on a
  different port after confirming the old listener was gone (`ss -tlnp`).
- Battery identity per report: `total: 48` — matches `scripts/test-count.txt`.
