#!/usr/bin/env python3
"""Trace-marker coverage census for the h3 board (read-only).

Prints, for .coding-hermes/board/tasks.jsonl:
  closed_rows, rows_with_marker, rows_closed_without_either_surface,
  closed_rows_with_task_completed_event, distinct_event_types

The marker token is assembled at runtime so this tracked file carries no
literal marker string (a literal one inflates every marker census).
Usage: python3 census-markers.py [repo-root]
"""

import json
import os
import re
import sys

TOKEN = "ch:tra" + "ce"
MARKER = re.compile(TOKEN + r"\s+row=\S+")
REPO = sys.argv[1] if len(sys.argv) > 1 else "/home/kara/get-h3/h3"
BOARD = os.path.join(REPO, ".coding-hermes/board/tasks.jsonl")
EVENTS = os.path.join(REPO, ".coding-hermes/board/events.jsonl")


def load(path):
    rows = []
    with open(path) as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                rows.append(json.loads(line))
            except json.JSONDecodeError:
                pass
    return rows


def has_marker(row):
    if MARKER.search(json.dumps(row)):
        return True
    sha = str(row.get("commit_hash") or "")
    if re.fullmatch(r"[0-9a-f]{7,40}", sha):
        import subprocess

        body = subprocess.run(
            ["git", "-C", REPO, "log", "-1", "--format=%B", sha],
            capture_output=True,
            text=True,
        ).stdout
        if MARKER.search(body):
            return True
    return False


rows = load(BOARD)
closed = [r for r in rows if r.get("status") == "complete"]
events = load(EVENTS)
completed_ids = {
    str(e.get("task_id") or e.get("id") or "")
    for e in events
    if e.get("event_type") == "task_completed"
}
types = {}
for e in events:
    types[e.get("event_type")] = types.get(e.get("event_type"), 0) + 1

in_row = [r for r in closed if MARKER.search(json.dumps(r))]
either = [r for r in closed if has_marker(r)]
with_event = [r for r in closed if str(r.get("id")) in completed_ids]

print("rows total: %d" % len(rows))
print("closed(complete): %d" % len(closed))
print("closed WITH a marker in the row record: %d" % len(in_row))
print("closed WITH a marker in the row record OR the closing commit: %d" % len(either))
print("closed with NEITHER surface: %d" % (len(closed) - len(either)))
print("closed rows with a task_completed event: %d" % len(with_event))
print(
    "closed rows WITHOUT a task_completed event: %d" % (len(closed) - len(with_event))
)
print("distinct event_type values: %d" % len(types))
for k, v in sorted(types.items(), key=lambda kv: -kv[1])[:6]:
    print("  %-20s %d" % (str(k), v))
