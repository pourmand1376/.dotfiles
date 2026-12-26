# Copilot instructions

## Repository shape

This repository manages personal macOS and Linux environments:

- Top-level configuration folders are GNU Stow packages. They are linked into `$HOME` by `nix/apply.sh`.
- `nix/` is the source of truth for packages and system configuration. `packages.nix` is shared by macOS and Linux; `darwin.nix` contains macOS-only nix-darwin, Homebrew, App Store, fonts, and system settings.
- `mac-server/` contains Docker Compose services and operational scripts for the home server.
- `scripts/` contains standalone Python and shell utilities; `scripts/tests/` contains Python `unittest` tests.
- `fish/tests/` contains Python tests that execute Fish functions in isolated temporary homes.
- `install/` contains historical installers. New installation behavior belongs in the Nix/Stow path unless the task explicitly targets a legacy recipe.

`nix/apply.sh` selects the platform: macOS activates `darwinConfigurations.AmirMac` with `darwin-rebuild`, while Linux builds the flake package environment into `~/.local/share/nix-tools`. Both paths simulate Stow conflicts before applying and then re-stow the configured package lists. When adding or renaming a top-level folder, update `STOW_COMMON`, `STOW_MAC`, or `STOW_SKIP` in `nix/apply.sh`; otherwise apply prints a warning and the folder is not handled.

The flake uses `nixpkgs-unstable`, with selected inputs and overlays pinned in `nix/flake.lock`. Do not install repository packages with `nix profile install`; use `packages.nix` and the flake so both machines remain reproducible.

## Commands

Run from the repository root:

```bash
# Syntax checks and all tests; this is the CI command.
just check

# macOS only: check, ShellCheck active Bash scripts, build the locked Darwin
# configuration, and show closure differences without activating it.
just preflight

# Apply the current configuration.
./nix/apply.sh

# Update flake inputs, apply them, upgrade Homebrew on macOS, and collect garbage.
./nix/apply.sh update

# Remove generations older than 30 days and unused Nix store paths.
./nix/apply.sh gc
```

`just check` runs shell syntax checks, Fish syntax checks, and both test suites. It uses:

```bash
uv run --no-project python -m unittest discover -s fish/tests
uv run --no-project --with python-frontmatter python -m unittest discover -s scripts/tests
```

Run one test with the same runners, for example:

```bash
uv run --no-project python -m unittest fish.tests.test_env_file.EnvFileTest.test_preserves_quoting_and_path
uv run --no-project --with python-frontmatter python -m unittest scripts.tests.test_quartz_sync.QuartzSyncTest.test_valid_sync_redacts_and_removes_stale_output
```

CI runs `just check` on `macos-15` after installing `fish`, `fzf`, `just`, and `uv`. `just preflight` is intended for macOS because it builds the Darwin configuration.

## Change conventions

- Keep shell scripts compatible with the repository's strict Bash mode (`set -euo pipefail`) and preserve explicit nonzero failures. Shell syntax is checked for tracked scripts by `just check`; active Bash scripts are ShellChecked by `just preflight`.
- Keep package and macOS setting changes in `nix/packages.nix` and `nix/darwin.nix`, respectively. `flake.nix` wires shared packages, overlays, and the two supported platform families; avoid duplicating package lists there.
- Preserve the lockfile when making ordinary configuration changes. Update it only when intentionally changing dependency inputs, using `./nix/apply.sh update` or the corresponding flake command.
- Dotfile changes should be made in the tracked Stow package, not in the linked file under `$HOME`. `nixapply`/`nixup` re-stow packages and remove links for files deleted from the repository.
- Fish behavior is tested by sourcing the function directly with `fish --no-config`; tests use temporary `HOME`/XDG directories to avoid the real user environment.
- Python utilities are tested with standard-library `unittest`; tests commonly load scripts with `runpy`, subprocesses, or patched dependencies rather than installing the repository as a package.
- The repository's project-specific communication rule is in `Claude.md`: report concrete evidence and actual command output, avoid unsupported root-cause claims, and be direct.

