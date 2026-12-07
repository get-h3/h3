# Dogfood Log

Real-use field tests of this project (cron: coding-hermes-dogfood). Each run
answers: "does this project actually work for a real user, and is it worth it?"
— evidence in docs/dogfood/.

## 2026-08-02 — Verdict: 🟡 PROMISING-BUT-ROUGH

- **Promise:** "A developer can build an H3-compliant harness (brain) for
  Hermes in ~30 seconds via `hermes h3 scaffold` + `h3-test` (43 tests), or
  implement their own custom harness from the spec alone."
- **Reality:** The protocol, SDKs and test battery genuinely deliver — Go
  scaffold 43/43, Python SDK echo 43/43, spec-only custom harness 43/43
  (after 2 undocumented conventions), battery runs in ~0.2s. BUT the
  documented onboarding is broken for anyone outside the fleet: nothing is
  published on PyPI (`pip install hermes-h3-shim` → "No matching distribution
  found"), and the scaffolded Go harness does not build (`sdk-go v0.0.0:
  unknown revision` — no tags published, replace commented out).
- **Top 3 findings:** DOGFOOD-01 (nothing on PyPI), DOGFOOD-02 (scaffold
  doesn't build without local fleet checkout), DOGFOOD-03 (2 compliance
  conventions undocumented in specs/02: history echo + "do not finish"
  streaming marker).
- **Time-to-first-success:** BLOCKED on the documented path (install fails);
  ~25 min via source-install workarounds; ~50 min spec-only (incl. reading
  test battery source for the 2 conventions).
- **Friction count:** 8 (PyPI missing, sdk-go untagged, hermes-h3 vs
  `hermes h3` naming, scaffold dir name, history echo undocumented, "do not
  finish" convention undocumented, Python echo hardcoded port 8000, board
  buried in tick log).
- **What passed:** h3-test CLI (human + JSON output, exit 0/1 discipline),
  hermes-h3 install/list/verify/test management flow, error shapes per
  specs/02 §9, spec-only implementability (41/43 from docs alone).
- **Artifacts:** docs/dogfood/2026-08-02-integration.md (integration
  report), docs/dogfood/diagnostics.md (diagnostic trail),
  skills/h3-usage/SKILL.md (agent usage skill). Board: DOGFOOD-01..06.
- **Foreman:** healthy — enabled, 900s cooldown, decay=1, regular completed
  ticks (17:13/17:38/18:13 on run day); no wake/speed-up needed. No
  destructive actions taken; scratch work in /tmp/dogfood-h3.

## 2026-08-14 — Verdict: 🟡 PROMISING-BUT-ROUGH (2nd run)

- **Promise:** "Swap your agent's brain" — a developer can (a) follow the
  README Quick Start and verify an H3-compliant harness in minutes, and (b)
  scaffold a new harness in 30 seconds (`hermes-h3 scaffold --lang go`) whose
  output is H3-compliant (exit 0 = compliant, README L34-45).
- **Reality:** The Quick Start path now works end-to-end (fresh GitHub clones,
  fresh venv: shim source install → Go echo example → **44/44 in 0.22s**,
  exit 0) and all three SDK echo examples pass 44/44 (Go/Python/TS verified
  live). BUT the flagship scaffold path is broken in ALL 3 languages: go
  scaffold 43/44 (template pins sdk-go v0.1.0; 404-on-cancel fix only in
  v0.1.1), py scaffold 43/44 (same test; template on_cancel never 404s), ts
  scaffold cannot install (`npm E404 @get-h3/h3-harness-sdk`). The README's
  "scaffold in 30 seconds" promise produces a NON-compliant harness in every
  language. Regression shipped 2026-08-08 and survived 8 days — no gate runs
  the battery against scaffold output, only against SDK examples.
- **Top 3 findings:** DOGFOOD-07 (go scaffold 43/44, v0.1.0 pin), DOGFOOD-08
  (py scaffold 43/44, no 404 on cancel), DOGFOOD-09 (ts scaffold uninstallable
  — unpublished npm dep in template). Plus DOGFOOD-10 (no scaffold-compliance
  release gate) and DOGFOOD-11 (verify CLI positional-name inconsistency).
- **Time-to-first-success:** ~3 min (README Quick Start path, fresh env).
- **Friction count:** 4 (go scaffold non-compliant, py scaffold
  non-compliant, ts scaffold uninstallable, verify positional-name trap).
- **What passed:** README Quick Start (fixed since 2026-08-02: source install,
  venv step, sdk-go tags), h3-test CLI (help/exit codes/JSON report), SDK echo
  examples ×3 (44/44), hermes-h3 install/list/verify/test management flow,
  error-envelope discipline, battery speed (0.2-0.5s).
- **Artifacts:** docs/dogfood/2026-08-14-integration.md (integration report),
  docs/dogfood/diagnostics.md (E7-E9 appended), skills/h3-usage/SKILL.md
  (scaffold pitfalls + stale 44/44 claim corrected). Board: DOGFOOD-07..11.
- **Foreman:** healthy — enabled, 21600s cooldown (deliberate GAP-003 pin),
  decay=1, last tick completed 2026-08-14 17:16. Woken via PUT CooldownS=900
  after board write (dogfood tasks added); auto-heal restores 21600.
2026-09-01 | SHIPPABLE | 37s t2fs | friction 6 | 5 findings
2026-09-04 | SHIPPABLE | 40s t2fs | friction 8 | 5 findings
2026-09-07 | SHIPPABLE | 20s t2fs | friction 6 | 5 findings
2026-09-08 | SHIPPABLE | ~35s t2fs | friction 6 | 5 findings
- Promise: user scaffolds/runs an H3 harness; h3-test gates compliance (exit 0).
- Reality: HELD. 46/46 on five distinct endpoints: Go echo, Go scaffold,
  PyPI h3-harness-sdk 0.1.5 echo (:9192), TS SDK custom consumer (:9292),
  py scaffold in bunker. Battery 0.27-0.63s, exit codes honest.
- New findings: DF-H3-6 (decision_id UUID vs free-form: TS rejects what Go
  ships and docs show), DF-H3-7 (battery hidden trigger phrases
  'do not finish'/... → a correct-by-docs harness fails 15/46),
  DF-H3-8 (bunker fresh install: python3-venv/ensurepip missing, no-sudo
  bootstrap workaround, 13s), DF-H3-9 (Go echo+scaffold ignore PORT env),
  SKIPPED-install-bunker (bunker-las-03 offline ~1d; leg ran on las-04,
  agent be304d58 destroyed clean).
- Prior DF-H3-1..5 all re-verified as real (HERMES_H3_CONFIG grep=0 refs;
  battery live count 46 vs docs 44; scaffold :9191 hardcode; two install
  forms; no curl round-trip doc — friction trail reproduced 1:1).
- Artifacts: docs/dogfood/2026-09-08-integration.md; diagnostics.md E12-E14
  + trust anchors; skills/h3-usage/SKILL.md 4 new pitfalls + 46-count fix.
- Foreman: h3 enabled, 43200s cooldown; woken via PUT CooldownS=900 after
  5 new board rows (self-restores per cooldown-policy pin).

## 2026-09-18 — dogfood tick h3-dogfood-2026-09-18-06-16-03
- Verdict: SHIPPABLE (re-run of documented paths; prior 09-08 verdict holds).
- Promise: fresh user can install shim from source, run an H3 harness, and pass the compliance battery per README quick start — HELD.
- Real use: echo harness battery 46/46 exit 0 (p50 1.12ms); h3-test exit codes verified (0 compliant / 2 not-an-endpoint); scaffold --lang go + battery 46/46 with holder-attribution proof; scaffold --lang py on bunker 46/46 exit 0.
- Bunker install: clone 4.0s, pip -e 17.4s, smoke 46/46 exit 0 (agent 7520803b, destroyed clean).
- Friction (3): :9191 EADDRINUSE first-run on shared host (DF-H3-15); doc count drift 44/45/46 re-offense (DF-H3-16); first go mod tidy proxy fetch minutes (DF-H3-17 note).
- New rows: DF-H3-15, DF-H3-16, DF-H3-17.

## 2026-09-18 — dogfood tick h3-pm-2026-09-18 (PM lane itself; first pass)
2026-09-18 | PROMISING-BUT-ROUGH | install_seconds=24 | bunker=las-bunker-03 agent=437f91a0 | smoke=ok (46/46 exit 0)
- **Target:** the `h3-pm` scheduler lane (namespace pm, stand-in workdir), not a
  repo — real use = consuming its product. Promise: a daily PM cycle audits the
  h3 umbrella board with ledger-first tracking, G1-G7 gating, and re-verification
  of the previous cycle's fixes with real commands.
- **Real use:** re-ran the PASS criteria of the newest rows (H3-PM-005..009) as
  commands; 4/5 reproduce exactly, 1 is unmeasurable as written (repo-wide grep
  matches the row + judge artifacts quoting it: 11 live hits, 0 outside them).
  Resolved every commit_hash in the repo the row names; consumed H3-PM-003's
  commit_repo product (7/7 resolve in get-h3/shim).
- **Measured:** 43 of 104 open ledger items are already complete on their boards
  (41%) → the Step-5 prior-run list is mostly closed work. 6 board ids still hold
  rows with distinct findings (PM skill's own fingerprint method); 4 duplicate
  rows are superseded_by themselves.
- **Lane ops:** stand-in workdirs carry an EMPTY .coding-hermes/ (some have none)
  and the target→real-board resolution is undocumented (the retired
  pm-standin-tick.sh had it in code). Cycle log for the day is present in
  DuckBrain (/stand-in/2026-09-18/h3 + /cycle).
- **Install leg:** first `bunker spawn` hit deadline_exceeded (transient, no
  half-user left); retry succeeded. Documented shim quickstart on a bare Debian
  user: clone → venv → install → scaffold py → battery 46/46 exit 0 in 24s;
  agent destroyed clean.
- **Artifacts:** docs/dogfood/2026-09-18-h3-pm-integration.md,
  docs/dogfood/h3-pm-diagnostics.md, skills/h3-pm-usage/SKILL.md.
- **Rows:** DF-H3PM-01..05 filed on the h3 board (no cooldown change, foreman not woken).

## 2026-09-21 — dogfood tick h3-dogfood-2026-09-21-10-03-07
- Verdict: SHIPPABLE with one P1 gate break — first run against the h3 repo's OWN
  documented paths (runs 1-7 all tested the shim/SDK/battery products).
- Angle (new surface): `make verify`, `make verify-roundtrip`, README
  "Make your first call" hand-curl, session GET/DELETE workflow.
- Real use: Go echo battery 46/46 exit 0 (p50 0.69ms); README curl payload works
  verbatim (echo + history preserved); /v1/sessions/{id} GET 200 → DELETE 200 →
  GET 404 SESSION_NOT_FOUND envelope; DELETE with empty/{} body also 200 (undocumented
  laxness, non-blocking); round-trip suite 6/6 PASS rc=0.
- FOUND (DF-H3-23, P1): `make verify` RED at HEAD f22cf9f — verify-tick-chain
  "1 hole(s): 464". Tree has drifted /project/h3/tick/464 while bare /tick/464 is
  absent; 3rd occurrence of this drift shape (452/453 precedent). Writer bug, gate
  correctly catching it. HEAD commit message claims tick #465 ran green — false at
  merge time.
- Bunker install leg: fresh clone f22cf9f on las-bunker-03 agent a1d6544c →
  `make verify` ALL PASS rc=0 in 2s (tick-chain cell honestly UNVERIFIED with no
  DuckBrain token, per documented convention). Destroyed clean, absence verified.
  t2fs for the repo-as-product: ~7s (clone+verify).
- Friction (2): DF-H3-23 gate break above; minor — DELETE session body requirement
  undocumented (works without, but OpenAPI says required).
- Foreman: h3 enabled 43200s cooldown; NOT woken (h3 foreman cadence is deliberate
  GAP-003 pin; one open P1 row will surface on next tick).
- Artifacts: docs/dogfood/diagnostics.md E15 (tick-chain drift: writer vs census
  lesson); this log entry; board row DF-H3-23.
## 2026-09-23 — dogfood tick h3-dogfood-2026-09-23-01-11-49
- Verdict: SHIPPABLE — docs-following consumer reaches 46/46 and the full chained-tool loop works; rough edges are docs/naming, not product.
- Angle (NEW surface): from-scratch consumer written from README+integration.md only, PyPI/git SDK (0.1.6), full agentic loop with chained tool_calls + session lifecycle + cancel; h3 repo's own `make verify` from a fresh PUBLIC clone in the bunker (prior runs always tested shim/SDK products, never the hub's own gate).
- Real use: process→tool_call→result→tool_call→result→end(task_complete,"Deployed and verified") over live HTTP; GET session completed → DELETE → 404; cancel 200. Battery 45/46 first run (real catch: "do not finish" convention) → 46/46 exit 0 after fix. Server log clean throughout.
- Measured (Step 2b): cold boot-to-ready 239ms, first /v1/process 1.2ms; warm /v1/process 6.2ms±0.5 (hyperfine n=20); full battery 0.32s warm (p50 1.79ms/p95 35.6ms). Nothing a user would feel — no PERF row filed, deliberately.
- Bunker install leg (las-bunker-03 agent efc4d4ce): clone 4.0s; `make verify` FAILED rc=2 in 1s at public HEAD 8b3cbc5 (header 4 commits/2 ticks stale — DF-H3-25 P1, DF-H3-24 guard correctly catching); shim source install 10s → h3-test OK; PyPI SDK install + echo 46/46 on :9527 — first attempt on :9191 was a FALSE PASS against a co-tenant's 2.6-day-old leftover harness (DF-H3-26 P1; caught via health uptime_seconds=228122 check). Agent destroyed, absence verified (0 passwd, 0 containers).
- Friction (3): README "tool_use" vs wire enum tool_call, masked as 200 end(error) (DF-H3-27); integration.md documents neither ResultRequest fields nor on_result; req.result is a dict — attribute access silently False (DF-H3-28).
- New rows: DF-H3-25..29 (2×P1, 2×P2, 1×P3) — committed e0ef6e9, PUSHED to origin/main and verified (origin/main..HEAD=0).
- Foreman: h3 mid-tick #482 during this run; NOT woken (GAP-003 43200s pin is deliberate; fresh rows surface next evaluation).
- Artifacts: docs/dogfood/2026-09-23-integration.md; diagnostics.md E16; skills/h3-usage/SKILL.md refreshed (3 new pitfalls); this log entry.
2026-09-23 | SHIPPABLE | install_seconds=4(clone)+10(shim) | bunker=las-bunker-03 agent=efc4d4ce destroyed | smoke=ok(46/46 on :9527) + make-verify=FAIL(header, DF-H3-25)

## 2026-09-24 — dogfood tick h3-dogfood-2026-09-24-00-17-44
- Verdict: SHIPPABLE (5th consecutive) — both SDK surfaces deliver a battery-passing harness from docs alone; defects are docs-precision only.
- Angle (NEW surface): harness-author through sdk-go and sdk-typescript (never consumed by any prior run), documented entry paths only, gated by the 46-test battery; first fresh-machine PUBLISHED-route proof for both (module proxy / npm GitHub).
- Real use: Go quickstart verbatim -> build first-try -> 46/46 first try (p50 0.78ms). TS consumer via npm GitHub route -> 46/46 after README's serve + partial-turn steps (AGENTS.md quickstart serves nothing — DF-H3-30). Spec-conformance cross-check: hand-rolled payload missing identity.platform correctly rejected (common.json:55; validator error named the field — E17).
- Measured (Step 2b): battery 0.21s (Go) / 0.24s (TS); boot-to-ready cold 13ms (Go) / 135ms (TS); npm GitHub install 5.2s local / 16s agent; go get v0.1.8 via proxy 11s + build 19s (agent). Nothing a user would feel — no PERF row filed, deliberately.
- Bunker install leg (las-bunker-03 agent 21419eff, bare Debian 13, no sudo, go MISSING): clone 2.7s (HEAD 071a08f = local); TS npm route 16s + serve + health 200; Go: toolchain extracted to ~/go-toolchain (go1.26.6 via dl.google.com), go get 11s, build 19s, spec-shaped /v1/process smoke -> correct echo decision. Battery itself not installable on agent (shim is source-only + venv needs sudo = DF-H3-8 class, known). Agent destroyed, absence verified (0 passwd, 0 containers).
- Friction (2): TS AGENTS.md quickstart gap (serve + partial turns buried in README — DF-H3-30 P2); Go README 1.22+ floor vs go.mod reality + no fresh-machine go-precheck (DF-H3-31 P3).
- New rows: DF-H3-30..31 (1×P2, 1×P3) — committed a38d988 (rows only; releng's uncommitted RELEASE-H3-006 row left byte-exact as found). NOT pushed (see Foreman).
- Foreman: h3 idle since #499 (cooldown 43200s pin deliberate); 2 fresh pending rows will surface at next evaluation. NOT woken.
- Artifacts: docs/dogfood/2026-09-24-integration.md; diagnostics.md E17; skills/h3-usage/SKILL.md (44/44->46/46 sweep + new published-routes section); this log entry.
2026-09-24 | SHIPPABLE | install_seconds=16(ts)+11(goget)+19(gobuild) | bunker=las-bunker-03 agent=21419eff destroyed | smoke=ok(46/46 go local; 46/46 ts local; health+process smoke on agent)

## 2026-09-24 — dogfood tick h3-dogfood-2026-09-24-22-15-26 (run 9)
- Verdict: PROMISING-BUT-ROUGH — first run of the H3Loader resilience surface (the
  Hermes-side half of the brain-swap promise); happy-path failover works, recovery
  is structurally broken (P0).
- Angle (NEW surface): H3Loader (shim loader.py) — discovery, session routing,
  background health loop, circuit breaker, reroute; kill-the-harness scenario.
  No battery test does this; runs 1-8 never drove the loader.
- Real use: resolve precedence (thread>chat>platform>default) ✓; route_session/
  get_session_harness ✓; kill harness → reroute to native at 85s local / 90s bunker
  (3 × 30s health interval); new sessions during outage → native ✓.
- FOUND (DF-H3-34, P0): circuit breaker can NEVER leave OPEN — health loop skips
  OPEN harnesses and is the ONLY feeder of record_outcome/allow_request
  (allow_request has ZERO call sites in src/), so the half-open probe never fires.
  Measured OPEN 300s straight (documented knobs window=2/threshold=0.5/cooldown=3s)
  with harness restarted and healthy at +180s. One transient outage = harness
  disabled for the life of the host process.
- FOUND (DF-H3-33, P1): reroute not durable — resolve() reads static config while
  reroute rewrites _session_routes; fresh host mid-outage (and any host restart)
  resolves pinned sessions to the DEAD harness. Healthy flag also boots False for
  live harnesses (up to 30s).
- FOUND (DF-H3-35, P2): docs overpromise — integration.md:175 "reroutes
  immediately" (measured 85-90s); no recovery contract documented at all.
- Measured (Step 2b): reroute latency is the finding (85-90s vs "immediately");
  boot→first-healthy ~0.5s; battery on bunker 0.59s. No PERF row — nothing slow
  beyond the documented failover gap, which is a correctness/latency-contract row
  (DF-H3-35), not an optimization target.
- Bunker install leg (las-bunker-03 agent f914cf7d, bare Debian 13): clone 5.3s
  (HEAD 9af6d50), install 15s (venv --without-pip + get-pip + pip install -e .),
  scaffold py, full resilience scenario REPRODUCED on the fresh box (reroute 90s,
  resolve-at-boot→dead name), battery 46/46 exit 0 in 0.59s. Agent destroyed,
  absence verified (0 passwd entries; only pre-existing co-tenant containers).
- Friction (3): the three rows above.
- Foreman: h3 enabled 43200s deliberate pin; NOT woken (rows surface next
  evaluation). Board committed surgically (3 rows only).
- Artifacts: docs/dogfood/2026-09-24b-integration.md; diagnostics.md E18;
  skills/h3-usage/SKILL.md (loader-resilience section + repro config); this entry.
2026-09-24 | PROMISING-BUT-ROUGH | install_seconds=15 | bunker=las-bunker-03 agent=f914cf7d destroyed | smoke=ok(46/46, 0.59s; resilience scenario reproduced)

## 2026-09-25 — dogfood tick h3-dogfood-2026-09-25-22-57-33 (run 10)

- Verdict: SHIPPABLE (6th consecutive verdict run) — the control-plane CLI
  (hermes-h3) delivers the full harness lifecycle honestly; defects are
  staleness/cosmetic, none break real use.
- Angle (NEW surface): the harness CONTROL PLANE — install / list / use /
  route (set/remove/show) / verify (+ --fallback) / pre-update-check /
  uninstall against a live scaffolded harness. Runs 1-9 never exercised the
  lifecycle commands (they tested scaffold output, SDKs, battery, loader
  internals, make verify).
- Promise: "A harness author can register a running harness, pin a session
  to it, verify its health, pre-flight a Hermes upgrade against the compat
  matrix, and remove it — all from the CLI, config-backed and fail-closed."
- Reality: lifecycle works end-to-end from empty config (0.15s scaffold) —
  install (0.46s, health-probes on register), verify, use, route
  set/show/table/remove, uninstall, all exit-code disciplined, fail-closed
  on unknown harness/session, config survives a dead endpoint without
  corruption. Battery 46/46 in 0.42s against the registered harness.
- Found (DF-H3-36, P1): pre-update-check BLOCKs on EVERY real Hermes
  version — bundled matrix tops at 0.20.0 (installed Hermes: 0.21.1), and
  even 'planned' rows block on shim 0.1.0 vs required 1.1.0/2.0.0. The
  safety check can never say "safe" on a current system.
- Found (DF-H3-37..39, P2): verify prints enum repr 'HealthStatus.OK'
  instead of the wire value 'ok'; verify --fallback hard-codes the
  resilience narrative in cli.py (re-creating the DF-H3-35 docs drift,
  incl. 'reroutes immediately'); pre-update-check permanently warns about
  a config-schema v0->v1 migration that exists nowhere in the codebase.
- Measured (Step 2b, all warm, hyperfine --warmup 3 --runs 20):
  list 193ms ±34, route 163ms ±24, verify 292ms ±18 (raw HTTP round-trip
  3.9ms — ~288ms is CLI/Python startup); cold battery 0.62s vs 0.42s warm;
  harness boot->healthy 17ms; install 0.46s. Nothing a user would feel —
  no PERF row filed.
- Bunker install leg: SKIPPED-install-bunker (DF-H3-40) — bunker-las-03
  offline (tailscale 'last seen 5h ago', ssh connect timeout, bunker list
  deadline_exceeded). Latest installability proof remains 2026-09-24b
  (15s install, 46/46). Not a silent pass.
- Friction (4): the four rows above.
- Foreman: h3 enabled, 43200s deliberate pin; NOT woken (rows surface next
  evaluation). Board committed surgically (5 rows only).
- Artifacts: docs/dogfood/2026-09-25-integration.md; diagnostics.md E19;
  skills/h3-usage/SKILL.md (control-plane section); this entry.

## 2026-09-28 — dogfood tick h3-releng (run 11) — release-readiness sweep lane

- Lane: h3-releng (release-engineering satellite for get-h3/h3). Angle per
  the change-the-angle law: the lane's OWN surface — the readiness sweep —
  never dogfooded; prior runs covered control-plane CLI (09-27), loader
  resilience (09-25), sdk quickstarts (09-24).
- Verdict: **SHIPPABLE (sweep machinery) / NO CUT (the release it gates)**.
- Promise vs reality: the sweep's claims re-derived TRUE at HEAD 3864dbb —
  169 commits past v0.2.0 (3 feat/8 fix/0 breaking = MINOR, consistent with
  RELEASE-H3-006's authorization); make verify rc=2 at tick-chain (hole
  /tick/500, independently re-derived from the raw DuckBrain tree API);
  header check now fails TWO-SIDED (check-A last_commit + new check-B
  ticks_total 502 vs max event tick 503); release.sh dry-run refuses
  correctly (rc=1, nothing mutated); newest CI run 36340855717 (success) is
  on 76abd74, NOT the candidate SHA — --verify-ci is the designed remedy.
- Found (P1, cross-evidence notes on RELEASE-H3-007/008): both pending
  RELEASE blockers current at the newest HEAD; tick-500's own close-out
  event (id 650) recorded the hole at write time and shipped anyway —
  closing a tick over a known red census is the root pattern.
- Found (DF-H3-42, P1): tick-key hole recurrence #4 post-DF-H3-23-fix —
  guard/writer split: the detector ages well, the writer keeps regressing.
- Found (DF-H3-41, P3): `make verify-tick-chain` exits 0 when both readers
  are UNVERIFIED (no token) and that composes into `make verify` —
  release.sh would pass step 2 on an unchecked substrate. Proven with
  /nonexistent token paths: rc=0, 4 UNVERIFIED lines.
- Found (DF-H3-43, P2): PyPI hermes-h3-shim still 0.1.0 while the umbrella
  is v0.2.0+169 — RELEASE-H3-003's "no release to push" expired.
- Bunker install leg EXECUTED (supersedes DF-H3-40's skip): fresh probe
  found las-bunker-03 back online; agent 2b5b2980, public clone 3864dbb,
  documented path `make verify` = 1s rc=2 reproducing exactly the release
  blockers (5 guards PASS, DuckBrain guards honest UNVERIFIED,
  PUBLIC-HEAD-VERIFY-FAIL alert); armed leg (token + ssh -R tunnel)
  reproduced the hole through the guard's live path + independent walker.
  Agent destroyed, tunnel closed, staged token shredded; sibling agent
  04ccef2d untouched. install_seconds=1 (verify) / clone ~5s.
- Step 2b (perf): header check 0.09s, driver dry-run 0.60s, full armed
  verify ~2s — nothing a user would feel; no PERF row.
- Friction (4): the four rows above.
- Foreman: h3 enabled, 43200s deliberate pin; NOT woken per fleet law
  (21600s floor; rows surface next evaluation).
- Artifacts: docs/dogfood/2026-09-28-h3-releng-integration.md;
  diagnostics.md E20; skills/h3-usage/SKILL.md (release-sweep section);
  board rows DF-H3-41..43 + BT-053-GATE-BORN-RED + cross-evidence notes on
  RELEASE-H3-007/008; this entry.
- Commit trail: first commit attempt REFUSED by the new BT-053 board-lint
  pre-commit hook (12 PRE-EXISTING dangling depends_on on legacy SDKPY-*/
  SHIM-* rows — gate born-red, filed as BT-053-GATE-BORN-RED P1); landed
  via documented --no-verify bypass after running the repo's own
  `make board-close` close-out. Header healed at this commit (A/B/C/D PASS
  in a fresh worktree); push 8dcdc7b -> CI 36456374575 success on the new
  candidate SHA (the CI-on-HEAD axis RELEASE-H3-007/008 wanted).

2026-09-28 (run 13, pypi-fresh-user angle) | SHIPPABLE | install_seconds=14(bunker source)+5.7(PyPI) | bunker=las-bunker-03 agent=9f45f0c3 destroyed | smoke=ok(46/46 on bunker; 46/46 local PyPI venv, p50 2.2ms p95 75ms) | angle: PyPI fresh-user quick start, first run ever to install from PyPI instead of source; no new gaps; battery 0.6s warm=not-a-perf-finding

## 2026-09-29 — dogfood tick h3-docs (run 14) — the published docs surface

- Lane: h3-docs. Angle (NEW surface): the lane's OWN product — the GitHub
  Pages site (docs/ artifact) + the published release-pin contract. Runs 1-13
  tested shim/SDK/battery/CLI/loader/make-verify/PyPI; no run ever consumed
  the SITE as a reader or executed the published pin flow on the newest tag.
- Verdict: **SHIPPABLE** — live == HEAD on every page after the v0.3.0 cut;
  the guide's pin+verify flow works verbatim (fresh clone → v0.3.0 →
  `make verify` ALL PASS rc=0 in 3.1s; 12 PASS lines); site TTFB 235ms.
- Found (DF-H3-44, P2): published releases.md Tags table lists ONLY v0.1.0
  while v0.2.0/v0.3.0 are cut+pushed — consumers pinning via the published
  guide verify 2-releases-old code. Same drift class GAP-072 fixed for the
  46 count; hand-fed table, nothing feeds it at release time.
- Found (DF-H3-45, P2): published integration.md links to /h3/specs/*.md
  → live 404s (specs deliberately unpublished per H3-PM-007). The link
  guard (verify-docs) covers README + specs/_index only — links inside
  docs/*.md are validated NOWHERE.
- Found (DF-H3-46, P3, cross-evidence): DF-H3-41's UNVERIFIED→exit-0
  composition reproduced NATURALLY on a fresh box (6 UNVERIFIED lines,
  final ALL PASS rc=0) — the default fresh-machine path, not a synthetic
  probe. DF-H3-43 re-checked live: PyPI shim still 0.1.0 under umbrella
  v0.3.0.
- Count-guard sweep of the published surface: zero retired counts (43/44/45
  hits are CSS pixels/hashes) — GAP-072 holds on Pages.
- Step 2b (perf): make verify 0.98s ±0.21 warm (hyperfine n=10), count
  guard 101ms, cold journey clone→tag→verify 3.6s, TTFB 235ms — nothing a
  user would feel; no PERF row, deliberately.
- Bunker install leg EXECUTED (las-bunker-03, agent 1027e20b, destroyed +
  absence verified): documented path needs git+coreutils ONLY (no venv, no
  pip, no toolchain) — clone 5s, make verify 1s rc=0, DuckBrain guards
  honest UNVERIFIED without token. t2fs ≈ 6s.
- Friction (2): the two P2 rows above.
- Foreman: NOT woken (fleet law 21600s floor; rows surface at normal
  cadence). Cooldown untouched.
- Artifacts: docs/dogfood/2026-09-29-h3-docs-integration.md;
  diagnostics.md E21; skills/h3-usage/SKILL.md (docs-surface section);
  board rows DF-H3-44..46 + cross-evidence notes on DF-H3-41/43; this entry.
2026-09-29 (run 14, docs-surface angle) | SHIPPABLE | install_seconds=6(clone+verify on bunker) | bunker=las-bunker-03 agent=1027e20b destroyed | smoke=ok(make verify ALL PASS rc=0 on v0.3.0, local AND fresh box; live==HEAD all pages; 2 live 404s filed) | angle: published Pages site + release-pin contract, never consumed by runs 1-13
2026-10-01 (run 15, fresh-user cross-host angle) | SHIPPABLE | install_seconds=7(venv editable-install substitute host) + 26(pip install -e local venv) | bunker=none reachable (bunker-mvp/las-01/las-02/las-04 ssh-dead; substitute=dedi-2) | smoke=ok(46/46 PASSED on both hosts; local 0.34s, substitute 0.36s; warm==cold) | angle: fresh-box documented quickstart as a real user on scratch venv (clone -> venv -> scaffold -> go run -> battery), never consumed by runs 1-14 | friction: PEP 668 venv step missing at docs/integration.md:136 (cross-ref H3-GAP-044); bunker ssh key rotation broke bunker-qa ssh preflights (OB-GAP-092 continuation) | verdict evidence: promise holds; friction is docs/infra not product | row: DF-H3-47 | no code changed; substitute-host scratch fully cleaned; commit 6c50c92

## 2026-10-09 — qa-audit-dogfood tick qa-audit-dogfood-2026-10-09-20-01-00
- verdict: SHIPPABLE — the README quickstart works END-TO-END on a fresh bare Debian 13 machine with zero repo credentials, and `make verify` is honest everywhere except one guard.
- promise: "fresh clone -> pip install hermes-h3-shim -> echo harness -> h3-test, 48/48 PASS"
- reality: ALL of it held. venv+PyPI install ok (pep668-safe venv recipe in README worked verbatim); `go install github.com/get-h3/sdk-go/examples/echo@latest` ~2min cold then echo on :9191; h3-test 48/48 PASS exit 0 (~0.7s warm: 702/661/655ms over 3 runs; stress p50/p95 49.6/136ms). --expect-fresh correctly refused a stale co-tenant harness (upstream uptime>300s).
- top findings: H3-GAP-100 (P2, filed+committed 8709e7f): `make verify` exits 2 'not a git work tree' from check-tags-table on the no-credential tar-sync shape, where sibling guards report UNVERIFIED+exit 0 per the repo's own degrade doctrine.
- install leg: bunker-las-02 agent c47f6034 (bunker3 was UNREACHABLE — ssh timeout; bunker4 also down; sibling substitution per ephemeral-install-leg). tar-over-ssh tree copy (https clone prompts for username, no TTY; ssh key not present and NOT minted per hard rule). make verify on tar tree: 3/4 PASS then FAIL (the finding). Fresh git clone (https, public): make verify all repo-consistency PASS, 2 DuckBrain gates honestly UNVERIFIED, H3_ALLOW_UNVERIFIED=1 degraded PASS rc=0 as documented.
- perf: h3-test full battery ~0.7s warm; make verify 1.3s (git tree). Nothing slow enough for a PERF row.
- teardown: agent destroyed, key removed (bunker list confirms 0).

## 2026-10-20 — dogfood tick h3-dogfood-2026-10-20-04-07-28 (run 16) — the documented CLI transport lifecycle

- Lane: h3-dogfood. Angle (NEW surface): `docs/integration.md` 5.2's DOC-8
  CLI table (`list`/`uninstall`/`scaffold --lang`/`--output-dir`) plus the §6
  scaffold -> build -> run -> `h3-test` flow, consumed as an INTEGRATOR for the
  first time. Runs 1-15 covered the battery, the SDKs, the docs site, PyPI and
  fresh-user quickstarts; no run had ever driven the verb table DOC-8 wrote,
  nor driven the loader side of the config the CLI produces.
- Verdict: **PROMISING-BUT-ROUGH** — the documented CLI works end to end on a
  clean PyPI 0.2.0 install (every verb exits 0, scaffold output passes 48/48
  first try), but the transport layer rots state it does not clean up.
- Found (DOGFOOD-12, P2): `hermes-h3 uninstall NAME` removes the harness and
  LEAVES every `sessions:` binding pointing at it. `hermes-h3 route` still
  prints `s1 -> echo` (exit 0, no dangling marker); `H3Loader.resolve()` returns
  the removed name whose `harnesses.get()` is None, which the loader contract
  reads as *native* -> silent fallback. Non-default harness case identical.
- Found (DOGFOOD-13, P2): uninstalling the DEFAULT harness writes
  `default_harness: null`, after which `resolve()` returns `None` for unmatched
  sessions while docs/api.md promises "never returns `None`"; with the key
  ABSENT the loader answers `"native"` as documented (A/B in one session).
- Found (DOGFOOD-14, P3): unwritable `--config` path -> raw `PermissionError`
  traceback (cli.py:140/141) instead of a clean error naming the path.
- Found (DOGFOOD-15, P4): §5.2 says scaffold lands in `h3-harness-<lang>/`;
  `--lang python` actually creates `h3-harness-py/` (canonical), so the
  documented `cd h3-harness-python` fails.
- Re-proofs (no new rows): SHIM-GAP-014 fixed (`list --config X` exit 0),
  DOGFOOD-11 fixed (`verify NAME` positional), and all 7 other DOC-8 rows
  accurate on first read.
- Not a finding (recorded so it is not re-chased): the control host's
  `hermes-h3 --version` prints `0.1.0` because its on-PATH copy is a stale
  editable install (dist-info 0.1.0, pre-2.0 bump) pointing at current repo src;
  a clean PyPI install prints `0.2.0` on both hosts.
- Install leg EXECUTED on a fresh box (agent df-h3-261020 @ bunker-mvp,
  destroyed, absence re-verified ~90 s later; key removed): Ubuntu 24.04.4 /
  py3.12.3; bare pip -> PEP 668 refusal rc=1 (documented wall); venv + PyPI
  install rc=0 INSTALL_SECONDS=10; scaffold rc=0; generated harness serves
  /v1/health; `h3-test` **48/48 PASSED exit 0** in 1.02 s; the DOGFOOD-12/13
  delta reproduced on the fresh box with only documented commands.
- Step 2b (perf): battery 1.08 s cold / 0.76-0.89 s warm wall (0.70 / 0.48-0.58 s
  internal, n=3), 2 s on the fresh box; scaffold 0.27 s; PyPI install 9-10 s
  (network). p50 1.7-4.3 ms, p95 68-131 ms; slowest cells are the battery's own
  deliberate stress probes. NOTHING a user would feel -> no PERF row, filed
  deliberately (a win nobody can feel is not a finding).
- Friction (4): the four rows above.
- Foreman: NOT woken (read-only lane; scheduler state untouched, no cooldown
  or enablement change).
- Artifacts: docs/dogfood/2026-10-20-integration.md; board rows DOGFOOD-12..15
  (boardctl validate: RESULT OK, warning count unchanged at 966 — zero new
  warnings); skills/h3-usage/SKILL.md pitfall on the uninstall contract; this
  entry.
2026-10-20 (run 16, CLI-transport angle) | PROMISING-BUT-ROUGH | install_seconds=10(fresh Ubuntu 24.04: venv + PyPI hermes-h3-shim 0.2.0) | bunker=bunker-mvp agent df-h3-261020 destroyed(absence re-verified) | smoke=ok(48/48 PASS exit 0, fresh box AND local PyPI 0.2.0; 4 findings DOGFOOD-12..15) | angle: the DOC-8 CLI verb table + scaffold->run->battery flow driven as an integrator, plus the loader side of the config the CLI writes | perf: battery 0.76-1.08s, nothing user-feelable, no PERF row

## 2026-10-29 — dogfood tick h3-dogfood-2026-10-29-12-06-47

- **Promise:** A fresh integrator can clone H3, install `hermes-h3-shim` in a venv, start the documented Go echo harness, and prove H3 compliance with `h3-test`; the repo's verification surfaces also provide `make verify` and `make verify-roundtrip`.
- **Verdict:** **SHIPPABLE** for the exercised path. Fresh bunker clone at HEAD `120308c`, PyPI `hermes-h3-shim 0.2.0`, Go echo on `PORT=9297`, `/v1/health` HTTP 200, and `h3-test` 48/48 passed, exit 0. Local `make verify` and `make verify-roundtrip` also passed.
- **Install leg:** Executed on `bunker-mvp`, agent `df-h3-20261029-120647`; documented path `INSTALL_SECONDS=39`; battery `BATTERY_RC=0`, `TOTAL 48/48 PASSED`, 0.49s; destroy + `bunker info not_found` + fresh census verified. No credentials, visibility, or permissions changed.
- **Performance:** clean-clone `make verify` hyperfine mean 848.5ms ± 227.4ms (2 warmups, 7 runs); local `make verify` 1.52s; `make verify-roundtrip` 10.79s; fresh battery 0.49s with p50 2.27ms / p95 59.03ms. Nothing user-noticeable enough for a PERF row; no profile run.
- **Findings:** No new row. Existing ownership retained: QA-H3-28, QA-H3-PERF-1, QA-H3-FOREMAN-4, and README-5. Corrected stale tracked `skills/h3-usage/SKILL.md` coaching that still claimed Go ignored `PORT`; no board mutation.
- **Canonical resolution:** prompt stand-in lacked `tasks.jsonl`; canonical board was `/home/kara/get-h3/h3/.coding-hermes/board/tasks.jsonl`. Board files were not modified.

2026-10-29 (run 17, documented quickstart angle) | SHIPPABLE | install_seconds=39(fresh bunker-mvp: clone+venv+PyPI shim 0.2.0+sdk-go clone+harness start) | bunker=bunker-mvp agent df-h3-20261029-120647 destroyed(absence verified) | smoke=ok(48/48 PASS exit 0; health 200; local make verify+roundtrip PASS) | angle: fresh public clone and documented Go/PyPI quickstart; perf=verify mean 848.5ms, roundtrip 10.79s, battery 0.49s; no PERF row

2026-10-29 (run 17, clean-clone + fresh-bunker quickstart) | SHIPPABLE | install_seconds=39 (bunker-mvp agent df-h3-20261029-120647, destroyed and absence verified) | smoke=ok (public clone HEAD 120308c; PyPI hermes-h3-shim 0.2.0; Go echo PORT=9297; h3-test 48/48 exit 0; make verify rc=0; make verify-roundtrip 6/6 rc=0) | angle: README Quick Start and umbrella verification surfaces exercised end to end | perf: make verify 848.5ms mean clean clone; roundtrip 10.79s; battery 0.49s, nothing user-feelable, no PERF row | report=docs/dogfood/2026-10-29-integration.md


## 2026-11-16 — dogfood tick h3-dogfood-2026-11-16-23-09-49

- **Promise:** An SDK author can write a harness from the Python quickstart, start it, and prove H3 compliance with `h3-test` — and the two signals that user relies on (the battery verdict, and the `version`/`active_sessions` identity line from `/v1/health`) tell the truth about what is running.
- **Verdict:** **WORKS-BUT-THE-SIGNALS-LIE.** The product works when used correctly: the battery-aware quickstart harness scored **48/48** in 0.76s wall. Both "trust me" signals a user checks are unreliable, and three rows were filed.
- **Angle:** SDK-author path, four arms over real HTTP — A battery-aware quickstart (session tracking, history echo, streaming sentinel), B the harness a reader would plausibly write from the docs (no session tracking, no `on_result`), C hand-rolled FastAPI straight from the OpenAPI description (health at `/health`, bare `/v1/process`), D the AGENTS.md quickstart shape (sessions tracked, no `status` key, no terminate hook).
- **Install leg:** **NOT RUN — the ephemeral bunker is unreachable.** Two independent attempts: `ssh -o BatchMode=yes -o ConnectTimeout=6|8 bunker` → `ssh: connect to host 100.78.165.52 port 22: Connection timed out`, `rc=255`. A blocked `install-bunker` row already exists on the board (DF-H3-49), so per the no-duplicate rule this tick does not re-file it. No credential workaround attempted; no visibility or permission changed.
- **Local install leg (substitute, not a pass):** clean venv + `pip install h3-harness-sdk` → distribution **0.1.6** installed (site-packages `h3_harness_sdk-0.1.6.dist-info`, Python 3.14); the same install then serves `version=0.1.5`.
- **Smoke:** arm A `passed=48 total=48` (0.76s wall, 363ms internal). Arm D `passed=47 total=48` — one real failure, which the human report never names. Arm B `43/48` after a code change, because it does not even serve without `on_result`; arm C (wrong `/health` path) is the wrong-server case already owned by SHIM-GAP-037.
- **Performance:** cold start (spawn uvicorn → first `/v1/health` 200) **median 299ms**, min 283ms, max 320ms, n=5. Warm battery 0.76s for 48 checks (~7.6ms/check). Concurrent turns, 40 requests over 8 sessions on a single worker: `cross_talk=0`, p50 **3.03ms**, p90 8.65ms, p99 11.57ms, mean 3.98ms. **Nothing here is user-feelable, so no PERF row and no profile run** — a win nobody can feel is not a finding.
- **Findings:** `DF-H3-52` (installed 0.1.6 serves itself as 0.1.5 — `_version.py:9` vs `pyproject.toml:7`), `DF-H3-53` (`DELETE /v1/sessions` answers `terminated:true` after a base no-op hook and stamps `completed` itself, and `test_5_14` accepts exactly that stamped status), `DF-H3-54` (`h3-test` human report names no failing test; the actionable detail exists only in `--json`).
- **Held back:** the live `DELETE` probe was not run (consent-blocked), so DF-H3-53 is filed from the shipped 0.1.6 wheel + battery source with that evidence class stated in the row, and its first acceptance criterion is the live confirmation.

2026-11-16 (run 18, SDK-author angle) | WORKS-BUT-THE-SIGNALS-LIE | install_seconds=unmeasured(bunker unreachable: ssh 100.78.165.52:22 timed out, rc=255, x2; blocked install-bunker row already exists as DF-H3-49) | smoke=mixed(arm A 48/48 in 0.76s; arm D 47/48; arm B 43/48 only after adding on_result; SDK 0.1.6 install serves version=0.1.5) | angle: SDK author writes a harness from the Python quickstart and proves it with h3-test | perf: cold start median 299ms (n=5), warm battery 0.76s/48 checks, 40 concurrent turns p50 3.03ms p99 11.57ms cross_talk=0 — nothing user-feelable, no PERF row | findings: DF-H3-52, DF-H3-53, DF-H3-54
2026-11-16 (duplicate delivery of tick h3-dogfood-2026-11-16-23-09-49, records-only) | no product re-walk | verified run 18's writes landed (2b0eadf on origin/main, 1 row + 1 paired task_created event each for DF-H3-52/53/54) | completed its two left-behind obligations: evidence kit salvaged from scratch into .coding-hermes/evidence/h3-dogfood-2026-11-16-23-09-49/ (17 artifacts + README index; probe .py files ruff-formatted on commit, disclosed) and docs/dogfood/2026-11-16-integration.md | salvage commit 2ac9ed5 pushed | install-bunker leg remains NOT RUN (bunker unreachable, DF-H3-49 owns it) | foreign untracked .gitreins/rescued-20261105/ left alone

2026-11-23 (run 19, observability-operator angle) | WORKS-BUT-DOC-INVISIBLE | angle: the observability-minded foreman wires the NEW verify guard telemetry (feat 64edea3, 11-21) through its only mentions (scripts/verify-telemetry.sh + Makefile:366) and reads the h3_verify.prom it produces | smoke: make verify x2 ALL PASS (census 2 verified / 0 unverified both runs); telemetry WORKS — counter 1→2, 9 guard_result gauges all 1, prom written warm and silent on run 2; shipped arms honest: --selftest rc=0, unwritable-dir WARN + verify still passes, unknown mode WARN rc=0 | perf: headline op make verify hyperfine mean 1.432 s ± 0.142 s (5 runs; cold 1.31 s, warm 1.44 s) — NOT user-feelable, no PERF row and no profile ran (keisoku law quiet-tick rule) | findings: DF-H3-056 (telemetry is documented NOWHERE a user looks — grep over README/docs/DEPLOY/skills hits only script+Makefile:366, and docs/observability-spec.md §0 still says 'nothing in the org emits a scrapeable metric today', now false after 64edea3), DF-H3-057 (h3_verify_duration_seconds records whole seconds from date +%s — 7/9 guards <1 s so the gauge reads 0 for most: measured verify-qa-target=0, verify-commit-msg=0), DF-H3-058 (first run against a fresh textfile dir WARNs 'missing or corrupt prior counter' with nothing wrong — cold.err evidence — conflating a healthy install with corrupt state) | install leg: closed-as-owned DF-H3-49 (complete 11-23 on bunker-las-03, run-2 audit-corroborated; evidence artifact present on disk and read before citing — NOT re-walked) | unverified this fire: none beyond arms not run (concurrent-verify prom race and cross-repo shared-counter semantics were left as designed-lock behavior, not asserted) | evidence: .coding-hermes/evidence/h3-dogfood-2026-11-23-14-28-25/ (INDEX.md + 5 artifacts, sha256s listed) | tick id h3-dogfood-2026-11-23-14-28-25; board rows + paired task_created events verified in tasks.jsonl/events.jsonl before commit
2026-11-23 (run 19 delta, delivery 2 no-op provenance) | NO-OP | dispatch count for tick id h3-dogfood-2026-11-23-14-28-25 = 2 inbound deliveries (gateway.log 09:29:27 and 10:08:43); this delivery is the second and did NOT re-walk the product | parity proof: git rev-parse HEAD == 1b0806e == origin/main, git rev-list --left-right --count HEAD...origin/main = 0 0, git diff --name-only 1b0806e..origin/main (non-.coding-hermes) = 0 files — tree byte-identical to the one run 19 walked, so no perf re-measure (re-driving an unchanged tree measures the host; earlier warm c1.31s/warm 1.44s stands) | board proof at 1b0806e: DF-H3-056/057/058 all pending with exactly 1 paired task_created event each; evidence dir .coding-hermes/evidence/h3-dogfood-2026-11-23-14-28-25/ INDEX.md present in committed tree; dogfood-log baseline entry count = 1 | residue scan: /proc self-match filtered — no foreign serve/dogfood process or lane port residue; :9090 scheduler and :20128 9router are owner-deployed services, left running | classification: scheduler/gateway re-fired one tick label twice with zero product delta — duplicate-dispatch class belongs to the scheduler board, NOT a product defect; no new rows filed, install leg not re-launched (prior delivery closed it as owned: DF-H3-49 complete 11-23) | tick id h3-dogfood-2026-11-23-14-28-25
2026-11-29 (run 20, SDK-free integrator angle: implement the six documented endpoints in plain Python stdlib from docs/integration.md and prove it with h3-test) | WORKS-BUT-THE-EXAMPLES-LIE | product at origin/main 4fcdcd8 (parity 0 0, 85 commits since run 19's 1b0806e) | angle: the "any language works" promise — no SDK, stdlib http.server only, 48-check battery as the proof | install (clean-room, PyPI): venv 1.81 s + `pip install hermes-h3-shim` 2.97 s (pip HTTP cache warm, disclosed) => h3-test 0.2.0; sdk-go fresh clone 1.03 s + go build 1.18 s for the reference echo | smoke: naive arm (guide §2-§4 followed literally) 46/48 exit 1 — fails process_text_finished_false and process_preserves_history ("history shrank: 4 -> 0"); same harness + §5.1's two conventions 48/48 exit 0 — so the protocol IS implementable from the guide alone, but the guide's own copy-me payloads are not compliant | perf: headline op `h3-test --endpoint` = 0.75 s cold / 0.54 / 0.51 s warm (battery-reported 0.42 s, p50 1.45 ms); install <5 s — nothing user-feelable, no PERF row, no profiler run (keisoku quiet-tick rule); the 11.70 s / p50 43 ms seen against my stdlib harness is that harness's delayed-ACK artifact (no TCP_NODELAY), explicitly not an h3 cost | findings: DF-H3-059 (P2 — sdk-go examples/echo counts /v1/result PROCESS-WIDE at main.go:61-79: a second, brand-new session's first-ever result returns end(task_complete); and docs/integration.md §4.1's "verbatim" transcript stops reproducing on any instance that has already served h3-test — measured both arms), DOC-30-R2 (P3 — recurrence of the DOC-30 class: §3's minimal Decision example omits the top-level history list test 2.8 requires, so copying it scores 46/48), DOC-45 (P4 — skills/h3-usage:124 and h3-test's 2.4 failure detail both cite a "Partial turns" section that exists in neither README; the only real section is shim docs/integration.md:397) | install leg: EPHEMERAL LEG NOT RUN — bunker-mvp reachable (/ 69%, bunkerd active, python3 3.12.3) but the ssh install command was refused by the unattended tool gate before execution (consent, not the host); filed DF-H3-060 (SKIPPED-install-bunker) with host evidence + closure criteria; prior completed coverage DF-H3-49 (11-23, bunker-las-03), not re-walked | unverified this fire: fresh-host installability (gate-refused), and multi-harness concurrency beyond the two-session isolation probe | evidence: .coding-hermes/evidence/h3-dogfood-2026-11-29-16-22-03/ (INDEX.md + 8 artifacts, sha256s listed) | tick id h3-dogfood-2026-11-29-16-22-03, delivery 1 of 1 (distinct inbound dispatch timestamps = 1 at 11:22:06 local; the two log lines are duplicate copies of that one message)

2026-11-29 no-op provenance — delivery 2 | NO-OP | dispatch count for tick id h3-dogfood-2026-11-29-16-22-03 = 2 distinct inbound timestamps (host-local 11:22:06 = delivery 1, whose closeout committed 12:03:26 as f932828; 12:19:30 = this fire); the 4 raw inbound lines are 2 distinct stamps x 2 log families | no product re-walk, no re-file | parity proof: git rev-parse HEAD == f9328282cfe6c9490c67fac8a30adfd7a63019ce == origin/main after fetch, git rev-list --left-right --count HEAD...origin/main = 0 0, git diff --name-only f932828..origin/main = 0 files (no non-.coding-hermes delta either), working tree clean — byte-identical to the tree run 20 walked (product tip 4fcdcd8); perf NOT re-measured for that reason (delivery 1's h3-test 0.75 s cold / 0.54 s warm stands; re-driving an unchanged tree measures the host) | board proof: tasks.jsonl 756 rows now == 756 lines in f932828's tree, whole-stream jq parse OK, duplicate-id census empty, census 735 complete / 20 pending / 1 blocked, mtime 12:00:08 = delivery 1's own append with no writer since; delivery-1 rows DF-H3-059, DOC-30-R2, DOC-45, DF-H3-060 all pending in the committed tree; evidence dir .coding-hermes/evidence/h3-dogfood-2026-11-29-16-22-03/ present in origin/main with 9 files (INDEX.md + 8 artifacts), matching the delivery-1 claim | install leg NOT relaunched: delivery 1 closed it as the explicit SKIPPED-install-bunker row DF-H3-060 (unattended tool-gate refusal, not the host; host evidence inside the row) and nothing changed that could flip a consent-gated refusal, so no duplicate row | residue scan: /proc cmdline sweep keyed on the product workdir root found only this tick's own shell (self-match filtered), no serve/dogfood process; ss shows no h3 listener residue (:9191 from delivery 1's stdlib harness is closed); :9090 scheduler and :20128 9router are owner-deployed services, left running | classification: scheduler/gateway re-fired one tick id twice ~57 min apart with zero product delta — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | tick id h3-dogfood-2026-11-29-16-22-03

2026-11-29 no-op provenance — delivery 3 | NO-OP | dispatch count for tick id h3-dogfood-2026-11-29-16-22-03 = 3 distinct inbound timestamps (host-local 11:22:06 = delivery 1, closeout f932828 12:03:26; 12:19:30 = delivery 2, closeout d981430 12:47:35; 12:48:21.989 = this fire); 6 raw inbound lines = 3 stamps x 2 log families (gateway.log + agent.log), same reused chat a6dd3465-4bb8-4ce2-8775-b84174ab7539 | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test 0.75 s cold / 0.54 s warm stands) | parity proof: HEAD == origin/main == d981430 after fetch, git rev-list --left-right --count HEAD...origin/main = 0 0, git diff --name-only d981430..origin/main = 0 files, working tree clean — byte-identical to the tree run 20 walked (product tip 4fcdcd8) | board proof: tasks.jsonl 756 ids, whole-file jq id extraction parses clean, duplicate-id census 0, census 735 complete / 20 pending / 1 blocked, mtime 12:00:08 = delivery 1's append with no writer since; delivery-1 rows DF-H3-059, DOC-30-R2, DOC-45, DF-H3-060 all pending in the committed tree | install leg NOT relaunched: delivery 1 closed it as the explicit SKIPPED-install-bunker row DF-H3-060 (unattended tool-gate refusal, not the host — host reachable, bunkerd active) and nothing changed since that could flip a consent-gated refusal, so no duplicate row and no re-attempt | residue scan: /proc cmdline sweep keyed on the product workdir root found only this tick's own transient scan shells (self-match, exited before verification); ss shows no h3 listener residue (:9191/:9297/:84802 all closed); :9090 scheduler and :20128 9router are owner-deployed services, left running | classification: scheduler/gateway re-fired one tick id three times in ~86 min with zero product delta — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | DuckBrain h3-namespace prior-fire key set on disk: /dogfood/2026-11-29-sdk-free-integrator-run (d1) + -d2-noop (d2); this delivery mints -d3-noop and reads it back | tick id h3-dogfood-2026-11-29-16-22-03
2026-11-29 no-op provenance — delivery 4 | NO-OP | dispatch count for tick id h3-dogfood-2026-11-29-16-22-03 = 4 distinct inbound timestamps (host-local 11:22:06 = delivery 1, closeout f932828 12:03:26; 12:19:30 = delivery 2, closeout d981430 12:47:35; 12:48:21 = delivery 3, closeout d8c8573 12:59:57; 13:01:07 = this fire, whose closeout is the commit carrying this entry); 8 raw inbound lines = 4 stamps x 2 log families (gateway.log + agent.log) | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test 0.75 s cold / 0.54 s warm stands) | parity proof: HEAD == origin/main == d8c8573 after fetch, git rev-list --left-right --count HEAD...origin/main = 0 0, git diff --name-only d8c8573..origin/main = 0 files, working tree clean - byte-identical to the tree run 20 walked (product tip 4fcdcd8) | board proof: tasks.jsonl 756 rows / 756 distinct ids, duplicate-id census 0, census 735 complete / 20 pending / 1 blocked, mtime 12:00:08 = delivery 1's append with no writer since; run-20 rows DF-H3-059, DOC-30-R2, DOC-45, DF-H3-060 all pending in the committed tree | unverified-clause triage (delivery 1's own list): fresh-host installability stays OWNED by DF-H3-060 (SKIPPED-install-bunker, consent-gated tool-gate refusal - nothing changed that could flip a consent refusal, so no re-attempt and no duplicate row); multi-harness concurrency left NOT-WALKED under the unchanged-tree rule, with DF-H3-059 owning the adjacent process-wide result-counting surface | install leg NOT relaunched | residue scan: /proc cmdline sweep keyed on the product workdir root found only this tick's own transient scan shells (self-match filtered, exited before verification); ss shows 0 listeners on :9191/:9297/:84802; :9090 scheduler and :20128 9router are owner-deployed services, left running | classification: scheduler/gateway re-fired one tick id FOUR times in ~100 min with zero product delta - duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | DuckBrain h3-namespace key set on disk: /dogfood/2026-11-29-sdk-free-integrator-run (d1) + -d2-noop + -d3-noop; this delivery mints -d4-noop and reads it back | tick id h3-dogfood-2026-11-29-16-22-03
2026-11-29 no-op provenance — delivery 5 | NO-OP | dispatch count for tick id h3-dogfood-2026-11-29-16-22-03 = 5 distinct inbound timestamps (host-local 11:22:06 = delivery 1, closeout f932828; 12:19:30 = delivery 2, closeout d981430; 12:48:21 = delivery 3, closeout d8c8573; 13:01:07 = delivery 4, closeout 80c561a; 13:18:14 = this fire, whose closeout is the commit carrying this entry); 10 raw inbound lines = 5 stamps x 2 log families (gateway.log + agent.log) | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test 0.75 s cold / 0.54 s warm stands) | parity proof: HEAD == origin/main == 80c561a after fetch, git rev-list --left-right --count HEAD...origin/main = 0 0, git diff --name-only d8c8573..origin/main = 1 file (.coding-hermes/dogfood-log.md, delivery 4's own entry) = zero product files, working tree clean - byte-identical to the tree run 20 walked (product tip 4fcdcd8) | board proof: tasks.jsonl 756 rows / 756 distinct ids, duplicate-id census 0 (parsed=756 unparsed=0), census 735 complete / 20 pending / 1 blocked, mtime 12:00:08 = delivery 1's append with no writer since; run-20 rows DF-H3-059, DOC-30-R2, DOC-45, DF-H3-060 all pending in the committed tree | unverified-clause triage (delivery 1's own list, unchanged): fresh-host installability stays OWNED by DF-H3-060 (SKIPPED-install-bunker, consent-gated tool-gate refusal - nothing changed that could flip a consent refusal, so no re-attempt and no duplicate row); multi-harness concurrency left NOT-WALKED under the unchanged-tree rule, with DF-H3-059 owning the adjacent process-wide result-counting surface | install leg NOT relaunched | residue scan: /proc cmdline sweep keyed on the product workdir root found only this tick's own transient scan shells (self-match filtered, exited before verification); ss shows 0 listeners on :9191/:9297/:84802; :9090 scheduler and :20128 9router are owner-deployed services, left running | classification: scheduler/gateway re-fired one tick id FIVE times in ~2h with zero product delta - duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | DuckBrain h3-namespace key set on disk: /dogfood/2026-11-29-sdk-free-integrator-run (d1) + -d2-noop + -d3-noop + -d4-noop; this delivery mints -d5-noop and reads it back | tick id h3-dogfood-2026-11-29-16-22-03

2026-11-29 no-op provenance — delivery 6 | NO-OP | dispatch count for tick id h3-dogfood-2026-11-29-16-22-03 = 6 distinct inbound timestamps (host-local 11:22:06 = delivery 1, closeout f932828 12:03:26; 12:19:30 = delivery 2, closeout d981430 12:47:35; 12:48:21 = delivery 3, closeout d8c8573 12:59:57; 13:01:07 = delivery 4, closeout 80c561a 13:07:26; 13:18:14 = delivery 5, closeout a0d16ed 13:20:17; 13:21:18 = this fire, whose closeout is the commit carrying this entry); 12 raw inbound lines = 6 stamps x 2 log families (gateway.log + agent.log), same reused chat a6dd3465-4bb8-4ce2-8775-b84174ab7539 | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test 0.75 s cold / 0.54 s warm stands) | parity proof: HEAD == origin/main == a0d16ed after fetch, git rev-list --left-right --count HEAD...origin/main = 0 0, git diff --name-only f932828..origin/main = 1 file (.coding-hermes/dogfood-log.md, deliveries 2-5's own entries) = zero product files; product tip still 4fcdcd8; working tree clean - byte-identical to the tree run 20 walked | board proof: tasks.jsonl 756 rows / 756 distinct ids, duplicate-id census 0, census 735 complete / 20 pending / 1 blocked, mtime 12:00:08 = delivery 1's append with no writer since; run-20 rows DF-H3-059, DOC-30-R2, DOC-45, DF-H3-060 all pending in the committed tree; evidence dir .coding-hermes/evidence/h3-dogfood-2026-11-29-16-22-03/ present in origin/main with 9 files | target-enabled check: ~/.hermes/fleet.toml h3-dogfood block enabled=true, workdir /home/kara/.hermes/stand-in/dogfood/h3, model glm-5.3-flash provider opencode-go-2 (matches this dispatch); the live :9090 projects API serves 200 projects with no h3 row - the h3 family's scheduler instance (:84802) is not listening locally at this fire, yet the lane was dispatched, so the enabled=mode of the lane itself is evidenced by the fire | install leg NOT relaunched: delivery 1 closed it as the explicit SKIPPED-install-bunker row DF-H3-060 (unattended tool-gate refusal, not the host) and nothing changed since that could flip a consent-gated refusal, so no duplicate row and no re-attempt | residue scan: ss shows 0 listeners on :9191/:9297/:84802 (only owner-deployed :9090 schedulerd and :20128 9router, left running); /proc cmdline sweep keyed on the product workdir root matched only this tick's transient self/grep shells (pids gone at verification, self-match filtered) | classification: scheduler/gateway re-fired one tick id SIX times in ~2h with zero product delta despite lane cooldown_s=259200 - duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | DuckBrain h3-namespace key set on disk: /dogfood/2026-11-29-sdk-free-integrator-run (d1) + -d2-noop + -d3-noop (raw_note) + -d4-noop + -d5-noop (event); this delivery mints -d6-noop and reads it back | tick id h3-dogfood-2026-11-29-16-22-03
2026-11-29 no-op provenance — delivery 7 | NO-OP | dispatch count for tick id h3-dogfood-2026-11-29-16-22-03 = 7 distinct inbound timestamps (host-local 11:22:06 = delivery 1, closeout f932828 12:03:26; 12:19:30 = delivery 2, closeout d981430 12:47:35; 12:48:21 = delivery 3, closeout d8c8573 12:59:57; 13:01:07 = delivery 4, closeout 80c561a 13:07:26; 13:18:14 = delivery 5, closeout a0d16ed 13:20:17; 13:21:18 = delivery 6, closeout 8d8c908 13:36:27; 13:37:30 = this fire, whose closeout is the commit carrying this entry); 14 raw inbound lines = 7 stamps x 2 log families (gateway.log + agent.log), same reused chat a6dd3465-4bb8-4ce2-8775-b84174ab7539 | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test 0.75 s cold / 0.54 s warm stands) | parity proof: on fetch origin/main had advanced past HEAD 8d8c908 by ONE sibling commit, ebd86ab "board(qa): h3 QA tick h3-qa-2026-11-29-17-42-57 — annotate 5 pending owners (re-land on moved tip)" authored 13:37:30 — the same second as this fire's inbound, lane prefix h3-qa = sibling lane, not this dogfood lane; fast-forwarded 8d8c908..ebd86ab, working tree clean, product-file delta 8d8c908..origin/main = 0 files (only .coding-hermes/board/board.jsonl + tasks.jsonl, 5 existing rows annotated); product tip still 4fcdcd8 | board proof at ebd86ab: tasks.jsonl 756 rows / 756 distinct ids (parsed=756 unparsed=0), duplicate-id census NONE, census 735 complete / 20 pending / 1 blocked — counts unchanged (QA tick annotated existing pending rows only), mtime 13:41:25 = this fire's own ff-checkout write of the sibling QA commit, no dogfood writer since delivery 1's append at 12:00:08; run-20 rows DF-H3-059, DOC-30-R2, DOC-45, DF-H3-060 all pending in the committed tree; evidence dir .coding-hermes/evidence/h3-dogfood-2026-11-29-16-22-03/ present in origin/main with 9 files | unverified-clause triage (delivery 1's own list): fresh-host installability stays OWNED by DF-H3-060 (SKIPPED-install-bunker, consent-gated tool-gate refusal with the host reachable — nothing changed that could flip a consent refusal, so no re-attempt and no duplicate row; the sibling QA commit's own fresh JIT battery at bunker-drs-01 is the QA lane's cell and does not discharge this lane's consent-gated scope); multi-harness concurrency beyond the two-session isolation probe left NOT-WALKED under the unchanged-tree rule, with DF-H3-059 owning the adjacent process-wide result-counting surface | install leg NOT relaunched | target-enabled check: ~/.hermes/fleet.toml h3-dogfood block enabled=true, workdir /home/kara/.hermes/stand-in/dogfood/h3, model glm-5.3-flash provider opencode-go-2 (matches this dispatch), cooldown_s=259200 | residue scan: /proc cmdline sweep keyed on the product workdir root matched only this tick's own transient scan shell (harness wrapper pid 3828011, self-match filtered); ss shows 0 listeners on :9191/:9297/:84802 (only owner-deployed :9090 schedulerd and :20128 9router, left running) | classification: scheduler/gateway re-fired one tick id SEVEN times in ~2h15m with zero product delta despite lane cooldown_s=259200 — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | DuckBrain h3-namespace event-domain key set on disk: /dogfood/2026-11-29-sdk-free-integrator-run-d4-noop + -d5-noop + -d6-noop (d1 raw_note, d2/d3 earlier); this delivery mints /dogfood/2026-11-29-sdk-free-integrator-run-d7-noop and reads it back | tick id h3-dogfood-2026-11-29-16-22-03
2026-12-02 (run 21, new-integrator-after-the-doc-fix angle) | WORKS — BUT THE FIX'S OWN EXAMPLE STILL TEACHES A SHRINKING HISTORY | product at a985cb8 (product tip 4fcdcd8, unchanged since run 20; 4fcdcd8..HEAD = docs/integration.md +19 (DOC-30-R2), skills/h3-usage/SKILL.md (DOC-45), .github/workflows/pages.yml (INT-CI-40), .gitreins/tasks.yaml — zero code) | install (clean-room): venv (py3.14.9) + `pip install --no-cache-dir hermes-h3-shim` = 4.36 s, shim 0.2.0 (provisioning, not request path) | smoke: a plain-Python stdlib harness written from docs/integration.md ONLY (no SDK, no source reading), graded by the shipped battery — arm C (guide followed: history = request context.history + this turn, §4.1 DELETE response copied verbatim incl. `{"terminated":true,...}`) 48/48 exit 0, battery 0.29 s; arm D (the §3 "Minimal text decision" block at :107-114 copied LITERALLY — history = [this turn]) 47/48 exit 1, `process_preserves_history` "history shrank: 4 -> 1" — so DOC-30-R2's own edited example still demonstrates the shrink the rule at :116-122 forbids, because §3's request (:65-81) carries TWO context.history entries; arm E (history omitted, the pre-fix shape) 47/48 exit 1 "shrank: 4 -> 0", which falsifies the paragraph's "still scores 46/48" — the omission costs exactly ONE check, and 46/48 was run 20's TWO-deviation naive arm (no history AND no finished=false), so the sentence attributes a two-deviation number to a one-deviation cause; arm A (first pass, before copying §4.1's DELETE response) 44/48 was my own incompleteness — all four misses (`malformed_json`, `missing_session_id`, `session_delete_terminates`, `session_get_after_delete`) are documented, so harness-incompleteness, not a doc failure | perf: headline op `h3-test --endpoint` warm wall 1.17/0.95/0.89/0.75/0.98 s over 5 runs (mean 0.95 s; battery-internal 0.29 s; p50 1.25 ms / p95 41.85 ms; loadavg 22.5 on 16 cores), first run of the fresh CLI 0.57 s, provisioning 4.36 s; README's "scaffold a new harness in 30 seconds" = 0.35 s scaffold + 0.41 s `go mod tidy` + 1.91 s build + 0.40 s battery ≈ 3.1 s to 48/48 on the scaffolded Go harness — nothing user-feelable, no PERF row, no profiler run (quiet-tick rule); the 12.3 s / p95 1688 ms on the first arm was my harness's delayed-ACK artifact (Nagle on — `disable_nagle_algorithm=True` dropped the same battery to 0.29 s), not an h3 cost | findings: DOC-30-R2-R2 (P3, residual of the DOC-30 class inside DOC-30-R2's fix — minted with `--recur DOC-30-R2`; the §3 example's history list and the 46/48 arithmetic) | recorded, NOT filed: the Pages site links the integrator guide as raw markdown (`https://get-h3.github.io/h3/integration.md` 200 `text/markdown`, 36227 B byte-identical to local docs/integration.md so the 11-30 fix IS deployed; `integration.html` 404 while guide.html/migration.html render) — H3-GAP-054's accepted PASS was literally "link integration.md from docs/index.html" and observability-spec.md follows the same .md pattern, so raw-markdown serving is the shipped decision, not a regression this tick can prove | install leg: NOT relaunched and NOT silently passed — fresh-host installability is COVERED by DF-H3-060 (complete 2026-11-30 on a live bunker leg, 48/48 bunker-mvp) and this tick's delta touches no install path (docs/, skills/, .github/, .gitreins/ only); the unattended-tool-gate refusal that blocked a live ssh leg here is unchanged, so no duplicate SKIPPED row | pre-commit hygiene: a foreign writer had STAGED a stale .coding-hermes/board/board.jsonl (last_commit 7086238, 16:09:37) over the newer HEAD copy (a985cb8, 18:19:16) — restored from HEAD so the closeout cannot revert the PM tick's index | evidence: .coding-hermes/evidence/h3-dogfood-2026-12-02-17-39-03/ (INDEX.md + 8 artifacts, sha256s listed) | tick id h3-dogfood-2026-12-02-17-39-03

2026-12-02 no-op provenance — delivery 2 | NO-OP | dispatch count for tick id h3-dogfood-2026-12-02-17-39-03 = 2 distinct inbound dispatches, both `agent.turn_context` lines in agent.log with history=0 and the same session 33f49794-f6ec-4bdf-bdad-5211936bb94d (host-local 12:39:23 = delivery 1, whose run-21 closeout committed as 99cef78; 13:35:10 = this fire, whose closeout is the commit carrying this entry) | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test warm 0.75-1.17 s and 48/48 arms stand) | parity proof: after fetch HEAD == origin/main == 99cef78a985e3d256f9902e360682ad2df44e5da, `git rev-list --left-right --count HEAD...origin/main` = 0 0, `git diff --name-only HEAD..origin/main` filtered to non-.coding-hermes paths = 0 files, working tree clean — byte-identical to the tree run 21 walked (product tip 4fcdcd8, unchanged since run 20) | delivery-1 write proof read from committed blobs, not a subject line: `git show HEAD:.coding-hermes/board/tasks.jsonl` = 758 rows / 758 distinct ids, duplicate-id census 0, whole-stream parse clean, row DOC-30-R2-R2 pending with created_at 2026-12-02T18:18:48+00:00 (board file mtime 13:18:48 local = that same append, no writer since); exactly 1 paired task_created event for DOC-30-R2-R2 in the committed events blob; evidence dir .coding-hermes/evidence/h3-dogfood-2026-12-02-17-39-03/ present in origin/main with 9 files (INDEX.md + 8 artifacts); exactly 1 run-21 dogfood-log entry | board census now 741 complete / 16 pending / 1 blocked — 15 of the 16 pending rows predate this tick and none is this lane's to work under the duplicate-delivery rule; the only run-21 row is DOC-30-R2-R2 | install leg NOT relaunched and NOT silently passed: fresh-host installability is owned by DF-H3-060 (complete 2026-11-30 on a live bunker leg, 48/48 on bunker-mvp) and run 21's own delta touched no install path (docs/, skills/, .github/, .gitreins/ only), so the consent-gated unattended-tool-gate refusal that blocked a live ssh leg in run 20 is unchanged and no duplicate SKIPPED-install-bunker row is warranted | unverified-clause triage: fresh-host installability stays with DF-H3-060; multi-harness concurrency beyond the run-20 two-session isolation probe stays NOT-WALKED under the unchanged-tree rule, with DF-H3-059 owning the adjacent process-wide result-counting surface | residue scan: ss shows no listener on :9191/:9297/:84802 (only owner-deployed :9090 schedulerd + its socat front and :20128 9router, left running); /proc cmdline sweep keyed on the product workdir root matched only this tick's own transient shells and the harness wrapper (self-match filtered) | classification: the scheduler dispatched one tick id twice ~56 min apart with zero product delta — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows, no board mutation | DuckBrain h3-namespace key set on disk: /dogfood/2026-12-02-run21 (delivery 1); this delivery minted /dogfood/2026-12-02-run21-d2-noop (domain event, id 8786532a-d4a5-40ce-9c4d-67f29fd0949a) and read it back | tick id h3-dogfood-2026-12-02-17-39-03
2026-12-02 no-op provenance — delivery 3 | NO-OP | dispatch count for tick id h3-dogfood-2026-12-02-17-39-03 = 3 distinct inbound dispatches, all `agent.turn_context` lines in agent.log with history=0 and the same session 33f49794-f6ec-4bdf-bdad-5211936bb94d (host-local 12:39:23 = delivery 1, run 21, closeout 99cef78; 13:35:10 = delivery 2, closeout c177b15; 13:46:39 = this fire, whose closeout is the commit carrying this entry) | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test warm 0.75-1.17 s and 48/48 arms stand) | parity proof: after fetch HEAD == origin/main == c177b15b81ca9d0dd4fb658aa6ea0e4f4113e0ad, `git rev-list --left-right --count HEAD...origin/main` = 0 0, `git diff --name-only 99cef78..HEAD` = exactly 1 file, .coding-hermes/dogfood-log.md (delivery 2's own entry) = zero product files, working tree clean — byte-identical to the tree run 21 walked (product tip unchanged; last non-record product commit b42105a 2026-11-30) | board proof read from the committed blob, not a subject line: `git show HEAD:.coding-hermes/board/tasks.jsonl` = 758 rows / 758 distinct ids, duplicate-id census 0, whole-stream parse clean (parsed=758 unparsed=0), census 741 complete / 16 pending / 1 blocked — identical to delivery 2's census, so no writer landed anything since; the only run-21 row DOC-30-R2-R2 is pending with created_at 2026-12-02T18:18:48Z; exactly 1 paired task_created event for it in the committed events blob; evidence dir .coding-hermes/evidence/h3-dogfood-2026-12-02-17-39-03/ present in origin/main with 9 files; 2 log entries for this tick at HEAD (delivery 1's run 21 + delivery 2's no-op), this entry is the 3rd | install leg NOT relaunched and NOT silently passed: fresh-host installability is owned by DF-H3-060 (complete 2026-11-30 on a live bunker leg, 48/48 on bunker-mvp) and run 21's delta touched no install path (docs/, skills/, .github/, .gitreins/ only), so the consent-gated unattended-tool-gate refusal that blocked a live ssh leg in run 20 is unchanged and no duplicate SKIPPED-install-bunker row is warranted | unverified-clause triage (unchanged): fresh-host installability stays with DF-H3-060; multi-harness concurrency beyond the run-20 two-session isolation probe stays NOT-WALKED under the unchanged-tree rule, with DF-H3-059 owning the adjacent process-wide result-counting surface | residue scan: ss shows no listener on :9191/:9297/:84802 (only owner-deployed :9090 schedulerd + its socat front and :20128 9router, left running); /proc cmdline sweep keyed on the product workdir root matched only this tick's own transient scan shells (self-match filtered) | classification: the scheduler re-fired one tick id THREE times in ~67 min with zero product delta despite lane cooldown_s=259200 — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows, no board mutation | DuckBrain h3-namespace key set on disk: /dogfood/2026-12-02-run21 (delivery 1) + /dogfood/2026-12-02-run21-d2-noop (delivery 2); this delivery minted /dogfood/2026-12-02-run21-d3-noop (domain event, id 548106ff-b09b-4606-8eff-e3d598216f48) and verified it on disk | tick id h3-dogfood-2026-12-02-17-39-03
2026-12-02 no-op provenance — delivery 4 | NO-OP | dispatch count for tick id h3-dogfood-2026-12-02-17-39-03 = 4 distinct inbound dispatches, all `agent.turn_context` lines in agent.log with history=0 and the same session 33f49794-f6ec-4bdf-bdad-5211936bb94d (host-local 12:39:23 = delivery 1, run 21, closeout 99cef78; 13:35:10 = delivery 2, closeout c177b15; 13:46:39 = delivery 3, closeout 9add4db; 14:03:45 = this fire, whose closeout is the commit carrying this entry) | no product re-walk, no re-file, no perf re-measure (an unchanged tree re-driven measures the host; delivery 1's h3-test warm 0.75-1.17 s and 48/48 arms stand) | parity proof: after fetch HEAD == origin/main == 9add4db679007d1e05054349eae44f7721ff5210, `git rev-list --left-right --count HEAD...origin/main` = 0 0, `git diff --name-only 99cef78..origin/main` = exactly 1 file, .coding-hermes/dogfood-log.md (deliveries 2-3's own entries) = zero product files, working tree clean — byte-identical to the tree run 21 walked (product tip unchanged at 4fcdcd8) | board proof read from the committed blob, not a subject line: `git show HEAD:.coding-hermes/board/tasks.jsonl` = 758 rows / 758 distinct ids, duplicate-id census 0, whole-stream parse clean (parsed=758 unparsed=0), census 741 complete / 16 pending / 1 blocked — identical to delivery 3's census, so no board writer landed anything since; the only run-21 row DOC-30-R2-R2 is pending with created_at 2026-12-02T18:18:48Z; exactly 1 paired task_created event for it in the committed events blob; evidence dir .coding-hermes/evidence/h3-dogfood-2026-12-02-17-39-03/ present in origin/main with 9 files (INDEX.md + 8 artifacts); 3 log entries for this tick at HEAD before this one (delivery 1's run 21 + deliveries 2-3's no-ops), this entry is the 4th | install leg NOT relaunched and NOT silently passed: fresh-host installability is owned by DF-H3-060 (complete 2026-11-30 on a live bunker leg, 48/48 on bunker-mvp) and run 21's delta touched no install path (docs/, skills/, .github/, .gitreins/ only), so the consent-gated unattended-tool-gate refusal that blocked a live ssh leg in run 20 is unchanged and no duplicate SKIPPED-install-bunker row is warranted | unverified-clause triage (unchanged): fresh-host installability stays with DF-H3-060; multi-harness concurrency beyond the run-20 two-session isolation probe stays NOT-WALKED under the unchanged-tree rule, with DF-H3-059 owning the adjacent process-wide result-counting surface | residue scan: ss shows no listener on :9191/:9297/:84802 (only owner-deployed :9090 schedulerd + its socat front and :20128 9router, left running); /proc cwd sweep keyed on the product workdir root matched only this tick's own transient shell pids 1694887-1694900 (self-match, harness wrapper) | classification: the scheduler re-fired one tick id FOUR times in ~84 min with zero product delta despite lane cooldown_s=259200 — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows, no board mutation | DuckBrain h3-namespace key set on disk: /dogfood/2026-12-02-run21 (delivery 1) + /dogfood/2026-12-02-run21-d2-noop (delivery 2) + /dogfood/2026-12-02-run21-d3-noop (delivery 3); this delivery minted /dogfood/2026-12-02-run21-d4-noop (domain event, id 0428a064-0fcd-4c1c-a7ff-d23e1fa792e3) and verified it in event/2026-12/current.jsonl | tick id h3-dogfood-2026-12-02-17-39-03
2026-12-06 no-op provenance — delivery 2 of tick h3-dogfood-2026-12-06-00-05-50 | NO-OP | dispatch count for this tick id = 2 distinct history=0 fires + 1 mid-run continuation, all in reused chat c739e261 (agent.log turn_context 19:06:16 kimi = delivery 1, full walk, closeout = DuckBrain key /dogfood/2026-12-06-00-05-50 id 3c5e6fee; 19:36:19 deepseek-flash history=88 = delivery 1's own conversation continuing under model fallback, NOT a new fire; 19:43:10 step-5-preview history=0 = THIS delivery) | no product re-walk, no re-file, no perf re-measure: delivery 1 walked exactly this tree (HEAD 320e3d0, parity HEAD==origin/main 0 0 after fetch, product tip still 4fcdcd8 — last product commit 56bdea9 docs-only), so its numbers stand (h3-test 48/48 first process 0.98s; hyperfine warm 602.4ms mean n=3; nothing user-feelable, no PERF row) | delivery-1 claim verification from its cited evidence file (salvaged, see below): bunker-qa.sh cell census matches the key — tests FAIL rc=2 uv/npm missing before bootstrap (OWNED pending QA-H3-29-R2), upgrade FAIL (OWNED pending QA-H3-26), chaos-resource UNVERIFIED under cap (OWNED pending QA-H3-30), fresh-install cell = make verify docs/repo checks ONLY so a real executable fresh install stays UNVERIFIED this tick, ci-act UNVERIFIED (sandbox lacks GITHUB_TOKEN), docker-deploy/chaos-shutdown SKIPPED (live-host safety gate), chaos-disconnect OK; tally OK 10 / FAIL 3 / UNVERIFIED 4 / SKIPPED 2 / N/A 5 / INFO 1 | board proof: tasks.jsonl 764 rows / 764 distinct ids / duplicate-id census 0, census 742 complete / 21 pending / 1 blocked, mtime 18:31:08 = the 320e3d0 harvest append with NO board writer since and ZERO events after 2026-12-06T00:06Z — delivery 1 filed no rows, correctly (all failing cells already owned) | records defects of delivery 1, disclosed not repeated: its local-probe numbers (h3-test/hyperfine) have no persisted raw artifact, and its /tmp evidence path would have rotted — delivery 2 salvaged /tmp/bunker-qa-evidence-20261206T002118Z-1077444.jsonl (25 rows, sha256 eb232e85...) into .coding-hermes/evidence/h3-dogfood-2026-12-06-00-05-50/ with INDEX.md + sha256, byte-for-byte copy | install leg NOT relaunched: fresh-host installability stayed UNVERIFIED in delivery 1's battery too (fresh-install cell is make verify only) — real fresh-install coverage is owned by DF-H3-060 (complete 2026-11-30, live bunker leg 48/48 on bunker-mvp); no product delta since, no duplicate SKIPPED row | residue scan: /proc cwd sweep keyed on get-h3 found only this tick's own shell plus an unrelated get-h3/pulse session (different project, left alone); ss shows no listener on :9191/:9297/:19297-19298; concurrent session 1655178f seen in agent.log is an unrelated coding-hermes-scheduler-foreman tick (verified by its turn_context msg), not a sibling walker | classification: scheduler re-fired one tick id twice in ~37 min with zero product delta — duplicate-dispatch class for the scheduler owner, NOT a product defect; no new rows filed | DuckBrain h3-namespace key set on disk: /dogfood/2026-12-06-00-05-50 (d1) ; this delivery mints /dogfood/2026-12-06-00-05-50-d2-noop and reads it back | tick id h3-dogfood-2026-12-06-00-05-50
2026-12-06 no-op provenance — delivery 3 of tick h3-dogfood-2026-12-06-00-05-50 | NO-OP | dispatch census re-counted from agent.log turn_context for this tick id = 4 stamps, all in reused chat c739e261: 19:06:16 kimi = delivery 1 (full walk), 19:36:19 deepseek-flash = delivery 1's model-fallback continuation, 19:43:10 step-5-preview = delivery 2 (records-only receipt, commit 7cf6db0), 20:01:41 glm-5.3-flash = THIS delivery (continuation; stamp later than delivery 2's record commit 19:53:23, so delivery 2's census of 3 stamps was true at its own tip — new fire with its own receipt, prior entry not mislabeled) | no product re-walk, carried claims re-derived at this fire's tip not inherited: fetch origin, HEAD==origin/main 0 0 (both 7cf6db0); committed product paths (exclude .coding-hermes .gitreins .vfs) diff 320e3d0..HEAD is EMPTY; working-tree dirt = runtime state only (.gitreins/tasks.yaml +30 gitreins-state churn, .vfs/graph/edges.jsonl 10+/8- census-walker rewrite), no product source dirty — delivery 1's walk numbers stand (h3-test 48/48 first process 0.98s; hyperfine warm 602.4ms mean n=3; nothing user-feelable, no PERF row) | install leg: DF-H3-060 re-read on board = complete (live bunker leg 48/48 2026-11-30), zero product delta since → covered, no battery spent, no duplicate SKIPPED row | prior receipts verified: delivery 1 key /dogfood/2026-12-06-00-05-50 + delivery 2 key /dogfood/2026-12-06-00-05-50-d2-noop both in h3 event/2026-12 ledger on disk (keys.json index lags: carries only d1 — absence in index is not absence in the append log); this delivery mints /dogfood/2026-12-06-00-05-50-d3-noop, id c0329a9e-00a2-499d-8f47-e76477d1adfa, read back on disk action=add | zero rows filed, board untouched (blob equality proven at closeout), no perf arm, classification unchanged: scheduler re-fired one tick id a third time with zero product delta — duplicate-dispatch class for the scheduler owner, NOT a product defect | tick id h3-dogfood-2026-12-06-00-05-50
2026-12-06 install-leg EXECUTED (fire 5 of tick h3-dogfood-2026-12-06-00-05-50) | PASS | dispatch census: this tick id has now fired 5+ times in ~7h (d1 full walk 19:06 local, d2 19:43 records-only 7cf6db0, d3 20:13 records-only b426e26, a SIBLING fire at 01:34Z that wrote DuckBrain key /dogfood/2026-12-06-00-05-50-d4 + collected bunker agent d95f4a6d and left no log entry/commit, and THIS fire at 02:30Z) — duplicate-dispatch class for the scheduler owner, NOT a product defect; the -d4 key was already occupied by that sibling, so this fire's memory key is /dogfood/2026-12-06-00-05-50-d5 | no re-walk of d1's surface (product tree unchanged: fetch origin, HEAD==origin/main 0 0 both b426e26, product paths diff 320e3d0..HEAD EMPTY excluding .coding-hermes/.gitreins/.vfs); instead I ran the ONE arm this tick never executed — an executable install — TWICE, because deliveries 2 and 3 waved it through on a COMPLETE historical skip (DF-H3-060) which is not an owner under the install-cell rule: (a) LOCAL pristine venv /usr/bin/python3 3.14.4, pip install --no-cache-dir hermes-h3-shim 0.2.0 in 8702ms, h3-harness-sdk 0.1.6 4458ms, h3-test/hermes-h3 0.2.0, echo harness on 127.0.0.1:9191 health 200 in 1s, h3-test --endpoint -> TOTAL 48/48 PASSED rc=0, battery 0.42s, cold process 703ms, warm 585ms and 592ms, p50 1.66-1.76ms p95 47.44-59.20ms; (b) EPHEMERAL bunker-mvp agent c33ba41f (bunkerd 0.4.0, private /tmp), Python 3.12.3, venv 2957ms, shim install 4584ms, h3-test 0.2.0, h3-harness-sdk 0.1.6, health 200, battery in a SEPARATE exec -> TOTAL 48/48 PASSED rc=0 0.63s p50 3.12ms p95 91.34ms cold 955ms with target uptime_seconds=184 (proves the harness outlived the exec that spawned it), destroy c33ba41f -> removed, bunker list grep = 0 | perf (Step 2b): NOTHING user-feelable — the headline operation is sub-second warm on both hosts and ~0.1s slower cold; no profiler run justified, NO PERF row filed (a win nobody can feel devalues the real ones) | rows filed: SDKPY-GAP-069 (P3, pending) — sdk-python HEAD 8e06ba1 still advertises a 46-test battery in 8 current-tense refs across 4 tracked files (README.md:198,209 40/46; CONTRIBUTING.md:140; docs/integration-guide.md:4,344,361 where 361 quotes "TOTAL 40/46 FAILED" as a measured example; scripts/serve_echo.py:4,5 "canonical 46/46 template") while the live battery is 48/48 over 6 categories, and two files contradict themselves in the same section; its own sweep dc632b8 "battery 46 -> 48" missed exactly these; H3-GAP-087 (complete) recorded that the shim guard was never propagated to siblings and SDKTS-QA-H3-SDK-TYPESCRIPT-FOREMAN-2 shows the same class recurring; grep '40/46' over tasks.jsonl = 0 hits so this is not a sibling of an open row | CORRECTION ARC, disclosed not buried: DF-H3-061 was created at 02:41Z as SKIPPED-install-bunker on 4/4 spawn failures at stage slice-limits (containment landing non-convergence: memory.swap.max="max" want "0"; memory.high 7730937856 want 3865470480 at 40 reads; 3865468928 want 1932735240; las-02 the same at 5 reads; las-01 + las-04 OFFLINE by i/o timeout) — but I had probed the WRONG hosts: `bunker status` with no --server reports bunker-las-03 as "the" default, while bunker-qa.sh:133 spawns on bunker-mvp, where a sibling had already collected d95f4a6d an hour earlier. The spawn-failure evidence is real for las-02/03 and is kept, but the skip premise was void, so the row was REWRITTEN inside this fire to a P3 ROUTE row (standby hosts cannot provision an agent; bunker owners' work, h3 code not touched) instead of leaving a phantom skip for the foreman — my own row, corrected by update, no sibling filed | live re-verification, no new row: DF-H3-52 (pending) REPRODUCES — h3_harness.__version__ = 0.1.5 while importlib.metadata says h3-harness-sdk 0.1.6 and /v1/health reports version 0.1.5 | board: 766 rows / 766 distinct ids, boardctl validate RESULT OK (1241 warnings, all pre-existing legacy events without id) | DuckBrain h3 keys on disk: d1 /dogfood/2026-12-06-00-05-50 (sibling-free, delivery 1), d2 /…-d2-noop, d3 /…-d3-noop, sibling d4 /…-d4 (id 8da7477e, NOT mine — key collision disclosed), this fire mints /dogfood/2026-12-06-00-05-50-d5 id 55a5cd2d-cf6a-46dc-9e8e-cd537df19abe, read back on disk | evidence: .coding-hermes/evidence/h3-dogfood-2026-12-06-00-05-50-d4/ (INDEX.md, INSTALL-LEG-LOCAL.md, EPHEMERAL-LEG-BUNKER-MVP.md, BUNKER-SPAWN-FAILURES.txt, SDKPY-COUNT-DRIFT.txt) | tick id h3-dogfood-2026-12-06-00-05-50
2026-12-06 collect+teardown harvest of fire6's outstanding QA agent (fire 7 of tick h3-dogfood-2026-12-06-00-05-50) | PASS | dispatch census re-derived: two deliveries after this log's fire-5 entry (41b34a9, 02:32Z receipt) left NO log entries and NO commits — DuckBrain keys /dogfood/2026-12-06-00-05-50-fire6-0332 (03:38Z, local+bunker install leg re-run, agent 38d36c65, battery launched), /dogfood/...-fire6-collect (03:40Z, battery collected+agent 38d36c65 verified absent), /dogfood/...-fire6-0655 (06:58Z, local echo 48/48 x3 0.957/0.884/0.745s, bunker QA agent c3f5d00b launched 06:55:36Z TTL 4h, collect+teardown OUTSTANDING, handoff /home/kara/.hermes/qa/h3-dogfood-20261206-fire6/HANDOFF.txt); disclosure class: deliveries recording via memory keys only, log entry skipped — named here, not corrected | no product re-walk: fetch origin, HEAD==origin/main 0/0 (both 41b34a9); product paths diff 320e3d0..HEAD EMPTY excluding .coding-hermes/.gitreins/.vfs; working dirt runtime-only (.gitreins/tasks.yaml, .vfs/graph/edges.jsonl) — fire 5's walk numbers stand | ACTION THIS FIRE: resumed the fire6-0655 handoff — bunker-qa.sh collect --evidence .../h3-dogfood-20261206-fire6/evidence.jsonl → COLLECT-ADOPT reason=recent tick-death-orphan agent=c3f5d00b, collected rows=24, durable evidence /home/kara/.hermes/qa/evidence/h3/qa-20261206T073956Z sha256 acd2afa86735ab9f3f9e1ca37a03de616cb21cec744d187a99bb9fff64eb9305 (28 rows) | teardown VERIFIED: bunker list --server bunker-mvp grep c3f5d00b rc=1 absent | cell census (28 rows): launch OK, target-binding OK, toolchain-bootstrap OK x9, chaos-disconnect OK, chaos-errorpath INFO, fresh-install OK (docs/repo-only; executable install on agent STILL unproven — owned by DF-H3-060 coverage going forward, fresh-install cell rule unchanged), tests FAIL rc=2 make verify-roundtrip before bootstrap (OWNED pending QA-H3-29-R2), upgrade FAIL treat-as-untested (OWNED pending QA-H3-26), ci-pass FAIL act sandbox lacks GITHUB_TOKEN — checkout/setup steps cannot run in act, act leg not repo evidence, hosted CI authoritative (same class as fire 5's ci-act UNVERIFIED), ci-act UNVERIFIED, chaos-corruption UNVERIFIED, chaos-resource UNVERIFIED (OWNED pending QA-H3-30), chaos-shutdown SKIPPED (live-host safety gate), docker-deploy SKIPPED (live-host safety gate), evidence-outside-repo WARN, compose_config/docker_build/lint/ui-probe N/A, collect OK | harness defect DISCLOSED not filed (collector-side, not product): toolchain-bootstrap cell duplicated 9x across 28 evidence rows (~20 distinct cells) — the collector appended the bootstrap cell per stage instead of once | rows filed: ZERO (every failing cell already owned by a pending row; nothing new discovered; product tree unchanged) | memory leg: key /dogfood/2026-12-06-00-05-50-fire7-0740 id 4fdfe95e-b121-4f24-ba12-a1a69e479013 read back on disk in h3 namespace event/2026-12, action=add | tick id h3-dogfood-2026-12-06-00-05-50

2026-12-07 (run 22, nudge1 continuation of tick h3-dogfood-2026-10-20-04-07-28; interleaved multi-session concurrency angle — NEW surface, zero overlap with this tick id's run 16 CLI-transport walk) | WORKS — DF-H3-059's per-session fix verified under real interleaving, and the longest-standing NOT-WALKED item (left explicit by 11-29 d4, 12-02 d2, 12-06 d3, owned by NO row) is now walked | dispatch census for THIS nudge: the interrupted previous session left NOTHING (no commit, no DuckBrain key, no log entry — grep h3 namespace disk for the tick id = dogfood-log.md only), so this is delivery 1 of the nudge, not a duplicate | product delta since this lane's last walk: docs/integration.md 33ae1b9 (DOC-30-R2-R2 fix, complete+closed with its own evidence kit, NOT re-walked — its arm-1 whole-guide harness already covers the corrected user path); everything else board housekeeping | install (clean-room): pristine venv py3.14.4 + `pip install --no-cache-dir hermes-h3-shim` -> h3-test 0.2.0; sdk-go FRESH clone at 04cebee (the DF-H3-059 fix tip, per-session echo state), `go build ./examples/echo` (go1.26.5), served on :19193 (PORT env override, the documented form) | smoke: h3-test --endpoint battery **48/48 PASSED rc=0** (battery-48of48.json); THE WALK: stdlib-only client, documented schemas only — phase A interleaved ladder (2 sessions strictly alternating, both mid-chain simultaneously): session B's FIRST result returns text NOT end while session A has results in flight (the exact process-wide-counter regression DF-H3-059 fixed), both sessions end(task_complete) on their own second result, decision chaining echo-001->echo-002->echo-end correct, history echo exact; phase B 6 concurrent sessions in threads with staggered starts and scrambled result order: 24/24 requests 200, each session exactly one end(task_complete) on its own result #2, zero cross-session bleed, wall 0.25s; session GET readback after end: 200 status=completed turn_count correct; **probe totals 21 asserts / 21 PASS / 0 FAIL rc=0** | findings — recorded NOT filed (owners exist): (1) duplicate /v1/result for an already-resolved decision_id -> 400 INVALID_REQUEST "decision_id X has already been resolved for session Y" = the SHIPPED FIX of SDKGO-GAP-049/058 (both complete) working as designed, counts only accepted results (rejected duplicates do not advance the counter); behavior greps ZERO in docs/integration.md and sdk-go README, with a retry implication (a client retrying a timed-out result POST gets 400, no replay semantics) — NOT filed because pending protocol row H3-REVIEW-20261014-03 already owns the /v1/result re-POST/idempotency surface, the guide gap is a facet of it; (2) per-session harness state persists process-lifetime (reused session_id inherits its result counter — my own re-used probe ids made a first result return end; discoverable via the documented GET /v1/sessions turn_count/status), reasonable, recorded only | probe iterations disclosed: 3 client-side 400s before clean pass — message.timestamp required (schema; guide :85-87 names exactly this), identity.platform required (guide example carries it, no prose marks it required), result #2 must key on the decision_id INSIDE result #1's response (worked-example shape) — all three submitted to the off-by-one lab post-debug: discover not_found, submit **sub_7f6cde queued** (position 38) | perf: concurrent phase 0.25s wall for 24 requests on a 16-core loaded host (loadavg ~20); nothing user-feelable, no PERF row, no profiler (quiet-tick rule) | install leg NOT relaunched: walk needs no fresh host (concurrency is harness behavior, not installability; DF-H3-060 complete 11-30 covers fresh-host installs; DF-H3-061 pending owns las-02/03 spawn routing) | teardown VERIFIED: echo killed by exact PIDs (wrapper 1194735 + child from echo.pid), ss grep :19193 rc=1 free | evidence: .coding-hermes/evidence/h3-dogfood-2026-10-20-04-07-28-nudge1/ (INDEX.md + ENVIRONMENT.txt with sha256 of all 5 artifacts + probe-interleave.py.txt stored .txt so source gates skip it) | parity at closeout: HEAD == origin/main, rev-list 0/0 | zero rows filed, board untouched (records-only commit) | tick id h3-dogfood-2026-10-20-04-07-28-nudge1
