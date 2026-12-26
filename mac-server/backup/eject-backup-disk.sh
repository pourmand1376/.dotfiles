#!/usr/bin/env bash
# Ejects the external Restic backup disk.
set -uo pipefail

volume="/Volumes/09130027522"

if diskutil eject "$volume"; then
  echo "SUCCESS: ejected $volume"
else
  echo "FAILED: could not eject $volume (check what is using it: lsof +D $volume)" >&2
  exit 1
fi
