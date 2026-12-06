---
name: h3-usage
description: >-
  How to USE the get-h3 fleet (Hermes Harness Hooks — brain-swap protocol).
  Entry points, run commands, pitfalls, and the right-way patterns, learned
  from real dogfood runs (2026-08-02, refreshed 2026-09-23). Load this
  before working with any get-h3 repo: h3 (spec hub), protocol, shim,
  sdk-go, sdk-python, sdk-typescript.
version: 1.2.1
category: software-development
---

# H3 Usage — Building and Verifying Hermes Harnesses

H3 lets an external agent system (OpenCode, LangChain, CrewAI, your own
harness) act as the thinking brain of Hermes. Hermes is the body; the H3
protocol is the neural link. This skill is the *user manual* — how to
actually build, run, and verify a harness.

## What it is / repo map

| Repo | Role | Entry point |
|---|---|---|
| `h3` | Spec hub, cross-repo board, docs | `specs/02-Protocol-Specification.md` = the protocol |
| `protocol` | OpenAPI 3.1 `h3-protocol.yaml` — single source of truth | schemas + examples |
| `shim` | Test battery + CLI | `h3-test`, `hermes-h3` |
| `sdk-go` / `sdk-python` / `sdk-typescript` | Harness SDKs | echo examples in each repo |

## The loop you implement

1. Hermes → `POST /v1/process` (message + context) → you return a **Decision**
2. Hermes executes it → `POST /v1/result` → you return the next Decision
3. Repeat until Decision `end`

Decision types: `tool_call` · `llm_call` · `text` · `wait` · `delegate` · `end`.
Error shape: `{"error": {"code", "message", "details"}}` (codes in specs/02 §9).

## Setup (IMPORTANT — read first)

- The Python SDK **`h3-harness-sdk` IS on PyPI** (0.1.6, published
  2026-09-21): `pip install h3-harness-sdk` works.
- The shim package **`hermes-h3-shim` IS on PyPI** (0.2.0, published
  2026-10-08): `pip install hermes-h3-shim` works — inside a venv (a bare
  system install is refused on PEP 668 distros). Installing from source is
  the fallback, for a commit that is not in a release yet:
  ```bash
  uv venv .venv
  uv pip install --python .venv/bin/python hermes-h3-shim           # PyPI (primary)
  uv pip install --python .venv/bin/python -e $HOME/get-h3/shim     # unreleased commit / local dev
  # → either way: h3-test + hermes-h3 land in ./.venv/bin — NOT your global PATH
  ```
- **`h3-test` / `hermes-h3` are venv console scripts, and activation is
  shell-local (DF-H3-5).** `uv venv` (or `python3 -m venv`) plus the install
  above puts both scripts in the venv's `bin/`; nothing is installed globally
  (pip writes both scripts into the venv you chose, never onto the system
  PATH). A **new terminal has neither** — it fails
  with `h3-test: command not found`. In a fresh shell pick one, all equivalent:
  ```bash
  source .venv/bin/activate                 # re-activate (run from the venv's directory)
  export PATH="$PWD/.venv/bin:$PATH"        # or export the venv bin dir once per shell
  .venv/bin/h3-test --endpoint http://localhost:9191   # or call the script by explicit path
  ```
  Every bare `h3-test` / `hermes-h3` in this skill assumes one of those is in
  effect for the current shell.
- The CLI binary is **`hermes-h3`**, not `hermes h3` (that form needs the
  plugin wired into live Hermes — WIRING-01, still open).
- Local SDK development only: editable install with
  `uv pip install --python .venv/bin/python -e $HOME/get-h3/sdk-python`.

## Fastest verified path to 48/48 (Go)

# Battery count is 48 as of 2026-10-02 (H3-PM-019 DELETE coverage); "44"/"46" anywhere = stale.

```bash
cd /tmp && hermes-h3 scaffold --lang go --output-dir /tmp
# creates /tmp/h3-harness-go

# ✅ Verified 2026-08-17 (GAP-054): the scaffold IS battery-clean as shipped
# (DOGFOOD-07/08/09 landed). go scaffold pins sdk-go v0.1.1 (cancel-404 fix
# addb017 is in v0.1.1+); py scaffold 404s on unknown-session cancel; ts
# scaffold installs via github:get-h3/sdk-typescript (npm E404 workaround).
# Battery is 48 tests since 2026-10-02 (H3-PM-019 wave). Fresh go + py scaffolds
# verified battery-clean exit 0 (was 44/44 at tick #317, 2026-08-17; count grew):
#   cd /tmp/h3-harness-go && go mod tidy && go run . &
#   h3-test --endpoint http://localhost:9191   # 48/48, exit 0
```

## Verified battery-clean paths (SDK examples)

```bash
# Go (sdk-go main has the 404 fix):
git clone https://github.com/get-h3/sdk-go && cd sdk-go/examples/echo && go run . &
h3-test --endpoint http://localhost:9191   # 48/48, exit 0

# Python:
cd sdk-python && python3 -m venv .venv && . .venv/bin/activate && pip install -e .
python src/h3_harness/examples/echo.py &   # (script runner — NOT `uvicorn ...:app`)
h3-test --endpoint http://localhost:9191   # 48/48

# TypeScript:
cd sdk-typescript && npx tsx src/examples/echo.ts &
h3-test --endpoint http://localhost:9191   # 48/48
```

## Verified battery-clean paths (published routes, no repo clone)

Verified 2026-09-24 (dogfood DF-H3-30/31). These are the routes a consumer
with NO local get-h3 checkout uses.

```bash
# Go via public module proxy (v0.1.8 verified): quickstart main.go verbatim
# from sdk-go README/AGENTS.md, then:
mkdir dgconsumer && cd dgconsumer && go mod init dgconsumer
go get github.com/get-h3/sdk-go        # resolves latest semver tag via proxy
go build -o echo-go . && PORT=9291 ./echo-go &
h3-test --endpoint http://127.0.0.1:9291   # 48/48, exit 0 (local go1.26.5)
# Fresh-machine proof (bunker, bare Debian, toolchain extracted to ~/go-toolchain):
#   go get 11s, build 19s, serve+smoke OK — see docs/dogfood/2026-09-24-integration.md

# TypeScript via npm GitHub route (NOT on the npm registry):
mkdir tsconsumer && cd tsconsumer && npm init -y && npm pkg set type=module
npm install github:get-h3/sdk-typescript   # prepare script builds dist/ (5-16s)
npm i @hono/node-server && npm i -D @types/node typescript
# harness per the sdk-typescript README (github.com/get-h3/sdk-typescript):
# Quickstart + Partial turns + Serving sections, then:
npx tsc -p . && PORT=9292 node harness.ts &
h3-test --endpoint http://127.0.0.1:9292   # 48/48, exit 0 (Node v22.22.3)
# tsc consumers NEED tsconfig with "types": ["node"] — bare `tsc file.ts`
# fails even with @types/node installed (TS2591). tsx/Bun consumers skip this.
```

## Custom harness from the spec (Python, no SDK)

Read `specs/02-Protocol-Specification.md` — it is sufficient for most of the battery
immediately. To reach 48/48 you need TWO conventions that are only in SDK
example code (see docs/dogfood/2026-08-02-integration.md):

1. **History echo:** include a top-level `history` in the decision response,
   echoing `context.history` from the request:
   ```python
   dec["history"] = [{"role": e.get("role",""), "content": e.get("content","")}
                     for e in (body.get("context") or {}).get("history", [])]
   ```
2. **Streaming marker:** if the user content contains `"do not finish"`, a
   `text` decision must set `finished: false`; otherwise `true`:
   ```python
   finished = "do not finish" not in content
   ```

Minimal stdlib skeleton (battery-clean): one handler per endpoint
(`/v1/health`, `/v1/process`, `/v1/result`, `/v1/cancel`, `/v1/sessions/:id`
GET+DELETE), a `_decision_*` helper per type, error envelope per §9.
~130 lines total.

## Common pitfalls

### Pitfall: decision_id must be a UUID in the TypeScript SDK (DF-H3-6)
`createH3Router` (TS) validates `decision_id` with a UUID Zod schema —
`"echo-001"` style ids 500 with `INVALID_DECISION`. The Go example ships
non-UUID ids and passes (Go validation is lenient). **Use
`crypto.randomUUID()` in every TS/Node harness.** Contract drift is filed
as DF-H3-6; until it's pinned in the protocol spec, treat UUID as the safe
form everywhere.

### Pitfall: the battery has undocumented trigger phrases (DF-H3-7)
`h3-test` sends messages containing "do not finish", "start a thought",
"...", "incomplete", "partial" and expects `finished:false` (continuation);
a harness that always sets `finished:true` fails ~15 tests with confusing
detail lines, and `end.reason` must be the schema enum (`task_complete`,
NOT "completed"). **Read the echo example for your SDK before writing
onProcess/onResult — the example IS the spec for the battery.**

### Pitfall: fresh Debian has no venv/ensurepip (DF-H3-8)
On stock Debian (docker/cloud images, rootless agents), `python3 -m venv`
dies asking for `apt install python3.13-venv`. Working no-sudo fallback:
```bash
python3 -m venv --without-pip .venv
curl -sS https://bootstrap.pypa.io/get-pip.py -o /tmp/get-pip.py
.venv/bin/python /tmp/get-pip.py && .venv/bin/pip install -e .
```

### Pitfall: Go example and Go scaffold honor PORT (DF-H3-9 fixed)
The Go echo example and generated Go scaffold read `PORT`, defaulting to `:9191`
when it is absent. Use `PORT=9291 go run .` (or another free port) when running
two harnesses at once. The TypeScript example also honors `PORT`
(`PORT=9292 npx tsx src/examples/echo.ts`); the Python example does NOT —
it ignores `PORT` entirely and takes an optional port as its first argv
element (see the port-collision bullet below).

- **Round-trip with curl (verified live 2026-09-08):** the working process
  shape needs the full envelope — `session_id`, `message{role,content,timestamp}`,
  `identity{user_id,platform,chat_id,user_name}`, `context{}` — and the
  result route is FLAT `POST /v1/result` (not `/v1/sessions/{id}/result`).
  The error messages walk you in one field at a time; the full working
  curl pair is in `docs/dogfood/2026-09-08-integration.md`.
- **Port collisions are silent killers.** `h3-test` tests whatever listens
  on the port. The Python echo example doesn't read `PORT` — it defaults
  to the battery port `:9191` and takes an optional port as its first
  argv element (`python echo.py 8000` to override). If the example loses
  the bind or an earlier server kept the port, the battery tests the
  WRONG server (health answering `{"detail":"Not Found"}` is the tell).
  Always `curl <endpoint>/v1/health` first, and use `ss -tlnp` to confirm
  ownership.
- **`go run .` fails with `unknown revision v0.0.0`** → stale local go.mod;
  sdk-go v0.1.0+ is published, so `go mod tidy` fetches it — add a
  `replace` directive only for local SDK dev.
- **Scaffolds are battery-clean since DOGFOOD-07/08/09 landed** (verified
  go + py battery-clean, exit 0 (tick #317, 2026-08-17): go template pins sdk-go
  v0.1.1 (cancel-404 fix); py scaffold 404s unknown-session cancel; ts
  scaffold installs via github:get-h3/sdk-typescript (npm E404 workaround).
  Still, after scaffolding ALWAYS run `h3-test` — don't trust "it builds".
- **`POST /v1/cancel` on an unknown session must return 404**
  `SESSION_NOT_FOUND` (battery `cancel_unknown_session`); returning
  200 `{cancelled: true}` unconditionally fails the battery. Track sessions
  and check existence in the cancel route.
- **`hermes-h3` config path:** resolved highest-first as
  `--config <path>` (accepted before or after a subcommand) →
  `$HERMES_H3_CONFIG` → `~/.hermes/h3/config.yaml`. The env var is honored
  by every subcommand since the DF-H3-10 fix (shim commit 493357d) —
  on an older shim build it was silently ignored and every command fell
  back to the real `~/.hermes/h3/config.yaml`, so pin `--config` there.
- **Health path is `/v1/health`**, not `/health` (a plain `curl /health`
  gives 404 — that's fine).
- **Verify command:** `hermes-h3 verify --harness <name>` or
  `hermes-h3 verify <name>` — it accepts both `--harness` and a positional
  NAME (`Usage: hermes-h3 verify [OPTIONS] [NAME]`; the positional wins
  when given, per the 0.2.0 `--help`).
- **The board** is JSONL-canonical (`.coding-hermes/board/`): `tasks.jsonl`
  holds the live task matrix, `events.jsonl` the tick log, `fixtures.jsonl`
  the fixture windows. `tasks.md` remains only as a legacy tick-log mirror
  for transition continuity.

## Verifying compliance

```bash
h3-test --endpoint http://localhost:9191          # human report
h3-test --endpoint http://localhost:9191 --json   # machine report (per-test detail)
h3-test --endpoint http://localhost:9191 --categories health,process
echo $?  # 0 = compliant, 1 = not
```

Management flow (all verified working):

```bash
hermes-h3 --config /tmp/h3config.yaml install my-harness --endpoint http://localhost:9191
hermes-h3 --config /tmp/h3config.yaml list
hermes-h3 --config /tmp/h3config.yaml verify --harness my-harness
hermes-h3 --config /tmp/h3config.yaml test --endpoint http://localhost:9191
```

## Reference

- Protocol: `specs/02-Protocol-Specification.md` (umbrella repo)
- Battery: `specs/05-Test-Battery.md`, `shim/src/h3_shim/test_battery.py`
- SDK patterns: `sdk-go/examples/echo` (or `h3-harness-go/main.go` after
  scaffold), `sdk-python/src/h3_harness/examples/echo.py`
- This run's evidence: `docs/dogfood/2026-08-02-integration.md`,
  `docs/dogfood/diagnostics.md`

## Embedding H3Loader in a Hermes host (2026-09-24 run — loader resilience)

### Pitfall: the circuit breaker never recovers (DF-H3-34, P0)
`CircuitBreaker` (shim loader.py) can never leave OPEN: the health loop
SKIPS harnesses whose breaker is OPEN, and the health loop is the only
caller of `record_outcome`/`allow_request` — so the half-open probe never
fires. Measured: OPEN for 300s straight (window=2, threshold=0.5,
cooldown=3s) with the harness healthy again at +180s. **Until fixed, treat
an opened breaker as permanent for the host process; prefer
`max_consecutive_failures` reroute with the breaker effectively out of the
way (huge window) or roll your own probe.**

### Pitfall: reroute is not durable and resolve() ignores health (DF-H3-33, P1)
`resolve()` reads the static `sessions` config; reroute rewrites
`_session_routes`. A host restart re-resolves pinned sessions to a DEAD
harness name. Also, the healthy flag starts `False` even for a live harness
(first pass takes up to 30s) — never trust health state at boot time.

### Measured reroute latency (set expectations, not "immediately")
Documented defaults (30s interval, 3 consecutive failures) → reroute lands
at 85-90s after the harness dies (reproduced local AND on a fresh bunker
box). integration.md's "reroutes immediately" refers only to the
breaker-open branch, which as of this run cannot open-and-recover anyway.
Worst case = `health_interval × max_consecutive_failures`; set both
explicitly in the loader config.

### Loader config that reproduces the measurements fast
```python
CFG = {"default_harness": "native", "max_consecutive_failures": 3,
       "circuit_breaker_window": 2, "circuit_breaker_threshold": 0.5,
       "circuit_breaker_cooldown": 3.0,
       "harnesses": {"go-echo": {"endpoint": "http://127.0.0.1:9731",
                                 "transport": "rest", "timeout_ms": 3000}},
       "sessions": {"telegram:-100999": "go-echo"}}
loader = H3Loader(CFG)
await loader.start_health_checks()   # background, 30s cadence hard-coded
loader.route_session("sess-A", "go-echo")
loader.get_session_harness("sess-A")  # observe reroute here after kill
```

## Managing a running harness with the CLI (2026-09-25 run — control plane)

The lifecycle commands operate on a config file
(default `~/.hermes/h3/config.yaml`; override with `--config` or
`$HERMES_H3_CONFIG`). Verified end-to-end from an empty config:

```bash
hermes-h3 install NAME --endpoint http://localhost:9191 --set-default
# ^ health-probes the endpoint FIRST; a bad endpoint never lands in config
hermes-h3 list                 # table; '*' marks default_harness
hermes-h3 verify NAME          # status/version/caps
hermes-h3 verify NAME --fallback  # + failover narrative; exit 0 either way
hermes-h3 use NAME             # promote to default_harness
hermes-h3 route --session "<platform:chat[:thread]>" --set-harness NAME
hermes-h3 route --session "..." --remove
hermes-h3 uninstall NAME       # released 0.2.0: harness only — main also drops its session bindings
```

Behavioral contract (verified, rely on it): every lookup fails closed —
unknown harness/session → exit 1 naming what exists; `verify` against a
dead endpoint → exit 1 (clean error, config untouched); `--fallback`
prints the ENGAGED/STANDBY narrative and exits 0.

### Pitfall: the bundled `versions.yaml` lags the shipped shim (DF-H3-36)
`pre-update-check` reports a planned pairing at **WARN** severity — measured
`hermes-h3 pre-update-check 0.19.0` prints `[WARN] protocol_compat: Hermes
0.19.0 targets a PLANNED pairing (H3 shim 1.1.0, protocol 1.0); the shipped
shim v0.1.0 does not meet it yet.` (`src/h3_shim/upgrade_check.py:341-357`
degrades planned rows to WARN). Read WARN as "the matrix says this pairing is
planned", not as a verdict on the protocol itself. The still-true half is a
shim-repo issue, not this repo's: the bundled `h3_shim/data/versions.yaml`
names the shipped shim `0.1.0` while `shim/pyproject.toml` says
`version = 0.2.0`. Cross-check the file's mtime and the protocol repo before
trusting it, and pass `--versions-yaml` explicitly in CI.

### Pitfall: `config_schema` INFO line is expected, not a defect (DF-H3-39)
`upgrade_check.py:414-427` emits `[INFO] config_schema: Config schema v0
(current is v1; no migration needed)` on an untouched config. It is
informational and self-clearing — do **not** chase it, and do not let its
noise train you to skim past the `harness_health` **WARN**, which is the line
that actually reports a broken harness.

### Pitfall: released `0.2.0` `uninstall` leaves dangling session bindings (DOGFOOD-12/13)

Verified against **tag `v0.2.0`**, not main: `git show v0.2.0:src/h3_shim/cli.py:1017-1029`
(uninstall) removes only `harnesses[NAME]` and writes `default_harness: None` — there is no
`sessions` handling, so every `route`-created binding pointing at NAME survives. Lookups then
fail closed naming a harness that no longer exists. The fix landed **11–13 commits after the
tag** (`d95085b` "fix(cli): drop session bindings on uninstall (DOGFOOD-12)", plus
`a0a24a1`/`0fa40ad`; `git tag --contains d95085b` is empty, `git describe` = `v0.2.0-13-g…`),
so it ships on main only — no release carries it yet. On 0.2.0 there is no CLI escape hatch for
this: avoid `uninstall` on a harness that sessions are still routed to, or run a build that
contains `d95085b`. Measured on main (post-fix) for contrast: `install echo --set-default;
route --session s1 --set-harness echo; uninstall echo` → `also removed 1 session
binding(s) that pointed at 'echo': s1`. Do not attribute that output to 0.2.0.

### Reroute/breaker behavior
See the loader section below (2026-09-24 run): reroute is interval-bound
(~85-90s at defaults) and was not durable before DF-H3-33/34 landed.
`verify --fallback`'s "reroutes sessions immediately" refers only to the
breaker-open branch.

## Release-engineering sweep (2026-09-28 releng-lane run)

How to run a release-readiness sweep on this repo, from real use:

```bash
# 1. inventory since last artifact (tags+Release objects, not CHANGELOG claims)
gh release list --repo get-h3/h3
git rev-list --count v0.2.0..HEAD   # 169 at HEAD 3864dbb: 3 feat / 8 fix / 0 breaking = MINOR

# 2. re-derive the gate on the COMMITTED state in a scratch worktree
#    (the dev checkout is dirty with live board traffic — never trust it)
git worktree add /tmp/releng-h3 origin/main
cd /tmp/releng-h3 && export H3_TICK_CHAIN_TOKEN_DIR="$HOME/.duckbrain"
make verify                          # rc=2 at HEAD 3864dbb: tick-chain hole /tick/500
make verify-board-header             # check-A: last_commit not HEAD/parent
                                     # check-B: ticks_total 502 < max event tick 503

# 3. the driver's opinion (dry-run is the default and mutates nothing)
bash scripts/release.sh              # refuses while make verify is red — CORRECT

# 4. CI truth on the candidate SHA (path-filtered workflows: push history proves nothing)
gh run list --repo get-h3/h3 --limit 5   # newest run is on 76abd74, not HEAD
#   remedy: scripts/release.sh --verify-ci  (dispatches pages.yml+roundtrip.yml
#   and asserts PER-JOB and PER-STEP success — run-level success hides steps)

# 5. freshness census
curl -s https://pypi.org/pypi/hermes-h3-shim/json   # compare served version with docs/releases.md and the newest umbrella tag; this recipe's original run saw 0.1.0
```

**Findings at HEAD 3864dbb (rows DF-H3-41..43 + cross-evidence on
RELEASE-H3-007/008):** the release stays NO CUT —
tick-500 hole (recurrence #4) + header last_commit/ticks_total behind the
board (2nd consecutive commit skipping `make board-close` in the tick
closeout). Tick-500's own close-out event (id 650) recorded the hole and
shipped anyway — closing a tick over a known red census is the root pattern
to fix, not the hole itself.

**Pitfall (DF-H3-41):** on a host with no DuckBrain token,
`make verify-tick-chain` alone exits 0 (both readers UNVERIFIED), and that
0 composes into `make verify` — release.sh would pass step 2 on a
substrate it never checked. Never read a green composite gate on a machine
where the substrate is unreachable as "verified"; run the armed sweep
(token + reachable DuckBrain) before believing any cut is safe.

**Bunker fresh-clone leg doubles as a release probe:** `make verify` on a
clean public clone fails in 1s with exactly the release blockers
(header check A+B + PUBLIC-HEAD-VERIFY-FAIL alert naming `make board-close`),
while DuckBrain-dependent guards print honest UNVERIFIED. One command,
two questions answered: *can a fresh user install it* (yes, guards included)
and *is it cuttable* (no).

## Docs surface (2026-09-29 h3-docs-lane run 14)

The published site (https://get-h3.github.io/h3/, Pages artifact = `docs/`)
is the lane's own product. How it works: push to `main` touching `docs/**`,
`scripts/**`, or top-level `*.md` (spelled `*.md` on purpose — `**.md` would
match `specs/*.md`) → count-guard job (single-sources the test count via
`scripts/test-count.txt`, sibling parity vs the shim battery) → deploy-pages.
Specs are deliberately NOT published (`/h3/specs/...` 404s) — recorded in
pages.yml as H3-PM-007.

**Run-14 lessons (docs/dogfood/2026-09-29-h3-docs-integration.md, rows
DF-H3-44..46):**

- Live == HEAD was verified by byte-diff for every page — after a tag cut,
  the site is only as fresh as the last `docs/**` push; check `git log -1 --
  docs/index.html` before trusting published content on day one of a release.
- The published `releases.md` Tags table went stale within one release
  (v0.1.0 only vs three cut tags). Docs tables that a release should feed
  need the same treatment the 46 count got: one source, a guard, or a place
  in the release checklist (row DF-H3-44).
- The repo's link guard (`verify-docs`) covers README.md + specs/_index.md
  ONLY — links inside `docs/*.md` are validated nowhere, and the Pages
  artifact inherits whatever dead links docs/ carries (run 14 found two
  live 404s to never-published specs paths, row DF-H3-45). When adding
  spec references to published docs, link the GitHub blob URL, not a
  repo-relative path.
- Fresh-machine shape of this product is the cheapest in the fleet: git +
  coreutils; `make verify` needs no venv/pip/toolchain, and absent
  DuckBrain substrate degrades to printed UNVERIFIED (still exit 0 into the
  composite — see the DF-H3-41 pitfall above; reproduced naturally on the
  bunker box, row DF-H3-46).
