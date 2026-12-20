#!/usr/bin/env bash
set -euo pipefail

current_ssid() {
    ipconfig getsummary en0 | sed -n 's/^[[:space:]]*SSID : //p'
}

for ssid in SANDLIGHT-5G SANDLIGHT X28-5G-49D093 X28-2.4G-49D093; do
    if [[ $(current_ssid) != "$ssid" ]]; then
        networksetup -setairportnetwork en0 "$ssid" || continue
    fi
    # networksetup can report success even when the join failed.
    if [[ $(current_ssid) == "$ssid" ]]; then
        echo "Connected to $ssid"
        exit 0
    fi
done
echo 'Could not verify a SANDLIGHT or X28 connection.' >&2
exit 1
