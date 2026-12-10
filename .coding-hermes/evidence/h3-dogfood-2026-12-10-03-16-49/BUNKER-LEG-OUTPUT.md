# Fresh bunker leg — captured stdout (dogfood tick h3-dogfood-2026-12-10-03-16-49)

Host: `bunker-mvp`, agent `add3a969`, spawned `bunker spawn --server bunker-mvp --ttl 1h`
(expires 2026-12-10T04:28:31Z), destroyed after the run; `bunker list --server bunker-mvp` shows
the agent absent. These blocks are the tool's captured stdout, labelled as such — no reconstruction.

## 1. Toolchain probe + install leg attempt 1 (script upload mangled a nested quote; disclosed)

```
== toolchain ==
Linux bunker-mvp 6.8.0-142-generic #142-Ubuntu SMP PREEMPT_DYNAMIC Wed Sep  2 14:24:27 UTC 2026 x86_64 x86_64 x86_64 GNU/Linux
Python 3.12.3
sh: 1: node: not found
sh: 1: npm: not found
git version 2.43.0
/dev/sda1       150G  105G   40G  73% /home
```

## 2. Install leg attempt 2 (venv + PyPI, then the harness start died on the same quoting bug)

```
== toolchain ==
Python 3.12.3
git version 2.43.0
node: ABSENT
go version go1.22.2 linux/amd64
== venv ==
venv_ms=1966
== pip install ==
pip_rc=0 pip_ms=807
h3-test 0.2.0 (h3_shim: /home/bunker-add3a969/leg-venv/lib/python3.12/site-packages/h3_shim/__init__.py)
sdk_dist 0.1.6 module_version 0.1.5
```

`h3-test` 0.2.0 and `h3-harness-sdk` 0.1.6 install from PyPI on a fresh agent in under a second of pip
time (registry cache warm). DF-H3-52 reproduces here: the distribution is 0.1.6 while the module
reports 0.1.5.

## 3. Harness + battery (files copied with `bunker cp`, then executed)

```
== start harness ==
harness_pid=3961186
cold_start_ms=449 ready=1
{"status":"ok","version":"0.1.5","active_sessions":null,"capabilities":["tool_call","llm_call","text","wait","delegate","end"],"degraded_reason":null,"error":null,"protocol_version":"1.0","transport":"rest","uptime_seconds":0}
== battery ==
battery_rc=1 battery_ms=858

H3 Compliance Test Battery v0.2.0
Target: http://127.0.0.1:29191
Transport: REST

  Health & Protocol                   7/7  ✅ PASSED
  Process Basic Flows                 7/8  ❌ FAILED
  Decision Types                      6/6  ✅ PASSED
  Result Handling                     7/7  ✅ PASSED
  Error & Edge Cases                 12/15  ❌ FAILED
  Stress & Performance                5/5  ✅ PASSED
  TOTAL                               44/48  FAILED
  Duration                            0.52s
  Latency p50/p95                     2.40ms / 71.71ms
== teardown ==
port_closed
```

## 4. The four failures, by name (`--json`, parsed on the agent)

```
total 48 fails 4
- process_preserves_history | Process Basic Flows | history shrank: 4 -> 0
- cancel_unknown_session | Error & Edge Cases | Expected 404, got 200
- session_not_found | Error & Edge Cases | Expected 404, got 200
- session_get_after_process | Error & Edge Cases | missing started_at (ISO-8601 required)
```

## 5. Control on the same venv — the SDK's own echo example

```
{"module": "h3_harness.examples.echo", "port": 19203, "ready": true, "rc": 0, "total": 48, "fails": []}
{"module": "h3_harness.examples.minimal", "port": 19204, "ready": false}
```

`examples.echo` = 48/48 on the shipped battery. `examples.minimal` ignores the argv port and binds
8000 (`minimal.py` hardcodes `port=8000` while `echo.py`'s `_server_port()` reads argv) — recorded in
the row reasoning as an observation, not filed.

Fresh-agent note: this host has **python3 and go, no node/npm**, so the TypeScript arm cannot run on a
bare fleet box without provisioning Node — which is why the TS arm was measured on the control host
and the fresh-host leg used the Python path.
