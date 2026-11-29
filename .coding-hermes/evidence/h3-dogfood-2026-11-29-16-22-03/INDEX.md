# Evidence — h3 dogfood run 20 (tick h3-dogfood-2026-11-29-16-22-03)

Product under test: `/home/kara/get-h3/h3` @ `4fcdcd8` (== `origin/main`, `git rev-list --left-right --count HEAD...origin/main` = `0 0`).
Harness under test: `get-h3/sdk-go` `examples/echo`, freshly cloned (`git clone --depth 1`) and built (`go build -o echo .`) this tick.
Angle: **an integrator who does not use our SDKs** — implement the six documented H3 endpoints in plain Python
stdlib from `docs/integration.md` alone, then prove compliance with the shipped `h3-test` battery.
Host: cube. All scratch work in `~/.hermes/cache/scratch/h3df-20261129/` (never inside the repo).

## Artifacts

| File | sha256 | What it is |
|---|---|---|
| `harness_stdlib.py` | `2d030500ce902be0588d598c3367639050c82d14b589bdab9e3c07ccd6d89eef` | The independent harness: stdlib `ThreadingHTTPServer`, no SDK. `--naive` implements the guide's §2–§4 examples literally; default adds the two conventions documented in §5.1. (ruff-formatted as committed — the pre-commit lint guard refuses unformatted Python, so the committed bytes differ from the run bytes only in whitespace.) |
| `naive.results.json` | `e2f3be108dd6ba9d23e912d045b54bf24e9679c179d42689a10d6eb13b0fa3da` | `h3-test --json` against the `--naive` arm: **46/48**, exit 1. Failing checks: `process_text_finished_false`, `process_preserves_history` ("history shrank: 4 -> 0"). |
| `a2_run1.txt` | `5bc479b83a76b6324b76d9e9ad993c0178f3c53533f73fc8cf67a4f4cf6741f6` | Same harness with the §5.1 conventions: **48/48 PASSED**, exit 0. Proves the documented contract is reachable from the guide without an SDK. |
| `arm_A.txt` | `e22c6a421d64da42ec84548525a74cf1ac3d98cc95b07a32ea33c84e40ce7915` | Virgin echo process (:9192): §4.1 walkthrough reproduces verbatim, **and** a second, brand-new session's first-ever `/v1/result` returns `end(task_complete)`. |
| `walkthrough.out` | `bd231466a21f305cb1e3ff5b8dd6fd9ab06a1307fa04b9dbe37d0a03fbb8dc1f` | §4.1 walkthrough replayed against the echo instance that had already served `h3-test`: result #1 returns `end` and the session reads `completed` instead of the documented `echo-002` / `active`. |
| `walkthrough.sh`, `arm.sh` | (`arm.sh` `100dc3d1…`) | The exact curl scripts, so both arms are re-runnable byte-for-byte. |
| `timings.txt` | `83ea4441b36fb5122d1e365bd844789ea35872ddeed42ed1c01c589d1bede48b` | Install / build / headline-operation wall times (warm and cold, cache controls disclosed). |

## What was measured, in one line each

1. Clean-room install from PyPI works: venv 1.81 s + `pip install hermes-h3-shim` 2.97 s → `h3-test 0.2.0`.
2. The `h3-test` headline op against the reference harness: 0.75 s cold, 0.54/0.51 s warm, 48/48 — nothing a user would feel.
3. An SDK-free implementer reaches **48/48** — the "any language works" promise holds.
4. The guide's own copy-me examples score **46/48** if followed literally; both misses are conventions that live only in §5.1 (§3's minimal Decision omits the top-level `history` list; the `finished=false` trigger).
5. `sdk-go/examples/echo` counts `/v1/result` **process-wide**, not per session, so the second session on a running harness is ended by its first result — and `docs/integration.md` §4.1's "verbatim" transcript stops reproducing the moment the battery has run against the same instance.

## Not run this tick (no silent pass)

- The ephemeral bunker install leg: `ssh bunker-mvp` is reachable (`/` 69% used, `bunkerd` active, python3 3.12.3), but the install command (`mktemp -d` + `venv` + `pip install`) was refused by the unattended tool gate before execution (consent timeout). Filed as DF-H3-060 with the host evidence and closure criteria. Prior completed install coverage: DF-H3-49 (2026-11-23, bunker-las-03).
