import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "obsidian-quartz-sync.py"
HEADER = "---\npublish: true\ntitle: Example note\n---\n"


class QuartzSyncTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        self.vault = root / "vault"
        self.vault.mkdir()
        self.content = root / "content"
        self.content.mkdir()
        self.previous = self.content / "previous.md"
        self.previous.write_text("Already published\n")
        self.config = root / "config.yml"
        self.config.write_text(json.dumps({
            "log_file": str(root / "sync.log"),
            "obsidian_folder": str(self.vault),
            "quartz_folder": str(self.content),
            "ignore_folders": [],
        }))

    def sync(self):
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(self.config)],
            capture_output=True, text=True, timeout=20,
        )

    def test_missing_vault_does_not_delete_output(self):
        self.vault.rmdir()
        result = self.sync()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("vault directory does not exist", result.stderr)
        self.assertTrue(self.previous.exists())

    def test_bad_marker_order_changes_no_output(self):
        (self.vault / "good.md").write_text(HEADER + "Public\n")
        (self.vault / "bad.md").write_text(HEADER + "%%private-stop%%\n%%private-start%%\nPrivate\n")
        result = self.sync()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("unexpected private-stop marker", result.stderr)
        self.assertEqual(list(self.content.iterdir()), [self.previous])

    def test_valid_sync_redacts_and_removes_stale_output(self):
        note = self.vault / "note.md"
        note.write_text(HEADER + "Public\n%%private-start%%\nPrivate\n%%private-stop%%\nPublic again\n")
        result = self.sync()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.content / note.name).read_text(), HEADER + "Public\nPublic again\n")
        self.assertFalse(self.previous.exists())
