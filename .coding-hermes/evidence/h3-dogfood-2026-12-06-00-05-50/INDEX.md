# Evidence — h3 dogfood tick h3-dogfood-2026-12-06-00-05-50 (delivery 2, records-only)

Salvaged from scratch (/tmp) on 2026-12-05 19:5x local before the 24h prune, because
delivery 1's DuckBrain key cites this path. Copy only, no edits.

| file | sha256 | what it is |
|---|---|---|
| bunker-qa-evidence-20261206T002118Z-1077444.jsonl | eb232e85219f15922e9087b922b88a5b9f1bf526cb5efa54bbb7bdcd84e3750d | bunker-qa.sh battery evidence for agent b3fb98d6 (teardown gone), 25 rows, target HEAD 320e3d0 |

Cell census (read from the file, not the key's prose): toolchain-bootstrap OK x7,
target-binding OK (head=320e3d0), fresh-install OK — `make verify` docs/repo-consistency
scope only, NO executable product install, lint N/A, tests FAIL rc=2 (make verify-roundtrip;
uv/npm missing before bootstrap — owned by pending QA-H3-29-R2), docker_build/compose_config
N/A, ci-pass FAIL + ci-act UNVERIFIED (act sandbox lacks GITHUB_TOKEN), upgrade FAIL
(no history / no installable previous release — owned by pending QA-H3-26), docker-deploy +
chaos-shutdown SKIPPED (controller-is-live-host safety gate), ui-probe N/A,
chaos-disconnect OK (fails fast, no FAIL record), chaos-corruption UNVERIFIED (no start
command), chaos-resource UNVERIFIED (3 GiB ulimit -v cap artifact — owned by pending QA-H3-30),
chaos-errorpath INFO.

Tally: OK 10, FAIL 3, UNVERIFIED 4, SKIPPED 2, N/A 5, INFO 1 (rows can carry >1 status
line per cell family; per-cell statuses counted as recorded).

Delivery 1's local probes (h3-test 48/48 first process 0.98s; hyperfine warm 602.4ms mean
n=3) have NO persisted raw artifact anywhere — the numbers live only in its DuckBrain key
(/dogfood/2026-12-06-00-05-50, id 3c5e6fee-6f39-4e2c-aa71-3bc4a588c862). Disclosed as a
records defect of delivery 1; not re-walked by delivery 2 (unchanged tree).
