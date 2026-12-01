set shell := ["bash", "-euo", "pipefail", "-c"]
export PYTHONDONTWRITEBYTECODE := "1"

# Run syntax checks and tests locally or in CI.
check:
    dash -n profile/.profile
    zsh -n zsh/.zprofile
    zsh -n zsh/.zshrc
    bash -n bash/.bashrc
    git ls-files -z -- 'nix/*.sh' 'scripts/*.sh' 'mac-server/*.sh' 'yazi/*.sh' install/install_arch.sh install/2026-nix-linux-install.sh \
        | xargs -0 -n 1 bash -n --
    git ls-files -z -- '*.fish' | xargs -0 -n 1 fish --no-config -n
    uv run --no-project python -m unittest discover -s fish/tests
    uv run --no-project --with python-frontmatter python -m unittest discover -s scripts/tests

# Check and preview the macOS build without activating it.
preflight: check
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "$(uname -s)" != Darwin ]; then
        echo >&2 'preflight builds the macOS configuration; use just check on Linux.'
        exit 1
    fi

    echo 'Linting active Bash scripts…'
    git ls-files -z -- 'nix/*.sh' 'scripts/*.sh' 'mac-server/*.sh' install/2026-nix-linux-install.sh \
        | nix shell --no-update-lock-file --inputs-from ./nix nixpkgs#shellcheck \
            --command xargs -0 shellcheck --shell=bash --

    echo 'Building the macOS configuration…'
    system="$(NIX_PRIMARY_USER="$(id -un)" NIX_MAS_APPS=0 \
        nix build --impure --no-update-lock-file --no-link --print-out-paths \
        ./nix#darwinConfigurations.AmirMac.system)"
    printf 'Built %s\n' "$system"
    if [ -e /run/current-system ]; then
        changes="$(nix store diff-closures /run/current-system "$system")"
        printf '%s\n' "${changes:-No Nix package changes.}"
    else
        echo 'No active Nix system to compare against.'
    fi
