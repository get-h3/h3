# Evidence — dogfood tick h3-dogfood-2026-12-10-03-16-49 (run 23: TypeScript integrator path)

Tested tree: `/home/kara/get-h3/h3` at HEAD `130d3d4` == `origin/main` (fetch, `git rev-list --left-right --count HEAD...origin/main` = 0 0;
working tree clean). Product paths unchanged since the 2026-12-07 walk (run 22, `3533ad7..HEAD` contains only `.coding-hermes/` records) —
this fire therefore walked a surface no prior dogfood run had touched: the **TypeScript SDK integrator path** as published on the docs site.

Host: Linux 7.0.0-43-generic, python 3.14.4, node v22.22.3, npm 10.9.8.
Scratch root (outside the repo): `/home/kara/.hermes/cache/scratch/h3-dogfood-2026-12-10/`.

## What was walked

A TypeScript user (their agent system is TS — a first-class SDK in the README badges) opens the published SDK page
`docs/sdk.html` at `https://get-h3.github.io/h3/sdk.html`, copies the TypeScript tab's example verbatim, and runs its
`Run:` line. Then they try to prove the harness with `h3-test`.

The block was extracted from the page's own element (`<textarea id="typescript-full">`, docs/sdk.html:849), not retyped:
`doc-sdk-html-typescript-block-verbatim.ts.txt` (850 bytes).

## Arms and results

| arm | what a user does | result |
|---|---|---|
| 1 | `npm install github:get-h3/sdk-typescript hono` then `npx tsx harness.ts` (the page's exact Run line, docs/sdk.html:887) | install rc=0 in 5.27 s, `added 4 packages`; `@get-h3/h3-harness-sdk` 0.1.0 with a built `dist/`; **`npx tsx harness.ts` rc=0 in 2.90 s with no stdout and no listener on :9191** — the example only builds a Hono `app` and `export default app` (docs/sdk.html:868), it never serves |
| 2 | + the one thing no published page mentions: `serve()` from `@hono/node-server` on 9191 | health 200 (`version=1.0.0`, `transport=rest`, `capabilities=["text","end"]`); battery **47/48, rc=1**, single failure `process_text_finished_false` — `Expected finished=false, got True` |
| 3 | + the partial-turn convention documented in `sdk-typescript/AGENTS.md:98-100` (return `finished:false` for "do not finish"/"start a thought"/trailing `...`) | **48/48 PASSED rc=0**, three consecutive runs (0.31 s / 0.34 s battery-internal) |

Artifacts: `arm1-doc-run-line.log`, `npm-install.log`, `arm2-doc-plus-serve.ts.txt`, `arm2-battery-human.log`,
`arm2-battery.json.txt` (failing test record), `arm3-serve-plus-partial-turn.ts.txt`, `arm3-battery-run1.log`, `arm3-battery-run2.log`.

## Site-wide scope

`@hono/node-server` appears **0 times** in `docs/sdk.html`, `docs/index.html`, `docs/guide.html`, `docs/protocol.html`,
`docs/migration.html` (grep -c). The same non-serving TS block and the same Run line are published in three files:

- `docs/sdk.html:849` block / `:887` `npm install github:get-h3/sdk-typescript hono && npx tsx harness.ts`
- `docs/index.html:621` panel / `:647` `npx tsx harness.ts`
- `docs/guide.html:496-515` (snippet only, no run line)

The SDK's own README (shipped with the npm/GitHub install) does it correctly — `Serving your harness` at
`sdk-typescript/README.md:140-158`. The website contradicts the package it tells you to install.
`README.md:225` calls `docs/sdk.html` "auto-generated", so the fix belongs at the generator or in all three pages.

Precedent: `DF-H3-30` (complete) fixed exactly this class in `sdk-typescript/AGENTS.md`; its resolution records that the
partial-turn convention stayed "documentation-only" there. `DOC-34` fixed the Python tab's run commands. The TypeScript
tab is the leftover.

## Fresh-host arm (second finding): the Python tab example

The same page's **Python** tab block (`BaseHarness` + `on_process`/`on_result` + FastAPI +
`create_router`) was graded twice — locally in a clean venv and on a fresh `bunker-mvp` agent
(`add3a969`, python 3.12.3, spawned and destroyed this tick) — and scores **44/48 rc=1** in both:
`process_preserves_history` ("history shrank: 4 -> 0"), `cancel_unknown_session` (404 expected, 200
returned), `session_not_found` (404 expected, 200 returned), `session_get_after_process` ("missing
started_at"). Control in the same venv: the SDK's own `h3_harness.examples.echo` = **48/48 rc=0**.
My first hypothesis — that the page omits `add_middleware(app)` — was **disproved by measurement**
(still 44/48, same four). Full transcription: `BUNKER-LEG-OUTPUT.md`; raw arms: `py-tab-result.json`,
`py-arm-doc-block-plus-middleware-toggle.py.txt`, `probe_py_tab.py.txt`, `probe_examples.py.txt`.

Fresh-host install facts: `python3 -m venv` 1.97 s, `pip install hermes-h3-shim h3-harness-sdk` 0.81 s
(registry cache warm), `h3-test` 0.2.0, `h3-harness-sdk` dist 0.1.6 / module 0.1.5 (DF-H3-52
reproduces on a clean host). The agent has python3 + go, **no node/npm** — a bare fleet box cannot run
the TypeScript arm without provisioning Node.

## Performance (Step 2b)

Headline operation from this arm's promise ("start the harness, then prove it"): cold start `npx tsx harness3.ts` →
first `/v1/health` 200 = **620.6 ms**; warm `h3-test --endpoint` = **538.4 / 542.8 / 454.3 ms**, 48/48 rc=0 each;
battery-internal duration 0.31-0.34 s, p50 1.05 ms / p95 45.17 ms. Install leg 5.27 s (npm, warm registry).
Nothing user-feelable → **no PERF row, no profiler run** (a win nobody can feel is not a finding).

## Host note (disclosed)

The first `npm install` was run in a scratch dir with no `package.json`; npm walked up to a pre-existing
`/home/kara/package.json` (left by an earlier experiment, carrying an `@duckbrain/sdk` file: dependency) and added the two
new deps there. That file and the two directories it created were restored/removed in the same tick
(`NOTE-home-package.json-written-by-npm-rootwalk.json.txt` is the rig's own copy of the as-written file). The arm was
re-run correctly inside its own `package.json` project (`npm init -y`), which is the numbers reported above.
Not a product defect — but the stray host-level `package.json` is a prior-run residue worth knowing about.

## Artifacts + sha256
678d41a245a78a2cfde983fcb0ce858de3a7cef1a2c29edb59a9d256d3ee2daa  arm1-doc-run-line.log
0aaf4dfb2d0a320df165f33b1ca6914f8512d1d6da414400b0e897b8b60084a2  arm2-battery-human.log
3cf09ef0e989402cf44de99bc0deb18021c942e5e8af8e66bb1d75a61f12c465  arm2-battery.json.txt
65969609d16dc1d19aa3b403a01832de078cb01662e55ad802a09fab87a1f56d  arm2-doc-plus-serve.ts.txt
2173a2933403197c9483061ae1cb870e8a1815872ada56f8edf823fe52de117c  arm3-battery-run1.log
77595c80e962f4b019c14b0e5ca419e12e56bd231300864255bd57d3abe1536e  arm3-battery-run2.log
137fdc9edf24182fccb8d2468fccd675a02f8cb856596761e44c360d2c603515  arm3-serve-plus-partial-turn.ts.txt
475eae03768a99586af4f6861f6e34c4a369deb60a03754e059877682485191c  bunker-leg-harness.py.txt
a88b6b348dba0b17b6fcfcd3c69607ef9a112f592bfe2a47d1d1a93a04bc1512  bunker-leg-install.sh.txt
3cef622437c986a9a26883489d1c7762712770597b7936fc93a89c28a056e6cc  bunker-leg-json.sh.txt
73e3fe875d68cc80f4be6c561cf7a6b94b04a7f8d0782f77db1980a421f91e9a  BUNKER-LEG-OUTPUT.md
6a887e23eac072e1f64ac490e59d663df6c7e4c67e2613a25afdcde2c758d757  bunker-leg-run.sh.txt
226ec894da35279ba2a3bd369019693d196280b3fa4f0604aa62ccdb80d272c3  coldstart.json
910b8bc2885d261ad2ded1039898d2846963fbfdf316f151f8d8d64240f84f75  doc-sdk-html-typescript-block-verbatim.ts.txt
7f65c6e55bfa37a6a832ff5723ed19a5c29117cf548a985f60f2a06a88f99144  NOTE-home-package.json-written-by-npm-rootwalk.json.txt
b4a999ea51dfc81120a53ecf292e4d944735cf58f95f740858dc43f2a6d629c7  npm-install.log
0dabc2363e9c88a1a597460db1220e41989ed9916e940418f6bfe739c53b7455  probe_coldstart.py.txt
c52ef00a7893ab7c7311318647236ed4fed71a8694468752af1a9256342fdef5  probe_examples.py.txt
a25c7245d4aca56d368f9da66a96bbf2aba8eab5730dc9efcb844db619bde428  probe_py_tab.py.txt
3f7f360f5bd5843ae53ec28bb1997da13b969031e8c491534ddc3629ca9ff2be  py-arm-doc-block-plus-middleware-toggle.py.txt
4d8345d0988e2a486356df8862b1a70dc6f49f53b146dd4375549da0459e8cad  py-tab-result.json
