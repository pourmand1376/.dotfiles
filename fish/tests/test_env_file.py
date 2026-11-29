from pathlib import Path
import os
import subprocess
import tempfile
import unittest


FUNCTION = Path(__file__).resolve().parents[1] / ".config/fish/functions/load_env_file.fish"


class EnvFileTest(unittest.TestCase):
    def test_preserves_quoting_and_path(self):
        with tempfile.TemporaryDirectory() as directory:
            localrc = Path(directory) / "localrc"
            localrc.write_text(
                "export REVIEW_VAR=a REVIEW_VAR_SUFFIX=b\n"
                'export REVIEW_EXPANDED="$REVIEW_VAR:$REVIEW_VAR_SUFFIX"\n'
                "export REVIEW_LITERAL='literal $REVIEW_VAR'\n"
                "export REVIEW_MULTILINE=$'first\\nsecond\\n'\n"
                'export PATH="$PATH:/new path"\n'
            )
            result = subprocess.run(
                ["fish", "--no-config", "-c", r'''
                    source "$argv[1]"
                    load_env_file "$argv[2]"; or exit 1
                    printf '%s\0' "$REVIEW_EXPANDED" "$REVIEW_LITERAL" "$REVIEW_MULTILINE" "$PATH[-1]"
                ''', "--", str(FUNCTION), str(localrc)],
                env=dict(os.environ, HOME=directory), capture_output=True, timeout=20,
            )
            self.assertEqual(result.returncode, 0, result.stderr.decode())
            self.assertEqual(result.stdout, b"a:b\0literal $REVIEW_VAR\0first\nsecond\n\0/new path\0")
