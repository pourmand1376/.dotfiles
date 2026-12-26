# Home server backups

Run one script on the server:

```bash
bash ~/gitfolder/.dotfiles/mac-server/backup/backup.sh
```

It backs up the whole server into the external Restic repository configured by `RESTIC_REPOSITORY` in `~/.localrc` (with `RESTIC_PASSWORD`) and returns nonzero if anything fails. Run from a terminal it shows Restic's live progress bar. Run by launchd it logs a progress line per minute to `logs/backup.log` and shows a macOS notification on success or failure.

Steps:

1. Check that the Restic repository is reachable (fails early if the external drive isn't mounted).
2. Dump the Immich database to `immich-app/.restic/immich.sql.gz`.
3. Make a Gogs backup at `gogs/data/.restic/gogs-backup.zip`.
4. Back up the server directory, the Immich media, and `/Users/smbuser/SharedSMB` as one snapshot. The raw PostgreSQL directory and Immich thumbnails and encoded videos are skipped.
5. Keep 7 daily, 4 weekly, and 6 monthly snapshots, then prune unreferenced data.

It needs Docker Compose, `jq`, `gzip`, and Restic. Keep the Immich database container running. For a consistent point-in-time backup, stop the `immich-server` service (leave `database` running) for the duration of the backup, then start it again.

Gogs reads its settings from `gogs/data/gogs/conf/app.ini` (copied from `gogs/config/app.ini`); edit that file, not the one in `config/`.

The launchd job in `com.pourmand1376.mac-server-backup.plist` runs `backup.sh` every Sunday at 02:00. Install or reload it with:

```bash
mkdir -p ~/Library/LaunchAgents
ln -sf ~/gitfolder/.dotfiles/mac-server/backup/com.pourmand1376.mac-server-backup.plist \
  ~/Library/LaunchAgents/com.pourmand1376.mac-server-backup.plist
launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.pourmand1376.mac-server-backup.plist 2>/dev/null
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.pourmand1376.mac-server-backup.plist
```

To verify recovery, use `restic -r <repository> snapshots` and restore a server snapshot to a scratch directory with `restic -r <repository> restore <snapshot-id> --target <scratch-directory>`. Check for `immich-app/.restic/immich.sql.gz` and the restored media, then follow the [Immich restore guide](https://docs.immich.app/administration/backup-and-restore/) in a separate test instance.

If a terminated backup leaves a lock at `immich-app/.restic/lock`, confirm no backup is running before moving that directory aside and retrying.
