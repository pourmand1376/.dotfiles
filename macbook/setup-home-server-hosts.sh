#!/usr/bin/env bash
set -euo pipefail

SERVER_IP="${MAC_SERVER_IP:-192.168.1.50}"
MARKER="# managed by dotfiles mac-server reverse proxy"
HOSTS_FILE="/etc/hosts"
TEMP_FILE="$(mktemp)"
trap 'rm -f "$TEMP_FILE"' EXIT

HOSTNAMES=(
  gogs.home.arpa
  files.home.arpa
  photos.home.arpa
  calibre.home.arpa
  home.home.arpa
)

sudo awk -v marker="$MARKER" 'index($0, marker) == 0 { print }' "$HOSTS_FILE" >"$TEMP_FILE"
printf '%s %s %s\n' "$SERVER_IP" "${HOSTNAMES[*]}" "$MARKER" >>"$TEMP_FILE"
sudo cp "$TEMP_FILE" "$HOSTS_FILE"

echo "Updated $HOSTS_FILE for the Mac server reverse proxy."
