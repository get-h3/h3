# QA battery provenance — h3-qa-2026-12-09-15-47-46

- Lane / tick: `h3-qa` / `h3-qa-2026-12-09-15-47-46`
- Target: `h3` (/home/kara/get-h3/h3), remote `git@github.com:get-h3/h3.git`
- Tested sha: `be4a5b6c236ebb522147a8eaab074ecd0b3d3ecc` (= origin/main at launch), dirty=0
- Agent tree fingerprint: `d0f8fa9d2573cbe5f595e2c56d01da375ba83427` — identical to the controller's `git rev-parse be4a5b6^{tree}`, agent `git status --porcelain` empty (content binding, not label binding)
- Agent: `28af41f5` @ `bunker-drs-01` (tailscale), ttl 4h, launched 2026-12-09T15:53Z
- Harness: `~/.hermes/scripts/bunker-qa.sh` sha256 `15bc2ccd05e3019152c0bac65aad14902b43c1184a5848424a77a5ecd8cc1454` (mtime 2026-12-08 14:37Z)
- Evidence (merged, official): `evidence.jsonl` sha256 `d8012a6486e297b1338f671c7d88ce77d3638ee01d46f37d28ffca922279b5db`, 29 rows (25 agent + 4 wrapper rows: target-binding, launch, collect, evidence-outside-repo), 0 malformed
- Agent-owned pre-collect harvest: `agent-evidence.jsonl` sha256 `aff340c015e761b499f955107bb452b5f946e152065e590eb0bebbb7474b651c`, 25 rows, digest matched agent-side `sha256sum` before the first collect
- Per-cell logs: `qa-logs-3262166/` (pulled before collect)
- Completion marker: `qa-run.finished` present (empty, agent-written)
- Teardown: agent absent from `bunker list --server bunker-drs-01 --status all` and `bunker exec 28af41f5 ... -- true` returned `not_found` (ABSENT proven; destroy call was executed by collect)

## Cell verdicts (product cells, in file order)

| cell | verdict | note |
|---|---|---|
| fresh-install | OK | `make verify` = docs + repo-consistency scope only, no code executed |
| lint | N/A | no supported lint trigger |
| tests | FAIL | `make verify-roundtrip` rc=2 — `roundtrip.sh:438: uv: command not found`, then venv fallback dies on missing ensurepip |
| docker_build | N/A | no Dockerfile |
| compose_config | N/A | no compose file |
| ci-pass | FAIL | native replay of the same venv leg |
| ci-act | UNVERIFIED | act cannot run workflows without `GITHUB_TOKEN` (known env limitation, QA-H3-19) |
| upgrade | FAIL | 3 tags, previous v0.3.0, frozen git-archive sync carries no history |
| docker-deploy | SKIPPED | compose lifecycle forced off (controller is the live Hermes host) |
| ui-probe | N/A | no web UI detected |
| chaos-disconnect | OK | fails fast under `NETWORK_CUT_APPLIED` (sibling fetch refused); suite itself still red |
| chaos-shutdown | SKIPPED | compose lifecycle forced off |
| chaos-corruption | UNVERIFIED | no start command detected |
| chaos-resource | FAIL | rc=2 under 3G cap, cap effective, NO kill/OOM signature — suite red before Node/tsx |
| chaos-errorpath | INFO | entrypoint not observable |

## Filed / annotated

- Filed: `QA-H3-032` (docs prereq gap: docs omit `uv` / `python3-venv` for `make verify-roundtrip`)
- Annotated: `QA-H3-29-R2` (REPRO #7), `QA-H3-31` (RE-VERIFY #6, negative), `QA-H3-26` (upgrade re-observed), `QA-H3-30` (chaos-resource re-probe), `QA-H3-28` (coverage-gap leg unchanged)
