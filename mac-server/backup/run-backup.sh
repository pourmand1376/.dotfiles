#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
log_dir="$script_dir/logs"
mkdir -p "$log_dir"
log_file="$log_dir/backup.log"

if ! "$script_dir/backup-mac-server.sh" >>"$log_file" 2>&1; then
  /usr/bin/osascript -e 'display notification "The Mac server backup failed. Check mac-server/backup/logs/backup.log." with title "Mac server backup"' || true
  exit 1
fi

/usr/bin/osascript -e 'display notification "The Mac server backup completed." with title "Mac server backup"' || true
