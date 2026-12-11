# H3 Integration Guide — Wiring an Existing Agent System

H3 (Hermes Harness Hooks) is a **brain-swap protocol**: your existing agent
system (OpenCode, CrewAI, LangChain, Consensus, or any custom loop) becomes
the *brain* of Hermes. Hermes stays the *body* — messaging platforms,
tool execution, memory, session routing — and delegates every thinking step
to your agent over plain HTTP.

This guide is for integrators who already HAVE an agent system and want to
wire it into Hermes. It covers the harness side: exposing your agent as an
H3 endpoint, translating its decisions into H3's Decision envelope, and
proving compliance with the 48-test battery.

If you instead want to install and manage the Hermes side (registering
harnesses, routing sessions, the `hermes-h3` CLI), see the shim's own
[integration guide](https://github.com/get-h3/shim/blob/main/docs/integration.md).

## 1. The contract in one picture

```
user message ──► Hermes (body) ──► shim loop ──► YOUR AGENT (brain, HTTP)
                     ▲                              │
                     └────── result/tools ──────────┘
```

Your agent exposes six REST endpoints (OpenAPI source of truth:
`get-h3/protocol` → `h3-protocol.yaml`):

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/v1/health` | GET | Liveness + capabilities. Hermes health-checks this every 30 s. |
| `/v1/process` | POST | Give the agent a user message + context; it returns a `Decision`. |
| `/v1/result` | POST | Report the outcome of the previous decision (tool output, LLM text). |
| `/v1/cancel` | POST | Abort a running session. |
| `/v1/sessions/{session_id}` | GET | Session metadata (`session_id`, `started_at`, `last_active`, `turn_count`, `status`); 404 for an unknown session. |
| `/v1/sessions/{session_id}` | DELETE | Tear down a session's server-side state. |

Any language works. The protocol is JSON over HTTP; the SDKs below generate
the types and provide a `Harness` interface + HTTP server so you only
implement the decision logic.

## 2. Step 1 — register your harness endpoint

Health payload (`GET /v1/health`) — the four fields are REQUIRED; exit code
2 from `h3-test` means exactly one of them was missing or malformed:

```json
{
  "status": "ok",
  "version": "1.0.0",
  "transport": "rest",
  "protocol_version": "1.0",
  "capabilities": ["text", "tool_call", "llm_call"]
}
```

`capabilities` lists the Decision types your agent can emit (see §3). The
minimal compliant harness is `["text"]`.

## 3. Step 2 — translate your agent's decisions into the Decision envelope

`POST /v1/process` carries the turn:

```json
{
  "session_id": "s_abc123",
  "message": {"role": "user", "content": "Deploy the auth endpoint to staging",
              "timestamp": "2026-09-18T14:00:00Z"},
  "identity": {"platform": "telegram", "chat_id": "-1003310984808",
               "thread_id": "84802", "user_name": "Bane", "user_id": "6849342682"},
  "context": {
    "history": [{"role": "user", "content": "..."}, {"role": "assistant", "content": "..."}],
    "tools": [{"name": "terminal", "description": "Execute shell commands", "parameters": {}}],
    "models": [{"name": "deepseek-v4-pro", "provider": "deepseek-foreman", "context_window": 128000}],
    "memory": "Last deployment used Docker Compose.",
    "config": {"max_iterations": 50, "timeout_seconds": 600},
    "session_state": {"turn_count": 4, "total_tool_calls": 3, "total_llm_calls": 2,
                      "cost_so_far": 0.0156, "started_at": "2026-09-18T13:55:00Z"}
  }
}
```

Every field list above is enforced by the JSON Schemas in `get-h3/protocol`
→ `schemas/v1/` (`process-request.json` + `common.json`); this example is
validated against them. A payload that omits a required field (for example
`message.timestamp`) is schema-invalid: a schema-validating harness rejects it,
while the bundled echo examples are laxer and may accept it silently.

Your agent replies with a `Decision` — a discriminator + `decision_id`
(both REQUIRED) plus the type-specific payload:

`decision_id` is a plain string per the protocol schema, but the TypeScript SDK validates
RFC 4122 UUIDs — emit a UUID (`uuid4()` / `crypto.randomUUID()`) so the same decision
is accepted by every SDK.

| `decision` | Payload | Meaning |
|------------|---------|---------|
| `text` | `text: {content, finished}` | Produce (streamed) reply text. `finished:false` = more text coming. |
| `tool_call` | `tool_call: {name, params}` | Ask Hermes to run a tool from `context.tools` and send the result back via `/v1/result`. |
| `llm_call` | `llm_call: {model, prompt, ...}` | Ask Hermes to run an LLM call (e.g. for small sub-tasks). |
| `wait` | `wait: {reason, ...}` | Pause the session (human approval, long-running work). |
| `delegate` | `delegate: {target, prompt}` | Hand the turn to another agent/harness. |
| `end` | `end: {reason, summary}` | Terminate the session. `reason` is `task_complete` or `task_failed`. |

Minimal text decision:

```json
{
  "decision": "text",
  "decision_id": "194854c3-ac0d-4f67-96a9-9a0a1c359597",
  "history": [{"role": "user", "content": "..."},
              {"role": "assistant", "content": "..."},
              {"role": "user", "content": "Deploy the auth endpoint to staging"}],
  "text": {"content": "Found the issue in auth.go:142 — missing JWT expiry check.", "finished": false}
}
```

`history` is part of every decision, not just text: echo the request's
`context.history` back (plus the turn you just appended) and never return a
shorter list. An **absent** `history` reads as `[]` and fails the battery's
`test_2_8_process_preserves_history` check — `history` is optional in the JSON
Schema but required in practice (§5.1). Provenance is on the decision, not on the
request: a harness that omits `history` here passes a hand-rolled curl test and
still scores 47/48 (the omission costs exactly the one
`test_2_8_process_preserves_history` check).

## 4. Step 3 — wire the session loop

The shim drives the loop; your agent just answers it:

1. Hermes POSTs the user message to `/v1/process`.
2. Your agent returns a `Decision`.
3. Hermes executes it locally (tool call, LLM call, text delivery, …).
4. Hermes POSTs the outcome to `/v1/result`:

```json
{
  "session_id": "s_abc123",
  "decision_id": "dba151bd-5558-4e7f-af34-65f960b22cf2",
  "result": {
    "type": "tool_result",
    "tool_name": "terminal",
    "data": {"output": "✓ Auth endpoint deployed", "exit_code": 0},
    "duration_ms": 2843,
    "success": true
  }
}
```

5. Your agent inspects the result, returns the next `Decision`… repeat until
   you return `decision: "end"`.

The loop enforces a hard iteration cap (default 50) so a misbehaving harness
cannot spin forever, and propagates cancellation through `/v1/cancel`.

One property of the loop is worth knowing before you debug it: the Python and
TypeScript SDK routers treat an **exception raised inside your handler** as a
decision, not as a failure. With Python's default `debug_errors=False` — and
unconditionally in the TypeScript router — an `on_process` / `on_result`
exception is masked as

```json
{"decision":"end","decision_id":"...","end":{"reason":"error","summary":"<exception text>"}}
```

returned **with HTTP 200** — so a client that reads only `.decision` sees a
normal, protocol-compliant end and the bug is invisible unless you log
`end.summary`. Set `debug_errors=True` on the Python router while developing and
the same exception propagates as a real HTTP 500 with a traceback. (The Go SDK
behaves differently: a panicking handler is recovered as an HTTP 500 with
`"code": "INTERNAL_ERROR"`, not as an `end`/`error` decision.)

### 4.1 Worked example — the live round trip (curl)

The transcript below was captured against the Go reference harness
(`sdk-go/examples/echo`), so every response is copied verbatim and the field
names are exactly what an integrator sees. The echo harness ends a session once
it has seen two `/v1/result` calls, so the session fetched below — after one
process turn and one result — is still `active`. The battery's own assertions on
the same lifecycle, including the 404 for an unknown session, are in §5.1.

Start the reference harness (`:9191`; `PORT` overrides the address) and wait for
its log line:

```bash
cd sdk-go/examples/echo && go run .
# h3 echo harness listening on :9191 (set PORT to override)
```

Liveness (`GET /v1/health`) — the payload doubles as the capability declaration
described in §2:

```bash
curl -s http://localhost:9191/v1/health
{"status":"ok","version":"1.0.0","transport":"rest","protocol_version":"1.0","uptime_seconds":9,"active_sessions":0,"capabilities":["text"]}
```

The `uptime_seconds` and `active_sessions` values are volatile (changing with the process and live sessions), so the numbers shown are illustrative while the key set is exact.

First turn (`POST /v1/process`) — carries the user message and returns a
`Decision` (§3), here a `text` decision:

```bash
curl -s -X POST http://localhost:9191/v1/process \
  -H 'Content-Type: application/json' \
  -d '{"session_id":"s_walkthrough_01","message":{"role":"user","content":"hello from the integration guide","timestamp":"2026-09-18T14:00:00Z"},"identity":{"platform":"cli","chat_id":"local"},"context":{"history":[],"tools":[],"models":[],"config":{"max_iterations":50,"timeout_seconds":600},"session_state":{"turn_count":0,"total_tool_calls":0,"total_llm_calls":0,"cost_so_far":0,"started_at":"2026-09-18T14:00:00Z"}}}'
{"decision":"text","decision_id":"echo-001","history":[],"text":{"content":"Echo: hello from the integration guide","finished":true}}
```

> The Go reference encoder omits `history` from the JSON when the list is empty
> (`omitempty`), so a live `curl` against `sdk-go/examples/echo` shows no
> `history` key on a first turn (`context.history` is `[]`). The field is still
> part of the contract: send a non-empty `context.history` and the same harness
> returns those entries verbatim (§3); SDKs that validate treat an absent key as
> `[]`, which is what fails `test_2_8_process_preserves_history` when it is
> missing on a populated history.

Report the outcome (`POST /v1/result`) — the decision the harness returned is
keyed by `decision_id`, and the response is itself the next decision:

```bash
curl -s -X POST http://localhost:9191/v1/result \
  -H 'Content-Type: application/json' \
  -d '{"session_id":"s_walkthrough_01","decision_id":"echo-001","result":{"type":"text_sent","success":true}}'
{"decision":"text","decision_id":"echo-002","text":{"content":"Result received: echo-001","finished":true}}
```

Session metadata (`GET /v1/sessions/{session_id}`) — `turn_count` counts the
process and result turns, and `current_decision` is the decision awaiting
delivery:

```bash
curl -s http://localhost:9191/v1/sessions/s_walkthrough_01
{"session_id":"s_walkthrough_01","started_at":"2026-09-18T17:18:59-05:00","last_active":"2026-09-18T17:18:59-05:00","turn_count":2,"status":"active","current_decision":"echo-002","current_decision_type":"text"}
```

Teardown (`DELETE /v1/sessions/{session_id}`) — what the shim sends when a
session ends; the session's server-side state is gone afterwards:

```bash
curl -s -X DELETE http://localhost:9191/v1/sessions/s_walkthrough_01
{"terminated":true,"session_id":"s_walkthrough_01"}
```

Unknown session — a `GET` for a session that never existed, and for the one
deleted above, answers the same 404 with a machine-readable error code:

```bash
curl -s -i http://localhost:9191/v1/sessions/no-such-session
HTTP/1.1 404 Not Found
Content-Type: application/json
Date: Fri, 18 Sep 2026 22:18:59 GMT
Content-Length: 86

{"error":{"code":"SESSION_NOT_FOUND","message":"session not found: no-such-session"}}
```

Stop the harness (Ctrl-C) when the walkthrough is done — killing the process
frees `:9191` for the `h3-test` run in §5.

### 4.2 `/v1/result` and `on_result`

`POST /v1/result` is the other half of every turn, and it does **not** carry the
envelope `/v1/process` carries. The request body has exactly three fields — and
nothing else:

| Field | Type | Meaning |
|-------|------|---------|
| `session_id` | string | The session this result belongs to. |
| `decision_id` | string | The `decision_id` of the decision being reported on — this is what keys the result to the turn. |
| `result` | object | The outcome. `type` and `success` are REQUIRED; `tool_name`, `data` (an object whose contents vary by `type`) and `duration_ms` are optional. `type` is one of `tool_result`, `llm_response`, `text_sent`, `delegate_result`, `wait_timeout`, `error`. |

There is **no `context` and no `history`** here: the schema
(`get-h3/protocol` → `schemas/v1/result-request.json`) requires exactly those
three fields and defines nothing else, and the SDK type matches it —
`ResultRequest(decision_id, result, session_id)`. Your handler sees one outcome,
not the conversation. A handler copied from `on_process` breaks on the first
result turn: `req.context` raises `AttributeError: 'ResultRequest' object has no
attribute 'context'` — and with the SDK's default router settings that
AttributeError is masked as an HTTP 200 `end(reason="error")` (see §4), so the
session looks like it finished cleanly while nothing worked.

**The result payload arrives as a plain dict.** The SDK exports a typed
`ResultPayload` model, but the router never constructs it — `req.result` is the
raw `dict[str, Any]` off the wire. Attribute access does not read it, and it
fails *silently* in the form people reach for:

```python
async def on_result(self, req):
    # WRONG — req.result is a dict, there is no typed object behind it:
    #   req.result.success                    -> AttributeError: 'dict' object
    #                                            has no attribute 'success'
    #   getattr(req.result, "success", False) -> False    (no error anywhere!)
    #   JavaScript/TypeScript: req.result.success -> undefined  (falsy, no throw)
    ok = getattr(req.result, "success", False)   # silently False even when it is True

    # RIGHT — read it as a mapping, and treat a missing key as missing:
    raw = req.result
    ok = raw.get("success", False)
    tool = raw.get("tool_name")
    data = raw.get("data") or {}
```

Measured, not theoretical: a harness that checked
`getattr(req.result, "success", False)` reported "Deploy had failures" about a
deployment that succeeded, with no exception and nothing in any log. If you want
the typed view, build it yourself — `ResultPayload(**req.result)` — and handle
the validation error when a field is absent.

#### Worked example — a two-tool chain

The sequence below is verbatim from a scratch two-tool chain harness built on
the Python SDK's `BaseHarness` (same shape as
`sdk-python/src/h3_harness/examples/*.py`). The pattern is always
`process` → `tool_call` → `result` → `tool_call` → `result` → `end`; each
request body here is valid against `schemas/v1/result-request.json` and each
response against `schemas/v1/decision.json`.

Turn 1 — `POST /v1/process` (the §3 envelope, with `context.tools` listing
`terminal`) answers with the first tool call. Note `params`, not `arguments`,
and the UUID `decision_id` the SDK generates:

```json
{"decision":"tool_call","decision_id":"4f5b5a0e-a630-4cfa-9e19-4588134f65a4","history":[],"tool_call":{"name":"terminal","params":{"command":"cd /app/auth && docker compose up -d"},"reasoning":"Deploy the auth endpoint to staging"}}
```

Turn 2 — Hermes runs the tool and reports the outcome, keyed by that
`decision_id`:

```json
{"session_id":"s_probe_chain_02","decision_id":"4f5b5a0e-a630-4cfa-9e19-4588134f65a4","result":{"type":"tool_result","tool_name":"terminal","data":{"output":"auth-1 deployed\n","exit_code":0},"duration_ms":2843,"success":true}}
```

The response *is* the next decision — a second `tool_call`:

```json
{"decision":"tool_call","decision_id":"0ccc8178-a0b8-4534-922b-288736df4e95","history":[],"tool_call":{"name":"terminal","params":{"command":"make smoke-test"},"reasoning":"Verify the deployment before finishing"}}
```

Turn 3 — report that result the same way:

```json
{"session_id":"s_probe_chain_02","decision_id":"0ccc8178-a0b8-4534-922b-288736df4e95","result":{"type":"tool_result","tool_name":"terminal","data":{"output":"12 passed\n","exit_code":0},"duration_ms":1105,"success":true}}
```

and the harness ends the session:

```json
{"decision":"end","decision_id":"9e0dc3c3-5a3b-487d-8d98-dffa6b894940","history":[],"end":{"reason":"task_complete","summary":"deployed and smoke-tested"}}
```

`history` is empty on the decisions returned from `on_result`: the echo rule in
§4.1 applies to `on_process`, which is the only handler that receives
`context.history`.

The handler side of that chain, in outline — the signature to implement, and the
dict-safe read of the result:

```python
class ChainHarness(BaseHarness):
    async def on_result(self, req):          # ResultRequest: session_id, decision_id, result
        raw = req.result                     # plain dict — never a ResultPayload
        if raw.get("type") == "tool_result" and not self._second_pass:
            self._second_pass = True
            return Decision(
                decision=DecisionType.TOOL_CALL,
                tool_call=ToolCall(name="terminal", params={"command": "make smoke-test"}),
            )
        return Decision(
            decision=DecisionType.END,
            end=End(reason=EndReason.TASK_COMPLETE, summary="deployed and smoke-tested"),
        )
```

## 5. Step 4 — prove compliance: `h3-test`

Install the shim from PyPI — `hermes-h3-shim` is published, so the
package install is the primary path. Use a virtual environment: on PEP 668
managed Pythons (Ubuntu 24.04+, Debian 12+) a bare `pip install` fails with
externally-managed-environment:

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install hermes-h3-shim
```

Installing from source is the fallback — for a commit that is not in a release
yet, or for local development of the shim itself:

```bash
git clone https://github.com/get-h3/shim && cd shim
python3 -m venv .venv && source .venv/bin/activate
pip install -e .
```

> **`python3 -m venv` fails with `ensurepip is not available`?** That host has no
> python3-venv package (and no sudo to `apt install python3-venv`). Create the venv
> without pip, then bootstrap pip into it:
>
> ```bash
> python3 -m venv --without-pip .venv
> curl -sS https://bootstrap.pypa.io/get-pip.py -o /tmp/get-pip.py
> .venv/bin/python /tmp/get-pip.py
> .venv/bin/pip install hermes-h3-shim   # or: -e .  (the source fallback)
> ```

`pip install hermes-h3-shim` (or the source fallback `pip install -e .`) writes
the two console scripts — `h3-test` and `hermes-h3` — into that venv's `bin/`.
Activation is **shell-local**: it adds them to PATH for the current shell only,
so a fresh terminal (or a shell opened before the install) has neither and fails
with `h3-test: command not found`. There is no global install — pip writes both
scripts into the venv you chose, never onto the system PATH. In a new shell pick
one of the three, all equivalent:

```bash
source .venv/bin/activate                            # re-activate (run from the venv's directory)
export PATH="/path/to/shim/.venv/bin:$PATH"          # or export the venv's bin dir once per shell
/path/to/shim/.venv/bin/h3-test --endpoint http://localhost:9191   # or call the script by path
```

Then run the 48-test compliance battery (6 categories — exact
`--categories` names: health, process, decisions, results, errors, stress)
against your harness:

```bash
h3-test --endpoint http://localhost:9191          # human-readable
h3-test --endpoint http://localhost:9191 --json   # machine-readable
```

| Exit | Meaning |
|------|---------|
| `0` | Compliant — the target is an H3 endpoint and all 48 checks passed. |
| `1` | Compliance failure — the target answered `/v1/health` correctly but some protocol checks failed. Fix the harness (run with `--json` for per-test detail). |
| `2` | NOT an H3 endpoint — connection refused, non-JSON body, HTTP ≥ 400, or a `/v1/health` payload missing required fields. This is not a protocol regression: check the URL and that the harness is running. |

The SDK echo examples are battery-passing reference implementations — if
your harness fails a check, diff your payloads against theirs.

### 5.1 Conventions the battery enforces

The battery is a black-box HTTP probe, but several of its checks key off the
*phrasing* of the message it sends and the *lifecycle* of the session it
creates — not only your status codes. A harness that is otherwise
protocol-correct can still fail them. Implement these deliberately; they are
the behaviours the battery asserts, quoted from the shipped source.

References are to named symbols in the shipped battery
(`get-h3/shim` → `src/h3_shim/test_battery.py`, 48 tests — the count is pinned
by the `EXPECTED_TEST_COUNT` constant) and to the CLI
(`get-h3/shim` → `src/h3_shim/cli.py`). Test references use the battery's own
test-method names (`test_<category>_<n>_<slug>`), so they survive line drift.

**Unfinished-text trigger**

- The battery sends exactly `"Just start a thought, do not finish it yet."` —
  in `test_2_4_process_text_finished_false` (the same string is sent again by
  the cancel test, `test_5_9_cancel_mid_processing`).
- It asserts the reply is a `text` decision whose `text.finished` is `false` —
  `test_2_4_process_text_finished_false`.
- Trigger detection is a **substring check on the message content**: the prompt
  contains both `"do not finish"` and `"start a thought"`, so matching either
  one is sufficient. The battery never sends `"incomplete"` or `"partial"` —
  those two extra keywords exist only in the TypeScript echo example's
  heuristic (`sdk-typescript/src/examples/echo.ts:23-28`), not in the battery.
- ⚠️ The test **skips and passes** when your harness answers that prompt with a
  non-`text` decision such as `end` — the skip branch of
  `test_2_4_process_text_finished_false`. It fails only
  when the answer *is* `text` and `finished` is not `false` (the same test's
  `Expected finished=false` branch). So
  `finished=false` is required of harnesses that answer this prompt with text;
  it is not a hard failure for every harness.

**Finished-text counterpart**

- `"Give me the final answer in one short sentence."` — sent by
  `test_2_5_process_text_finished_true`.
- It must come back as a `text` decision with `finished: true` —
  `test_2_5_process_text_finished_true` (same skip rule as test 2.4).
- These two prompts are the battery's only phrasing-sensitive pair: a hardcoded
  `finished: true` fails 2.4 and a hardcoded `finished: false` fails 2.5.

**Multi-turn continuation contract**

- **`/v1/result` must accept the decision your harness returned.** The battery
  posts seven result types — `tool_result` (success and failure),
  `llm_response`, `text_sent`, `delegate_result`, `error`, `wait_timeout` —
  keyed by `decision_id`, and requires a response below HTTP 400
  (`test_4_4_result_text_sent`; `test_4_6_result_error`, where
  any non-5xx passes). An unreachable result endpoint fails the test
  (`Result endpoint unreachable` branch of test 4.4).
- **A `/v1/result` response may itself be the next decision.** The battery stops
  its round-trip loop early when the response carries `decision: "end"` —
  `test_6_3_loop_convergence` and `test_3_6_decision_end`.
- **The battery does not post `/v1/result` after the "do not finish" prompt.**
  What it asserts after unfinished text is the **cancel path**: test 5.9
  creates a session with that prompt specifically to keep the session in flight
  (`test_5_9_cancel_mid_processing`) and then requires `POST /v1/cancel` → 200 for
  that session. If your harness treats an unfinished turn as
  "done" and discards the session, cancel answers 404 and the test fails — the
  source comment in `test_5_9_cancel_mid_processing` names exactly this failure mode ("a
  non-streaming session completes in <1ms and can be purged before the cancel
  lands, causing an intermittent 404 race").
- **Unknown sessions must 404.** `POST /v1/cancel` for a session that never
  existed must return 404 (any 4xx accepted) —
  `test_5_9b_cancel_unknown_session`;
  `GET /v1/sessions/{unknown}` must return 404 or 405 —
  `test_5_10_session_not_found`. A session
  that just accepted a process call must still be retrievable: 200, the echoed
  `session_id`, and an ISO-8601 `started_at` —
  `test_5_12_session_get_after_process`.
- **Turn-to-turn state.** Ten consecutive `/v1/process` calls on one
  `session_id` must each return 200 — `test_2_6_process_multiple_turns`; two
  sessions must not bleed state into each other
  (`test_2_7_process_session_isolation`); and each decision should
  echo a top-level `history` list that does not shrink relative to the
  request's `context.history` (`test_2_8_process_preserves_history` — an absent
  `history` reads as `[]` and fails).
- **Not ending is not a failure.** 5.11 and 6.3 soft-pass when a session never
  reaches `end` (`test_5_11_session_status_completed`,
  `test_6_3_loop_convergence`) — but when your
  harness *does* emit `end`, `end.reason` must be one of `task_complete`,
  `user_requested`, `error`, `timeout`, `rate_limited`, `cancelled`
  (the valid-reasons list asserted by `test_3_6_decision_end`).
- **Timing budgets.** `/v1/health` under 500 ms (`test_1_6_health_latency`), each
  `/v1/process` under 5 s (`test_6_4_decision_latency`), 50 process calls
  inside 10 s (`test_6_2_rapid_process_calls`); the client's per-request
  ceiling is the battery's `H3TestBattery.PER_TEST_TIMEOUT_S` constant (10 s).

**Where the normative text lives.** The protocol-level statements of these
conventions are [specs/02 §4](https://github.com/get-h3/h3/blob/main/specs/02-Protocol-Specification.md)
(`finished` doubles as the streaming marker; the battery convention is spelled
out at `specs/02-Protocol-Specification.md:268`) and
[specs/05 §3](https://github.com/get-h3/h3/blob/main/specs/05-Test-Battery.md) (test 2.4 at
`specs/05-Test-Battery.md:76`, the compliance conventions at `:82-85`). This
subsection is the integrator-side summary of what the shipped battery does
when you run it.

**Spec links point to GitHub by design** — the published site (get-h3.github.io/h3) serves only `docs/`, so spec references are out-of-repo URLs; the repo's own links guard validates README and specs/index links, and a CI link check over the docs/ Pages artifact to catch this whole class of dead link is proposed but not yet installed.

**Running it, and the exit code.** `h3-test --endpoint http://localhost:9191`
(add `--json` for a machine-readable report). The process exits with exactly
one of three codes, defined in `shim/src/h3_shim/cli.py`:

| Exit | Meaning | Source |
|------|---------|--------|
| `0` | Compliant — the target is an H3 endpoint and every check passed. | `_run_battery()` in `cli.py` returns `0 if report.all_passing else 1`; epilog in `main()` |
| `1` | Compliance failure — the target answered `/v1/health` correctly but protocol checks failed. | `_run_battery()` (all_passing false); epilog in `main()` |
| `2` | NOT an H3 endpoint — connection refused, non-JSON body, HTTP ≥ 400, or a `/v1/health` payload missing required fields (the `NotH3EndpointError` branch of `_run_battery()`). Also returned for an unknown `--categories` token (the `category_token()` validation loop in `_run_battery()`). | `_run_battery()` |

**The 6 categories and their counts.** Health & Protocol 7, Process Basic Flows
8, Decision Types 6, Result Handling 7, Error & Edge Cases 15, Stress &
Performance 5 — 48 total. The categories are registered in the battery's
single `CATEGORIES` dict (token → display label); the total is pinned by the
`EXPECTED_TEST_COUNT` constant.

### 5.2 Integrator CLI flag reference

Every flag the integrator-facing CLI actually exposes, verified against
`hermes-h3 <cmd> --help` and `h3-test --help` (shim `cli.py` is the source of
truth; if this table drifts, the `--help` output wins).

**`h3-test`** (legacy argparse entry point; same battery as `hermes-h3 test`):

| Flag | Meaning |
|------|---------|
| `--endpoint URL` | Required. H3 harness endpoint (e.g. `http://localhost:9191`). |
| `--json` | Machine-readable JSON report only. |
| `--categories LIST` | Comma-separated subset — protocol tokens (`health,process,decisions,results,errors,stress`) or the display labels the battery prints (e.g. `"Stress & Performance"`). Unknown token → exit 2. |
| `--expect-fresh` | Refuse to run when the target's `/v1/health` uptime exceeds 300s (stale co-tenant harness guard); exits 1 before the first test. |
| `--version` | Show version and package install path, then exit. |

Exit codes: `0` compliant · `1` compliance failure · `2` not an H3 endpoint
(full table in §5 above).

**`hermes-h3`** (Click group; `--config FILE` is available on the group and on
every subcommand — overrides `$HERMES_H3_CONFIG`, default `~/.hermes/h3/config.yaml`):

| Command | Flags | Meaning |
|---------|-------|---------|
| Group-level | `--version` | Show version and package install path, then exit. Group-level only — each of the nine subcommands (`install`, `list`, `pre-update-check`, `route`, `scaffold`, `test`, `uninstall`, `use`, `verify`) refuses `--version` with "Error: No such option '--version'". |
| `list` | `--config FILE` | List harnesses known to the config. |
| `install [NAME]` | `--name TEXT` | Harness name (alias for the positional `NAME`). |
| | `--endpoint URL` | Required. Harness endpoint URL. |
| | `--transport TEXT` | Transport protocol; only `rest` is implemented (default `rest`). |
| | `--timeout-ms INT` | Default request timeout in milliseconds (default 30000). |
| | `--set-default / --no-set-default` | Promote this harness to `default_harness`. |
| `verify [NAME]` | `-h/--harness TEXT` | Named harness from config (default: `default_harness`); ignored when positional `NAME` is given. |
| | `--endpoint URL` | Override endpoint URL (skips config lookup). |
| | `--fallback` | Also test the native fallback path — show what happens when the harness is unreachable and native is available. |
| `test` | `-h/--harness TEXT` | Named harness from config. |
| | `--endpoint URL` | Override endpoint URL. |
| | `--json` | Emit JSON report. |
| | `--categories LIST` | Same subset syntax as `h3-test`. |
| | `--expect-fresh` | Same stale-harness guard as `h3-test`. |
| `uninstall NAME` | `--config FILE` | Remove a harness from the config. |
| `route` | `--session TEXT` | Show only the binding for this session id (or name the session for `--set-harness`/`--remove`). |
| | `--set-harness NAME` | Bind `--session` to harness NAME and persist to the config file. |
| | `--remove` | Delete `--session`'s binding from the config file. |
| `use NAME` | — | Set the default harness (positional only). |
| `scaffold` | `--config FILE` | Override config path (default: `$HERMES_H3_CONFIG` or `~/.hermes/h3/config.yaml`). |
| | `--force` | Overwrite an existing config file or project directory. |
| | `--lang [go|py|ts|python|typescript]` | Generate a complete harness project for the given language (go, py, ts; python/typescript aliases accepted) in a new `h3-harness-<canonical-lang>/` subdirectory — the directory is named after the canonical code: go → `h3-harness-go/`, py/python → `h3-harness-py/`, ts/typescript → `h3-harness-ts/`. Without `--lang`, an empty config skeleton is written instead. |
| | `--output-dir DIRECTORY` | Parent directory under which the new project is created.  [default: (current directory)] |
| `pre-update-check TARGET_VERSION` | `--versions-yaml FILE` | Path to `versions.yaml` (default: bundled package data, falls back to the protocol repo in a monorepo checkout). |

## 6. SDKs and scaffolding

| SDK | Install | Echo example (reference, passes 48/48) |
|-----|---------|----------------------------------------|
| Go | `go get github.com/get-h3/sdk-go` | `sdk-go/examples/echo` → `go run .` on :9191 |
| Python | `pip install h3-harness-sdk` (source fallback: `pip install git+https://github.com/get-h3/sdk-python`) | `sdk-python/src/h3_harness/examples/echo.py` |
| TypeScript | `npm install github:get-h3/sdk-typescript` | `sdk-typescript/src/examples/echo.ts` |

Or scaffold a fresh harness project:

```bash
hermes-h3 scaffold --lang go     # or py / ts
cd h3-harness-go && go mod tidy && go run .
```

> `hermes-h3` is the same venv console script as `h3-test` — in a fresh shell see
> the three invocation forms in §5 (re-activate, PATH export, or the explicit
> `/path/to/shim/.venv/bin/hermes-h3` path) before running this block.

> **Echo, then scaffold — one at a time.** Both Go quick-start targets (echo
> example and fresh scaffold) default to `:9191`; stop one (Ctrl-C) before
> starting the other, or the second fails with `listen tcp :9191: bind: address
> already in use`. All four targets honor `PORT` — Go echo, Go scaffold, py
> scaffold, and ts scaffold alike — e.g. `PORT=9291 go run .` for either Go
> target, `PORT=9291 python main.py` for the py scaffold, or `PORT=9291
> npm run dev` for the ts scaffold; stop the first harness or give the second
> a different port.

Each SDK implements the `Harness` interface (Go: 5 methods — `OnProcess`,
`OnResult`, `OnCancel`, `OnSessionTerminate`, `Health`); you implement those
methods over your existing agent loop and the HTTP server, middleware,
routing, and type generation are handled for you.

## 7. Next steps

- **Full protocol spec**: `get-h3/protocol` → `h3-protocol.yaml` (OpenAPI 3.1) + `schemas/v1/`
- **Specs**: [`specs/02-Protocol-Specification.md`](https://github.com/get-h3/h3/blob/main/specs/02-Protocol-Specification.md), [`specs/04-SDK-Libraries.md`](https://github.com/get-h3/h3/blob/main/specs/04-SDK-Libraries.md), [`specs/05-Test-Battery.md`](https://github.com/get-h3/h3/blob/main/specs/05-Test-Battery.md), [`specs/06-Hermes-Core-Integration.md`](https://github.com/get-h3/h3/blob/main/specs/06-Hermes-Core-Integration.md)
- **Hermes-side wiring** (config, session routing, circuit breaker): shim `docs/integration.md`
- **Live example end to end**: `docs/dogfood/2026-08-02-integration.md`

## 8. Cross-repo round-trip CI (protocol-updated)

The umbrella's cross-language round-trip verification runs when the protocol
changes, and now also when an SDK repo is touched via its own sync workflow.

**Trigger chain.** The protocol repo sends a `repository_dispatch` event to
each SDK repo (and to `get-h3/h3` directly) when the OpenAPI spec changes.
Each SDK's `sync-protocol.yml` runs its sync/regenerate job, then a
`roundtrip` job that calls
`get-h3/h3/.github/workflows/roundtrip.yml@main` via a reusable workflow
(`workflow_call` — no secrets or PAT required). The h3 workflow itself can
also be run manually via `workflow_dispatch`, or directly dispatched with
`repository_dispatch` types `[protocol-updated]`. On `push`/`pull_request`
it fires only for in-repo changes matching `integration/roundtrip/**` or
`.github/workflows/roundtrip.yml`.

**Removed `../` path limitation.** The h3 round-trip workflow previously
listed `../` path filters (`../sdk-go/protocol/**`,
`../sdk-python/src/h3_harness/protocol.py`,
`../sdk-typescript/src/protocol.ts`) intending to trigger on SDK changes.
GitHub Actions path filters are repo-scoped — `../` patterns silently never
match — so the workflow never fired on SDK changes. Those filters are
removed; SDK-side triggers now come from each repo's own sync workflow
calling the reusable workflow instead.

**Sibling callers.** Each SDK repo's `sync-protocol.yml` ends with a
`roundtrip` job calling `get-h3/h3/.github/workflows/roundtrip.yml@main`:

| SDK repo | Caller job | Depends on |
|----------|------------|------------|
| sdk-go | `roundtrip` | `sync` |
| sdk-python | `roundtrip` | `regenerate` |
| sdk-typescript | `roundtrip` | `check-schema-alignment` |

`sdk-typescript` deliberately depends on `check-schema-alignment` (not
`release`, which is gated to `workflow_dispatch` only) so the round-trip
runs on both `repository_dispatch` and `workflow_dispatch` triggers.
