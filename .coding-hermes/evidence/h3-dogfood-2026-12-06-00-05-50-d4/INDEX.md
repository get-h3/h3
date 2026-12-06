# Evidence — h3 dogfood tick 2026-12-06-00-05-50 (fire 5 of this tick id)

Run: 2026-12-06 ~02:30-03:30Z. Product HEAD b426e26 (records only; product paths
unchanged since delivery 1's walk at 320e3d0). Board: 766 rows / 766 distinct ids.

| file | what it proves |
|---|---|
| `INSTALL-LEG-LOCAL.md` | documented PyPI install executed on THIS host in a pristine venv (shim 0.2.0, 8702 ms cold; h3-test 48/48 rc=0, cold 703 ms, warm 585/592 ms) |
| `EPHEMERAL-LEG-BUNKER-MVP.md` | the same leg on a fresh bunker-mvp agent c33ba41f: install 4584 ms, 48/48 rc=0, 0.63 s, agent destroyed and verified absent |
| `BUNKER-SPAWN-FAILURES.txt` | bunker-las-03 / bunker-las-02 spawn failures at stage slice-limits (4/4 attempts), las-01/las-04 offline — the residual now carried by DF-H3-061 |
| `SDKPY-COUNT-DRIFT.txt` | sdk-python still advertises a 46-test battery in 8 refs across 4 files (SDKPY-GAP-069) |

Rows filed this fire: `DF-H3-061` (P3, routing: standby bunker hosts cannot spawn;
created as a skip, rewritten after the leg passed), `SDKPY-GAP-069` (P3, sibling
count drift). No code was modified; no existing row was altered.

Perf: nothing a user would feel — the whole compliance battery is sub-second warm
and ~0.1 s slower cold on both hosts. No PERF row on purpose.
