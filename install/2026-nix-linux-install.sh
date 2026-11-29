#!/bin/bash
# Compatibility entry point. Install Nix first; see nix/README.md.
exec "$(dirname -- "${BASH_SOURCE[0]}")/../nix/apply.sh" "$@"
