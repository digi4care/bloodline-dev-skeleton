#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = ["pyyaml>=6.0.2,<7"]
# ///
from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).with_name("spec_lint.py")


class SpecLintCliTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.ticket = self.root / "story-example.md"
        self.ticket.write_text(
            "---\ntype: story\ntitle: Example\n---\n\n"
            "## Requirements\n\n"
            "- REQ-01: The system shall be robust.\n",
            encoding="utf-8",
        )
        self.result = self.root / "story-example-result.md"
        self.result.write_text("---\nstatus: done\n---\n", encoding="utf-8")

    def tearDown(self) -> None:
        self.temp.cleanup()

    def lint(self, *paths: Path) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(SCRIPT), *(str(path) for path in paths)],
            capture_output=True,
            text=True,
            env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1"},
        )

    def test_done_ticket_is_skipped_when_result_sibling_reports_status(self) -> None:
        result = self.lint(self.ticket)
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["files_skipped"], [self.ticket.as_posix()])
        self.assertEqual(report["files_checked"], 0)
        self.assertEqual(report["findings"], [])

    def test_directory_scan_excludes_result_files(self) -> None:
        result = self.lint(self.root)
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertNotIn(self.result.as_posix(), report["files_skipped"])
        self.assertEqual(report["files_checked"], 0)

    def test_legacy_plan_status_still_skips_done_ticket(self) -> None:
        self.result.unlink()
        plan = self.root / "story-example-plan.md"
        plan.write_text("---\nstatus: done\n---\n", encoding="utf-8")
        result = self.lint(self.ticket)
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["files_skipped"], [self.ticket.as_posix()])
        self.assertEqual(report["files_checked"], 0)



if __name__ == "__main__":
    unittest.main()
