#!/usr/bin/env python3
"""Marker resolvability census for the h3 board (read-only).

Classes reported (each must be 0 before this lane's repair row closes):
  A  a marker on a COMPLETE row whose commit= field is none:* (unbound)
  B  a marker whose evidence= field points under /tmp or /var/tmp (pruned)

Prints one line per offending row then a total. Exit 1 if any class is non-zero,
so it can be wired into a gate.

Usage: python3 census-marker-rot.py [repo-root]
"""

import json
import os
import re
import sys

TOKEN = "ch:tra" + "ce"
MARKER = re.compile(TOKEN + r"\s+row=[^\n\"\\]*")
REPO = sys.argv[1] if len(sys.argv) > 1 else "/home/kara/get-h3/h3"
BOARD = os.path.join(REPO, ".coding-hermes/board/tasks.jsonl")


def field(marker, name):
    m = re.search(r"\b" + name + r"=(\S+)", marker)
    return m.group(1) if m else ""


rows = []
with open(BOARD) as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except json.JSONDecodeError:
            pass

seen = set()
class_a, class_b = [], []
for row in rows:
    rid = str(row.get("id"))
    for key, val in row.items():
        blob = (
            val
            if isinstance(val, str)
            else (json.dumps(val) if isinstance(val, dict) else "")
        )
        if TOKEN not in blob:
            continue
        for marker in MARKER.findall(blob):
            dedup = (rid, field(marker, "commit"), field(marker, "evidence"))
            if dedup in seen:
                continue
            seen.add(dedup)
            if str(row.get("status")) == "complete" and field(
                marker, "commit"
            ).startswith("none"):
                class_a.append(
                    (rid, field(marker, "commit"), str(row.get("commit_hash")))
                )
            ev = field(marker, "evidence")
            if ev.startswith(("/tmp", "/var/tmp")):
                class_b.append(
                    (rid, ev.split(",")[0], os.path.exists(ev.split(",")[0]))
                )

print("CLASS A unbound commit= on a complete row: %d" % len(class_a))
for rid, commit, sha in class_a:
    print("  %-22s commit=%-22s row.commit_hash=%s" % (rid, commit, sha))
print("CLASS B evidence= under /tmp on any row: %d" % len(class_b))
for rid, path, exists in class_b:
    print("  %-22s %-58s exists=%s" % (rid, path, exists))
print("TOTAL %d" % (len(class_a) + len(class_b)))
sys.exit(1 if (class_a or class_b) else 0)
