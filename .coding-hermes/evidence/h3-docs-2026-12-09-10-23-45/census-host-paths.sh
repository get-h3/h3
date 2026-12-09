#!/bin/bash
# Host-path census for the claim in docs/traceability-doctrine.md section 4
# ("the board and events name rows, commits, run ids and workflow names only").
# Prints three counts; all must be 0 for the section-4 sentence to stand as written.
# Usage: bash census-host-paths.sh [repo-root]
set -u
REPO="${1:-/home/kara/get-h3/h3}"
cd "$REPO" || exit 2

board=$(grep -c '/home/kara' .coding-hermes/board/tasks.jsonl)
events=$(grep -c '/home/kara' .coding-hermes/board/events.jsonl)
example=$(sed -n '46p' docs/traceability-doctrine.md | grep -c '/home/kara')

printf 'tasks.jsonl lines with /home/kara: %s\n' "$board"
printf 'events.jsonl lines with /home/kara: %s\n' "$events"
printf 'doctrine line 46 (example marker) with /home/kara: %s\n' "$example"
printf 'TOTAL %s\n' "$((board + events + example))"

[ "$board" -eq 0 ] && [ "$events" -eq 0 ] && [ "$example" -eq 0 ] && exit 0
exit 1
