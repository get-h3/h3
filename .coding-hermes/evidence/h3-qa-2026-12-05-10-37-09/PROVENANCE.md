# QA battery provenance — h3-qa-2026-12-05-10-37-09

- Lane / target: `h3-qa` / `h3`
- Source checkout: `/home/kara/get-h3/h3`
- Tested commit: `9bef4b928440a59f7e73b75242eafa2e4ba6b5d5` (origin/main at launch)
- Tested tree: `2fd4894c436e2a3bf26f2cb04366cd58fc1177db`
- `git archive HEAD | sha256sum`: `18d18fac04c71e8225febfe6c9fb175b04a6a3efcde13b60357f0976bec29d9d`
- JIT agent / server: `c5d093bc` / `bunker-drs-01`
- Launch: `2026-12-05T10:42:14Z`; collect: `2026-12-05T10:50:03Z`
- Evidence: 28 rows, 28 parseable, 0 malformed, 20 distinct cell tokens
- Evidence sha256: `0accca620b5933b35dcda2292358d1cab7e3158d41999d7c150873a3871e3002`
- Harness: `/home/kara/.hermes/scripts/bunker-qa.sh` sha256 `f54a9b9d5da082b75bdbbaaf47c6bbb530af209b30914351179d3fc23b4a49e2`, mtime `2026-12-05 03:07:34 -0500`
- Cell counts: OK=14, FAIL=4, INFO=1, N/A=4, SKIPPED=2, UNVERIFIED=2, WARN=1

The failing `tests`, `ci-pass`, `chaos-resource`, and `chaos-disconnect` cells share one root cause: `integration/roundtrip/roundtrip.sh:438` invokes `uv`, which the agent does not have, and the `python3 -m venv` fallback fails because `ensurepip` is absent. The node/npm bootstrap rows land after the tests cell (tests FAIL at `10:42:50Z`; node+npm installed at `10:42:56Z`), so the known bootstrap-order/uv-provisioning defect `QA-H3-29-R2` reproduces on harness sha `f54a9b9d...`. No h3 product-code change is implied by these reds.

Teardown: pre-collect `bunker exec ... pgrep -af qa-run.sh` succeeded while the agent was reachable; collect pulled 24 agent rows and destroyed the agent; post-destroy `bunker exec ... true` returned `not_found`; `bunker list --server bunker-drs-01 --status all` returned `No agents found`.
