# Home server backups

Run `backup-mac-server.sh` and `backup-sharedSMB.sh` on the server. Both use the external Restic repository configured by `RESTIC_REPOSITORY` in `~/.localrc` and return nonzero if the backup fails.

`backup-mac-server.sh` sources `~/.localrc` for `RESTIC_PASSWORD` and needs Docker Compose, `jq`, `gzip`, and Restic. Keep the Immich database container running. The script makes fresh logical backups of Gogs and Immich before copying media, uses the storage paths from Compose, and skips the raw PostgreSQL directory and generated thumbnails and videos. For a consistent point-in-time backup, stop the `immich-server` service (leave `database` running) for the duration of the backup, then start it again.

After a successful backup, Restic retains 7 daily, 4 weekly, and 6 monthly snapshots, then prunes unreferenced data.

The launchd job in `com.pourmand1376.mac-server-backup.plist` runs `run-backup.sh` every Sunday at 02:00 and shows a macOS notification on success or failure. Install it with:

```bash
mkdir -p ~/Library/LaunchAgents
ln -sf ~/gitfolder/.dotfiles/mac-server/backup/com.pourmand1376.mac-server-backup.plist \
  ~/Library/LaunchAgents/com.pourmand1376.mac-server-backup.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.pourmand1376.mac-server-backup.plist
```

To verify recovery, use `restic -r <repository> snapshots` and restore a server snapshot to a scratch directory with `restic -r <repository> restore <snapshot-id> --target <scratch-directory>`. Check for `immich-app/.restic/immich.sql.gz` and the restored media, then follow the [Immich restore guide](https://docs.immich.app/administration/backup-and-restore/) in a separate test instance.

If a terminated backup leaves a lock at `immich-app/.restic/lock`, confirm no backup is running before moving that directory aside and retrying.
