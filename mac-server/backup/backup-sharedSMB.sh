#!/usr/bin/env bash
set -euo pipefail

localrc="$HOME/.localrc"
if [[ ! -r "$localrc" ]]; then
  echo "Cannot read Restic credentials: $localrc" >&2
  exit 1
fi
# shellcheck source=/dev/null
source "$localrc"
if [[ -z "${RESTIC_PASSWORD:-}" ]]; then
  echo "RESTIC_PASSWORD is empty after sourcing $localrc" >&2
  exit 1
fi
if [[ -z "${RESTIC_REPOSITORY:-}" ]]; then
  echo "RESTIC_REPOSITORY is empty after sourcing $localrc" >&2
  exit 1
fi

status=0
repository="$RESTIC_REPOSITORY"
restic -r "$repository" backup /Users/smbuser/SharedSMB/ || status=$?
exit "$status"
