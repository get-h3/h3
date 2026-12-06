h3 dogfood tick 2026-12-06-00-05-50 — EPHEMERAL install leg on bunker-mvp (PASS)
Executed 2026-12-06 ~03:15-03:30Z on agent c33ba41f, server bunker-mvp (bunkerd 0.4.0,
private /tmp, 3/50 agents). Lane default host per bunker-qa.sh:133 (SERVER=bunker-mvp).

    bunker spawn --server bunker-mvp --ttl 45m
      -> Agent created: c33ba41f   Expires 2026-12-06T03:31:05Z

  Fresh-host baseline (no venv, no h3 artifacts):
    python3 -V            -> Python 3.12.3
    python3 -m venv -h    -> venv-ok ; /usr/bin/pip, /usr/bin/pip3, /usr/bin/go present
    curl pypi.org/simple/hermes-h3-shim -> HTTP 200

  Install (documented PyPI route, inside the agent):
    python3 -m venv venv                      -> rc=0, 2957 ms
    ./venv/bin/pip install hermes-h3-shim     -> rc=0, 4584 ms
    ./venv/bin/h3-test --version
      -> h3-test 0.2.0 (h3_shim: /home/bunker-c33ba41f/venv/lib/python3.12/site-packages/h3_shim/__init__.py)
    ./venv/bin/pip install h3-harness-sdk     -> h3-harness-sdk 0.1.6

  Serve + battery (the server is started in ONE exec and the battery runs in a
  SEPARATE exec, so a PASS cannot be a same-shell artifact):
    setsid nohup ./venv/bin/python -m uvicorn h3_harness.examples.echo:app \
        --host 127.0.0.1 --port 9191 --log-level warning &
    curl /v1/health -> 200 {"status":"ok","version":"0.1.5",...}

    ./venv/bin/h3-test --endpoint http://127.0.0.1:9191
      Target health: version=0.1.5 uptime_seconds=184 active_sessions=0
      Health & Protocol 7/7 | Process Basic Flows 8/8 | Decision Types 6/6
      Result Handling 7/7 | Error & Edge Cases 15/15 | Stress & Performance 5/5
      TOTAL 48/48 PASSED   Duration 0.63s   p50/p95 3.12ms / 91.34ms
      rc=0 cold_ms=955
      (uptime_seconds=184 proves the harness outlived the exec that spawned it)

  Teardown:
    bunker destroy c33ba41f -> "Agent c33ba41f destroyed.", local SSH key removed
    bunker list --server bunker-mvp | grep -c c33ba41f -> 0

VERDICT: the fresh-host install claim HOLDS — a bare Debian-like agent with only
system python3 installs the published artifacts and passes the full 48-test
battery in 0.63 s. Nothing user-feelable: no PERF row.
