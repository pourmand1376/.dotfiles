# Repository agent instructions

Use the repository root as the working directory. This is a Nix + GNU Stow dotfiles repository, not a conventional application.

## Main workflow

- Use `just check` as the baseline validation command. It checks shell and Fish syntax and runs the Fish and Python `unittest` suites.
- On macOS, use `just preflight` when changing Nix configuration. It also runs ShellCheck and builds `nix#darwinConfigurations.AmirMac.system` without activating it.
- Apply configuration with `./nix/apply.sh`; use `update` only when intentionally updating flake inputs, and `gc` for garbage collection.
- Run focused tests with the same `unittest` module paths used by `just check`, for example:

  ```bash
  uv run --no-project python -m unittest fish.tests.test_env_file.EnvFileTest.test_preserves_quoting_and_path
  uv run --no-project --with python-frontmatter python -m unittest scripts.tests.test_quartz_sync.QuartzSyncTest.test_valid_sync_redacts_and_removes_stale_output
  ```

## Architecture constraints

- `nix/packages.nix` defines shared CLI packages; `nix/darwin.nix` defines macOS-specific system packages, Homebrew, App Store apps, fonts, and settings.
- `nix/apply.sh` is the platform entry point and owns the Stow package lists. Any new top-level folder must be classified in `STOW_COMMON`, `STOW_MAC`, or `STOW_SKIP`.
- Edit tracked Stow package files, not the resulting links in `$HOME`.
- Keep dependency versions reproducible through `nix/flake.lock`; do not use `nix profile install` for repository-managed tools.
- Treat `install/` as historical unless the task explicitly targets one of those scripts.
- Read `Claude.md` for the repository's required direct, evidence-based reporting style.

