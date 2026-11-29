#!/bin/bash
# Walkthrough probe against one echo instance; $1 = port, $2 = label.
B="http://localhost:$1"
echo "===== ARM $2 (port $1) ====="
S="s_walk_$2"
echo "-- health --"
curl -s $B/v1/health; echo
echo "-- process --"
curl -s -X POST $B/v1/process -H 'Content-Type: application/json' \
 -d "{\"session_id\":\"$S\",\"message\":{\"role\":\"user\",\"content\":\"hello from the integration guide\",\"timestamp\":\"2026-09-18T14:00:00Z\"},\"identity\":{\"platform\":\"cli\",\"chat_id\":\"local\"},\"context\":{\"history\":[],\"tools\":[],\"models\":[],\"config\":{\"max_iterations\":50,\"timeout_seconds\":600},\"session_state\":{\"turn_count\":0,\"total_tool_calls\":0,\"total_llm_calls\":0,\"cost_so_far\":0,\"started_at\":\"2026-09-18T14:00:00Z\"}}}"
echo
echo "-- result #1 (doc expects decision text echo-002) --"
curl -s -X POST $B/v1/result -H 'Content-Type: application/json' \
 -d "{\"session_id\":\"$S\",\"decision_id\":\"echo-001\",\"result\":{\"type\":\"text_sent\",\"success\":true}}"
echo
echo "-- session GET (doc expects status=active, current_decision=echo-002) --"
curl -s $B/v1/sessions/$S; echo
echo "-- result #2 --"
curl -s -X POST $B/v1/result -H 'Content-Type: application/json' \
 -d "{\"session_id\":\"$S\",\"decision_id\":\"echo-002\",\"result\":{\"type\":\"text_sent\",\"success\":true}}"
echo
echo "-- second, independent session: does it inherit the counter? --"
curl -s -X POST $B/v1/process -H 'Content-Type: application/json' \
 -d "{\"session_id\":\"$S-b\",\"message\":{\"role\":\"user\",\"content\":\"second session first turn\",\"timestamp\":\"2026-09-18T14:01:00Z\"},\"identity\":{\"platform\":\"cli\",\"chat_id\":\"local\"},\"context\":{\"history\":[],\"tools\":[],\"models\":[],\"config\":{\"max_iterations\":50,\"timeout_seconds\":600},\"session_state\":{\"turn_count\":0,\"total_tool_calls\":0,\"total_llm_calls\":0,\"cost_so_far\":0,\"started_at\":\"2026-09-18T14:01:00Z\"}}}"
echo
echo "-- second session result #1 (fresh session, first-ever result for it) --"
curl -s -X POST $B/v1/result -H 'Content-Type: application/json' \
 -d "{\"session_id\":\"$S-b\",\"decision_id\":\"echo-001\",\"result\":{\"type\":\"text_sent\",\"success\":true}}"
echo
