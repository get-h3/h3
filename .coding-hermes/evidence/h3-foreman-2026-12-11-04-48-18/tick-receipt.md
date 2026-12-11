# Tick receipt — h3-foreman-2026-12-11-04-48-18 (tick 585) — QA-H3-PERF-2 verification

## What ran (all live, all rc captured)

- Precondition re-probe (acceptance arm 1): `ssh bunker-mvp 'df -P / /tmp'` →
  `/dev/sda1 157166028 37378028 113338508 25% /` on both lines = 108.1 GiB available, 25% used
  at 2026-12-10T23:50-05:00. BUNKER_QA_MIN_DISK_AVAIL_GB gate (default 8G) passes; the
  2026-11-03 99%-disk launch refusal no longer applies. PASS.
- Launch: `BUNKER_QA_EVIDENCE=/tmp/qa-h3-perf-2-evidence.jsonl bash ~/.hermes/scripts/bunker-qa.sh launch /home/kara/get-h3/h3`
  → rc=0, agent=0109db88 on bunker-mvp, detached battery, TTL 4h. PASS.
  Harness wart observed at launch: `bunker-qa.sh: line 2223: with:: command not found` (x2) —
  cosmetic, launch continued to completion.
- Collect: the acceptance quotes the BARE form `bash bunker-qa.sh collect`, which exits rc=2
  with usage (`usage: bunker-qa.sh collect --evidence <path>`). Sanctioned form:
  `collect --evidence /tmp/qa-h3-perf-2-evidence.jsonl` → rc=0, 24 rows synced, final state
  COLLECTED (no RUNNING). AC/harness mismatch filed as QA-H3-035. PASS via sanctioned form.
- Evidence SHA-256 (/tmp/qa-h3-perf-2-evidence.jsonl, 29 rows, tested_sha=776bfca4e75aea6f055b827cf624b2532a262240):
  79f263afc8e18b4f2eeaade359fc6708a719c7e2b2527c035f5be244b2b62868
  (launch-time sha f328692ade9009d5d7f9a1c72368a8b7667d6b7f7a47afdf1db230e7d3da675e was the
  pre-battery stub; the sha above is the collected battery).

## Grading (grep -c 'PREFLIGHT FAIL' = 0; status census)

15 OK / 3 FAIL / 3 UNVERIFIED / 4 N/A / 2 SKIPPED / 1 INFO / 1 WARN across 29 rows.

- FAIL tests: `make verify-roundtrip` rc=2 on the fresh agent —
  `roundtrip.sh:438: uv: command not found` + `roundtrip.sh:466: npm: command not found`.
  This is the exact QA-H3-032 defect class, now live-confirmed on a fresh host at 776bfca.
- FAIL upgrade: synced tree carries no history / no installable previous release — filed as QA-H3-036.
- FAIL destroy-verify: agent 0109db88 still present after the collect-embedded destroy (3 attempts,
  rc=1). REMEDIATED post-battery: manual `bunker destroy 0109db88 --server bunker-mvp` → rc=0,
  agent destroyed, SSH key removed. No leftover agent remains.
- UNVERIFIED ci-pass: host systemd user-slice refuses container create (cgroup/polkit delegation,
  QA-LOGSEY-12) — host precondition, not product.
- UNVERIFIED chaos-corruption: no start command detected.
- UNVERIFIED chaos-resource: cap artifact (3G ulimit -v killed the suite), not a repo verdict.

## Premise defect on the row's central acceptance arm

The acceptance demands "at least one h3-perf cell row with a real PASS/FAIL verdict". No perf
cell family exists in the harness: `grep -n 'perf' ~/.hermes/scripts/bunker-qa.sh` returns
NOTHING, and the generated qa-run.sh cell set (fresh-install, toolchain-bootstrap, lint, tests,
compose_config, docker_build, docker-deploy, upgrade, ui-probe, ci-pass, chaos-*, destroy-verify)
contains no perf cell. The arm is unsatisfiable as written. The row stays PENDING with this
blocker named for owner re-scope; the original defect this row tracked (battery never launched
due to disk) is fixed and proven above.

## What is NOT proven

- No perf/QA-load coverage exists (no such cell family) — QA-H3-PERF-1/QA-H3-PERF-2's "perf"
  intent is unimplemented in the harness.
- verify-roundtrip code-level correctness on a fresh host (blocked by missing uv/npm provisioning).
- The upgrade path (no installable previous release detected).
