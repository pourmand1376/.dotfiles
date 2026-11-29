"""Run with: python3 -m unittest discover -s fish/tests."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


FUNCTION = Path(__file__).resolve().parents[1] / ".config/fish/functions/fzf_shared_history.fish"


class SharedHistoryTest(unittest.TestCase):
    def test_search_does_not_merge(self):
        script = r'''
            source "$argv[1]"
            function check
                if not $argv
                    printf 'Failed: %s\n' (string join ' ' -- $argv) >&2
                    exit 1
                end
            end
            function commandline
                switch "$argv[1]"
                    case --replace
                        set -g selected (string join \n -- $argv[3..] | string collect)
                    case --function
                    case '*'
                        printf '%s' "$test_query"
                end
            end
            function _fzf_wrapper
                command fzf $argv --filter="$test_query"
            end

            # Both the default history and an unexported custom name must work.
            for session in fish custom_test
                if test "$session" = fish
                    set --erase fish_history
                else
                    set -g fish_history $session
                end
                set -g fish_private_mode ''
                builtin history append LOCAL_ONLY
                set -l before (builtin history --null | string split0)
                # Fixed timestamps avoid history append's future-dated entries.
                command mkdir -p "$XDG_DATA_HOME/fish"
                printf '%s\n' '- cmd: FOREIGN_ONLY' '  when: 1' \
                    '- cmd: printf one\nprintf two' '  when: 1' \
                    >> "$XDG_DATA_HOME/fish/"{$session}_history
                check test (count (builtin history search --exact FOREIGN_ONLY)) -eq 0

                set -g test_query FOREIGN_ONLY
                fzf_shared_history
                check test "$selected" = FOREIGN_ONLY
                check test (string join \n -- $before) = (builtin history --null | string split0 | string join \n)

                set -g test_query 'printf one'
                fzf_shared_history
                set -l multiline (string join \n -- 'printf one' 'printf two' | string collect)
                check test "$selected" = "$multiline"

                set -g test_query NO_MATCH
                set -g selected unchanged
                fzf_shared_history
                check test "$selected" = unchanged

                # Private/disabled history must stay in-memory, not read disk.
                set -g fish_private_mode 1
                set -g test_query FOREIGN_ONLY
                fzf_shared_history
                check test "$selected" = unchanged
                set -g test_query LOCAL_ONLY
                fzf_shared_history
                check test "$selected" = LOCAL_ONLY
            end
            set -g fish_private_mode ''
            set -g fish_history ''
            builtin history append MEMORY_ONLY
            set -g test_query MEMORY_ONLY
            fzf_shared_history
            check test "$selected" = MEMORY_ONLY
        '''
        with tempfile.TemporaryDirectory(prefix="fish-history-test-") as directory:
            env = dict(os.environ, HOME=directory, XDG_DATA_HOME=directory,
                       XDG_CONFIG_HOME=directory, XDG_CACHE_HOME=directory)
            env.pop("fish_history", None)
            env.pop("fish_private_mode", None)
            result = subprocess.run(
                ["fish", "-c", script, "--", str(FUNCTION)],
                env=env, capture_output=True, text=True, timeout=20,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
