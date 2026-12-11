# DOC-54 / DOC-55 evidence

Baseline: commit 10fc8b4, Node 22.22.3, npm 10.9.8, Python 3.14.9; h3-test 0.2.0 and h3-harness-sdk 0.1.6 from PyPI. Fresh scratch projects with package.json or virtualenv; no persistent server.

- `before-harness.ts`: sdk.html TypeScript copy. The page's original Run command exited 0 with no listener. `before-ts-red-served.json`: the same block with a separate node-server wrapper, 47/48, failed `process_text_finished_false`.
- `before-harness.py.txt`: sdk.html Python copy, served using uvicorn. `before-python-red.json`: 43/48; failed `process_text_finished_false`, `process_preserves_history`, `cancel_unknown_session`, `session_not_found`, `session_get_after_process`.
- `typescript-sdk.ts`, `typescript-index.ts`, `typescript-guide.ts`, `python-sdk.py.txt`: exact textarea content from the corrected pages. Their matching `*-battery.json` files record 48/48, exit 0. Each was started in a separate scratch project using the page's Run command (and its install step where separate), with curl -sf /v1/health succeeding first. The Python copy imports the SDK's complete echo example; the minimal subclass is explicitly identified as not battery-clean.
- The preserved Python scaffold alternative was executed verbatim in a separate scratch directory and returned HTTP 200 at `/v1/health`.
- All test server process groups were terminated after the runs. Optional battery capabilities are soft-passed as described in individual result details, not claimed as tested features.

Generator search: `git ls-files '*generat*' '*sdk*'` and `rg 'sdk\.html|typescript-full|harness\.ts|@hono/node-server'` found no SDK page generator; the only tracked generators are roundtrip fixture generators. The three static published pages were edited directly.
