#!/usr/bin/env python3
"""Report unbound complete-row commits and scratch-backed trace evidence.

Usage: python3 scripts/trace_marker_census.py [repo-root]
Exit 0 for no offenders, 1 for drift, 2 for an unreadable or invalid board.
An exception requires commit=none:<reason>, witness=none:<reason>@<artifact>
and a matching evidence=<artifact>. The artifact must exist in this checkout and
in HEAD. Event references use events.jsonl#id:<id> or #<event-type>:<row-id>;
the referenced event must actually name that row. Exceptions are INFO, not
proof of a commit or a replacement for the original pruned evidence.
"""

import json
import re
import subprocess
import sys
from functools import lru_cache
from pathlib import Path

TOKEN = "ch:tra" + "ce"
MARKER = re.compile(re.escape(TOKEN) + r'\s+row=[^\n"\\]*')
EVENTS = ".coding-hermes/board/events.jsonl"


def field(marker, name):
    match = re.search(r"\b" + re.escape(name) + r"=(\S+)", marker)
    return match.group(1) if match else ""


@lru_cache(maxsize=None)
def committed_artifact(root, path):
    result = subprocess.run(
        ["git", "-C", str(root), "cat-file", "-e", "HEAD:" + path],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return result.returncode == 0


@lru_cache(maxsize=None)
def committed_events(root):
    result = subprocess.run(
        ["git", "-C", str(root), "show", "HEAD:" + EVENTS],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        check=False,
    )
    if result.returncode:
        return ()
    try:
        return tuple(
            json.loads(line) for line in result.stdout.splitlines() if line.strip()
        )
    except json.JSONDecodeError:
        return ()


def valid_exception(root, rid, commit, witness, evidence):
    if not re.fullmatch(r"none:[^\s:@]+", commit):
        return False
    match = re.fullmatch(r"none:([^\s:@]+)@([^\s]+)", witness)
    if not match or match.group(2) != evidence:
        return False
    path, separator, fragment = evidence.partition("#")
    candidate = Path(path)
    if candidate.is_absolute() or ".." in candidate.parts or not candidate.parts:
        return False
    full = (root / candidate).resolve()
    if not full.is_relative_to(root.resolve()) or not full.exists():
        return False
    if not committed_artifact(root, path):
        return False
    if path != EVENTS:
        return not separator
    if not separator or ":" not in fragment:
        return False
    kind, identifier = fragment.split(":", 1)
    if not identifier:
        return False
    for event in committed_events(root):
        if not isinstance(event, dict):
            continue
        names_row = rid in (str(event.get("task_id")), str(event.get("row_id"))) or (
            re.search(
                r"(?<![\w-])" + re.escape(rid) + r"(?![\w-])",
                str(event.get("title", "")),
            )
            is not None
        )
        if not names_row:
            continue
        if kind == "id" and str(event.get("id")) == identifier:
            return True
        event_type = event.get("event_type") or event.get("event") or event.get("type")
        if (
            kind in ("task_completed", "close")
            and event_type == kind
            and identifier == rid
        ):
            return True
    return False


def census(root):
    board = root / ".coding-hermes/board/tasks.jsonl"
    seen = set()
    class_a = []
    class_b = []
    exceptions = []
    with board.open(encoding="utf-8") as source:
        for line_number, line in enumerate(source, 1):
            if not line.strip():
                continue
            try:
                row = json.loads(line)
            except json.JSONDecodeError as exc:
                raise ValueError(f"{board}:{line_number}: {exc}") from exc
            if not isinstance(row, dict):
                raise ValueError(f"{board}:{line_number}: expected a JSON object")
            rid = str(row.get("id"))
            for value in row.values():
                blob = (
                    value
                    if isinstance(value, str)
                    else (json.dumps(value) if isinstance(value, dict) else "")
                )
                for marker in MARKER.findall(blob):
                    commit = field(marker, "commit")
                    evidence = field(marker, "evidence")
                    witness = field(marker, "witness")
                    key = (rid, commit, evidence, witness)
                    if key in seen:
                        continue
                    seen.add(key)
                    if row.get("status") == "complete" and commit.startswith("none"):
                        entry = (rid, commit, row.get("commit_hash"))
                        if valid_exception(root, rid, commit, witness, evidence):
                            exceptions.append(entry)
                        else:
                            class_a.append(entry)
                    if evidence.startswith(("/tmp", "/var/tmp")):
                        class_b.append((rid, evidence))
    return class_a, class_b, exceptions


def main():
    if len(sys.argv) > 2:
        print(__doc__, file=sys.stderr)
        return 2
    root = (
        Path(sys.argv[1])
        if len(sys.argv) == 2
        else Path(__file__).resolve().parent.parent
    )
    try:
        class_a, class_b, exceptions = census(root)
    except (OSError, UnicodeError, ValueError) as exc:
        print(f"trace-marker-census: MISCONFIGURED: {exc}", file=sys.stderr)
        return 2
    print(f"CLASS A unbound commit= without documented exception: {len(class_a)}")
    for rid, commit, sha in class_a:
        print(f"  {rid}: commit={commit} row.commit_hash={sha}")
    print(f"INFO documented unbound exceptions: {len(exceptions)}")
    for rid, commit, sha in exceptions:
        print(f"  {rid}: commit={commit} row.commit_hash={sha}")
    print(f"CLASS B evidence= under /tmp on any row: {len(class_b)}")
    for rid, evidence in class_b:
        print(f"  {rid}: evidence={evidence}")
    total = len(class_a) + len(class_b)
    print(f"TOTAL {total}")
    print("trace-marker-census: " + ("DRIFT" if total else "OK"))
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
