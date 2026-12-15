# Home server backups

Run `backup-mac-server.sh` and `backup-sharedSMB.sh` on the server. Both try both Restic repositories and return nonzero if either backup fails.

`backup-mac-server.sh` sources `~/.localrc` for `RESTIC_PASSWORD` and needs Docker Compose, `jq`, `gzip`, and Restic. Keep the Immich database container running. The script makes fresh logical backups of Gogs and Immich before copying media, uses the storage paths from Compose, and skips the raw PostgreSQL directory and generated thumbnails and videos. For a consistent point-in-time backup, stop the `immich-server` service (leave `database` running) for the duration of the backup, then start it again.

To verify recovery, use `restic -r <repository> snapshots` and restore a server snapshot to a scratch directory with `restic -r <repository> restore <snapshot-id> --target <scratch-directory>`. Check for `immich-app/.restic/immich.sql.gz` and the restored media, then follow the [Immich restore guide](https://docs.immich.app/administration/backup-and-restore/) in a separate test instance.

If a terminated backup leaves a lock at `immich-app/.restic/lock`, confirm no backup is running before moving that directory aside and retrying.
