from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).with_name("stage_review.py")


class StageReviewCliTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.git("init", "-b", "main")
        self.git("config", "user.name", "Test User")
        self.git("config", "user.email", "test@example.invalid")
        self.write("root-only.md", "repository root\n")
        self.write("workspace/project/docs/allowed.md", "nested project file\n")
        self.write("workspace/project/docs/other.md", "another nested file\n")
        self.git("add", ".")
        self.git("commit", "-m", "initial")
        self.project = self.root / "workspace/project"

    def tearDown(self) -> None:
        self.temp.cleanup()

    def git(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["git", "-C", str(self.root), *args],
            check=True,
            capture_output=True,
            text=True,
        )

    def write(self, relative: str, content: str) -> None:
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")

    def stage(self, *arguments: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [
                sys.executable,
                str(SCRIPT),
                "stage",
                "--project-root",
                str(self.project),
                *arguments,
            ],
            capture_output=True,
            text=True,
            env={**os.environ, "PYTHONDONTWRITEBYTECODE": "1"},
        )

    def test_audit_uses_nested_project_root_and_explicit_paths(self) -> None:
        result = self.stage("--mode", "audit")
        self.assertEqual(result.returncode, 0, result.stderr)
        manifest = json.loads(result.stdout)
        files = {path for cluster in manifest["clusters"] for path in cluster["files"]}
        self.assertIn("docs/allowed.md", files)
        self.assertIn("docs/other.md", files)
        self.assertNotIn("root-only.md", files)
        self.assertFalse(any(path.startswith("workspace/project/") for path in files))

        explicit = self.stage("--mode", "audit", "--paths", "docs/allowed.md")
        self.assertEqual(explicit.returncode, 0, explicit.stderr)
        explicit_manifest = json.loads(explicit.stdout)
        explicit_files = {
            path for cluster in explicit_manifest["clusters"] for path in cluster["files"]
        }
        self.assertEqual(explicit_files, {"docs/allowed.md"})

    def test_staged_rejects_base_and_exact_base(self) -> None:
        for base_args in (
            ("--base", "HEAD"),
            ("--base", "HEAD", "--exact-base"),
            ("--exact-base",),
        ):
            with self.subTest(base_args=base_args):
                result = self.stage("--mode", "change", "--staged", *base_args)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("--staged", result.stderr)
                self.assertIn("--exact-base" if "--exact-base" in base_args else "--base", result.stderr)
                self.assertIn("conflict", result.stderr.lower())

    def test_audit_churn_uses_nested_review_root_paths(self) -> None:
        for index in range(3):
            self.write("workspace/project/docs/allowed.md", f"touch {index}\\n")
            self.git("add", "workspace/project/docs/allowed.md")
            self.git("commit", "-m", f"touch allowed {index}")

        result = self.stage("--mode", "audit", "--paths", "docs/allowed.md")
        self.assertEqual(result.returncode, 0, result.stderr)
        manifest = json.loads(result.stdout)
        matching = [
            cluster for cluster in manifest["clusters"] if "docs/allowed.md" in cluster["files"]
        ]
        self.assertEqual(len(matching), 1)
        self.assertEqual(matching[0]["churn"], 4)

    def test_head_with_untracked_is_rejected_without_worktree(self) -> None:
        before = self.git("worktree", "list", "--porcelain").stdout
        result = self.stage("--mode", "change", "--head", "HEAD", "--untracked")
        after = self.git("worktree", "list", "--porcelain").stdout
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--head", result.stderr)
        self.assertIn("--untracked", result.stderr)
        self.assertIn("conflict", result.stderr.lower())
        self.assertEqual(after, before)


if __name__ == "__main__":
    unittest.main()
