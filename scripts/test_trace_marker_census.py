#!/usr/bin/env python3
"""Offline regression tests for the trace marker census."""

import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("trace_marker_census.py")
spec = importlib.util.spec_from_file_location("trace_marker_census", SCRIPT)
census = importlib.util.module_from_spec(spec)
spec.loader.exec_module(census)


class CensusTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.board = self.root / ".coding-hermes/board/tasks.jsonl"
        self.board.parent.mkdir(parents=True)
        self.events = self.board.with_name("events.jsonl")
        self.events.write_text(
            json.dumps({"id": 3, "task_id": "X", "event_type": "task_completed"})
            + "\n",
            encoding="utf-8",
        )
        self.artifact = self.root / "artifact.txt"
        self.artifact.write_text("recorded evidence\n", encoding="utf-8")
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        subprocess.run(["git", "-C", str(self.root), "add", "."], check=True)
        subprocess.run(
            [
                "git",
                "-C",
                str(self.root),
                "-c",
                "core.hooksPath=/dev/null",
                "-c",
                "user.name=Test",
                "-c",
                "user.email=test@example.invalid",
                "commit",
                "-qm",
                "fixture",
            ],
            check=True,
        )
        self.event_ref = ".coding-hermes/board/events.jsonl#id:3"

    def set_rows(self, *rows):
        self.board.write_text(
            "".join(json.dumps(r) + "\n" for r in rows), encoding="utf-8"
        )

    def run_census(self):
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(self.root)],
            text=True,
            capture_output=True,
            check=False,
        )

    def row(
        self, evidence=None, witness=None, commit="none:unbound", status="complete"
    ):
        evidence = self.event_ref if evidence is None else evidence
        witness = "none:no-commit@" + evidence if witness is None else witness
        return {
            "id": "X",
            "status": status,
            "reasoning": f"ch:trace row=X evidence={evidence} witness={witness} commit={commit}",
        }

    def test_valid_recorded_event_and_committed_artifact(self):
        self.set_rows(self.row(), self.row("artifact.txt"))
        result = self.run_census()
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        self.assertIn("INFO documented unbound exceptions: 2", result.stdout)
        self.assertIn("TOTAL 0", result.stdout)

    def test_unbound_without_valid_evidence_fails_closed(self):
        cases = [
            self.row(witness="none:no-commit"),
            self.row(witness="none:no-commit@artifact.txt"),
            self.row("missing.txt"),
            self.row("untracked.txt"),
            self.row(".coding-hermes/board/events.jsonl#id:999"),
            self.row(".coding-hermes/board/events.jsonl#task_completed:OTHER"),
            self.row("../artifact.txt"),
            self.row(commit="none"),
        ]
        (self.root / "untracked.txt").write_text("untracked", encoding="utf-8")
        for row in cases:
            with self.subTest(row=row):
                self.set_rows(row)
                result = self.run_census()
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertIn("TOTAL 1", result.stdout)

    def test_pending_scratch_and_var_tmp_are_counted(self):
        self.set_rows(
            self.row("/tmp/nope", status="pending"),
            {
                "id": "Y",
                "status": "pending",
                "reasoning": "ch:trace row=Y evidence=/var/tmp/nope commit=none:open",
            },
        )
        result = self.run_census()
        self.assertEqual(result.returncode, 1)
        self.assertIn("CLASS B evidence= under /tmp on any row: 2", result.stdout)
        self.assertIn("TOTAL 2", result.stdout)

    def test_identical_marker_is_deduplicated(self):
        row = self.row(witness="none:unbound")
        row["worker_summary"] = row["reasoning"]
        self.set_rows(row)
        result = self.run_census()
        self.assertEqual(result.returncode, 1)
        self.assertIn("TOTAL 1", result.stdout)

    def test_malformed_board_is_misconfigured(self):
        self.board.write_text("{bad json\n", encoding="utf-8")
        result = self.run_census()
        self.assertEqual(result.returncode, 2)
        self.assertIn("MISCONFIGURED", result.stderr)


if __name__ == "__main__":
    unittest.main()
