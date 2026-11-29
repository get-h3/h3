#!/bin/bash
# Replay docs/integration.md §4.1 walkthrough VERBATIM against the live sdk-go echo harness.
B=http://localhost:9191
echo "=== 1. GET /v1/health ==="
curl -s $B/v1/health; echo
echo "=== 2. POST /v1/process (doc line 194-195 body) ==="
curl -s -X POST $B/v1/process \
  -H 'Content-Type: application/json' \
  -d '{"session_id":"s_walkthrough_01","message":{"role":"user","content":"hello from the integration guide","timestamp":"2026-09-18T14:00:00Z"},"identity":{"platform":"cli","chat_id":"local"},"context":{"history":[],"tools":[],"models":[],"config":{"max_iterations":50,"timeout_seconds":600},"session_state":{"turn_count":0,"total_tool_calls":0,"total_llm_calls":0,"cost_so_far":0,"started_at":"2026-09-18T14:00:00Z"}}}'
echo
echo "=== 3. POST /v1/result (doc line 204) ==="
curl -s -X POST $B/v1/result \
  -H 'Content-Type: application/json' \
  -d '{"session_id":"s_walkthrough_01","decision_id":"echo-001","result":{"type":"text_sent","success":true}}'
echo
echo "=== 4. GET /v1/sessions/s_walkthrough_01 (doc line 203) ==="
curl -s $B/v1/sessions/s_walkthrough_01; echo
echo "=== 5. DELETE /v1/sessions/s_walkthrough_01 (doc line 211) ==="
curl -s -X DELETE $B/v1/sessions/s_walkthrough_01; echo
echo "=== 6. GET unknown session (doc line 216: expects 404 + SESSION_NOT_FOUND) ==="
curl -s -i $B/v1/sessions/no-such-session | head -8
echo
echo "=== 7. GET deleted session (doc says same 404) ==="
curl -s -o /dev/null -w "deleted_session_http=%{http_code}\n" $B/v1/sessions/s_walkthrough_01
