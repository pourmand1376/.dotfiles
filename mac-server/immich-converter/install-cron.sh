#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
template="$script_dir/crontab"
begin='### BEGIN immich-video-compressor ###'
end='### END immich-video-compressor ###'
legacy='### immich-video-compressor-weekly ###'
tmp="$(mktemp)"
trap 'rm -f -- "$tmp"' EXIT

crontab -l 2>/dev/null |
  awk -v begin="$begin" -v end="$end" -v legacy="$legacy" '
    $0 == legacy { skip = 1; legacy_seen = 1; next }
    $0 == begin { skip = 1; next }
    $0 == end { skip = 0; next }
    skip && $0 ~ /^0 3 \* \* 0 / && legacy_seen == 1 {
      skip = 0
      legacy_seen = 0
      next
    }
    !skip
  ' >"$tmp"
cat "$template" >>"$tmp"
crontab "$tmp"
