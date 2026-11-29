#!/usr/bin/env bash
set -u

status=0
for repository in "$HOME/Backups/restic-repo" /Volumes/09130027522/Backup/restic-backup; do
  restic -r "$repository" backup /Users/smbuser/SharedSMB/ || status=$?
done
exit "$status"
