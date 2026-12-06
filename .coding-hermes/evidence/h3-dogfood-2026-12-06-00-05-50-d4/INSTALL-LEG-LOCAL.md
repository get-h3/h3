# h3 dogfood tick 2026-12-06-00-05-50 — delivery 4 (2026-12-06, ~02:00Z / 21:45 local)

Tick: h3-dogfood-2026-12-06-00-05-50 (deliveries 1-3 already recorded; this fire
is delivery 4). Target: /home/kara/get-h3/h3, product HEAD 320e3d0 -> b426e26
(only .coding-hermes records changed; product paths empty).

This delivery ran the ONE arm the earlier fires of this tick left unexecuted: an
EXECUTABLE install + documented Quick Start smoke, in a pristine venv, from the
published PyPI artifacts. Deliveries 2 and 3 argued the fresh-install arm was
"covered" by DF-H3-060 (a COMPLETE historical skip row); the skill says a
completed historical row is not an owner of the gap, and delivery 1's own
bunker-qa battery graded its fresh-install cell with `make verify` (docs/repo
checks only, executes no SDK code). So the arm was still unproven when this
fire started.

## Commands (verbatim) and results

    /usr/bin/python3 -V                                  -> Python 3.14.4
    /usr/bin/python3 -m venv venv                        -> rc=0, 1830 ms
    ./venv/bin/pip install --no-cache-dir hermes-h3-shim -> rc=0, 8702 ms
        Successfully installed ... hermes-h3-shim-0.2.0 (+17 deps)
    ./venv/bin/h3-test --version
        -> h3-test 0.2.0 (h3_shim: .../venv/lib/python3.14/site-packages/h3_shim/__init__.py)
    ./venv/bin/hermes-h3 --version
        -> hermes-h3 0.2.0 (h3_shim: ...)
    ./venv/bin/pip install --no-cache-dir h3-harness-sdk -> rc=0, 4458 ms
        Successfully installed h3-harness-sdk-0.1.6 (+7 deps)
    ./venv/bin/python -m uvicorn h3_harness.examples.echo:app --host 127.0.0.1 --port 9191
        -> /v1/health 200 after 1 s
           {"status":"ok","version":"0.1.5","active_sessions":0,
            "capabilities":["tool_call","llm_call","text","wait","delegate","end"],
            "protocol_version":"1.0","transport":"rest"}
    ./venv/bin/h3-test --endpoint http://localhost:9191   (first process = COLD)

## Battery — run 1 (cold process)

    Target health: version=0.1.5 uptime_seconds=4 active_sessions=0
    H3 Compliance Test Battery v0.2.0
    Target: http://localhost:9191
    Transport: REST
      Health & Protocol                   7/7  PASSED
      Process Basic Flows                 8/8  PASSED
      Decision Types                      6/6  PASSED
      Result Handling                     7/7  PASSED
      Error & Edge Cases                  15/15 PASSED
      Stress & Performance                5/5  PASSED
      TOTAL                               48/48 PASSED
      Duration                            0.42s
      Latency p50/p95                     1.76ms / 59.20ms
    rc=0

## Perf (Step 2b) — measured, not filed

| operation                                  | wall      | internal |
|--------------------------------------------|-----------|----------|
| pip install hermes-h3-shim (no cache, cold) | 8702 ms   | -        |
| pip install h3-harness-sdk (no cache)       | 4458 ms   | -        |
| h3-test run 1 (cold process)                | 703 ms    | 0.42 s, p50 1.76 / p95 59.20 ms |
| h3-test run 2 (warm)                        | 585 ms    | 0.37 s, p50 1.66 / p95 47.44 ms |
| h3-test run 3 (warm)                        | 592 ms    | 0.38 s |

Verdict: NOTHING user-feelable. The whole compliance battery — the product's
headline operation — finishes in well under one second warm, and a cold first
process adds ~0.1 s. No profiler run is justified by these numbers and no PERF
row is filed (a win nobody can feel is not a finding). Install cost is normal
dependency-download time for 18 + 8 wheels.

## Live re-verification of a pending row (no new row filed)

- DF-H3-52 (pending): "SDK 0.1.6 serves itself as version 0.1.5".
  `import h3_harness; h3_harness.__version__` -> `0.1.5`;
  `importlib.metadata.version("h3-harness-sdk")` -> `0.1.6`;
  `/v1/health` reports `"version":"0.1.5"`. REPRODUCES at today's PyPI head.
