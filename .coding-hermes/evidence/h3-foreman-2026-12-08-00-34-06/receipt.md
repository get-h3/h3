# QA-H3-29-R2 re-triage receipt (tick h3-foreman-2026-12-08-00-34-06)

Purpose: freeze verification evidence for the due review date 2026-12-08 of board row
QA-H3-29-R2 (fresh-JIT battery tests cell FAILs on uv/npm-not-found before bootstrap).

## What was checked (all commands run this tick, no rerun of the battery)

1. Newest battery evidence available: `/home/kara/.hermes/qa/evidence/h3/qa-20261206T073956Z/`
   - manifest.json copied here as `battery-manifest.json`: evidence_sha256 =
     acd2afa86735ab9f3f9e1ca37a03de616cb21cec744d187a99bb9fff64eb9305, 28 rows, created 2026-12-06T07:41:40Z.
   - tests cell row copied here as `tests-cell-row.json`: status FAIL, ts 2026-12-06T06:56:04.120589+00:00.
   - Failure signature (verbatim from the row detail): rc=2 on `make verify-roundtrip`;
     `integration/roundtrip/roundtrip.sh: line 438: uv: command not found`; line 440 same;
     `: line 466: npm: command not found`; `ERROR: npm ci failed in
     /tmp/h3-roundtrip-siblings-H2manK/sdk-typescript`; `make: *** [Makefile:510: verify-roundtrip] Error 1`.
   - Fresh agent `bunker-c3f5d00b`, target `/home/bunker-c3f5d00b/qa-h3`, siblings fetched at
     `integration/roundtrip/siblings.lock` pins (sdk-python d507ecd2, sdk-go 639106c8, sdk-typescript d5d156f7).
   - Same-run cells: ci-pass FAIL, chaos-resource UNVERIFIED (same root cause shape as repros 1-5).

2. Deployed shared harness `/home/kara/.hermes/scripts/bunker-qa.sh`:
   - sha256 b77c4b7b54499bd0df459f19dd4eb16891ee9d5556c88f4f82377ab255dcbfcc
     (mtime 2026-12-07 07:40:11 -0500 = 2026-12-07 12:40Z, newer than the 12-06 run's f54a9b9d5).
   - Case-insensitive 'uv' hit count is 3: two comments plus `UV_VENV_CLEAR=1` env-collision
     hint at lines 4194/4198 (an `--env UV_VENV_CLEAR=1` passthrough for QA_CI_CMD).
     ZERO uv-install/provisioning legs — the uv-not-found failure cannot be fixed by the new hits.
   - node+npm FIX 3 bootstrap block sits at lines 4037-4049 (`if ! command -v node npm`);
     the h3 native test command dispatch (`make verify-roundtrip`) is selected at line 1548
     and executed in the tests cell before that bootstrap block region.

## Conclusion

Blocker LIVE. The newest run already reproduced the defect (repro #6, 2026-12-06, BEFORE the
review date), and the currently deployed harness still provisions no uv and no pre-tests-cell
venv+pip for suites whose declared test command needs them. Row stays ROUTED/deferred; owner
unchanged: h3-qa / ~/.hermes/scripts/bunker-qa.sh.

## What is NOT proven

- No fresh-JIT battery rerun was performed by this tick (unblock requires h3-qa to provision
  uv or a working venv+pip BEFORE the tests cell and rerun the battery with node/npm/uv absent).
- Bootstrap ordering was not re-timestamped from the 12-06 run's raw logs by this tick; the
  ordering proof for repros 1-5 stands as recorded in the row's foreman_note.
