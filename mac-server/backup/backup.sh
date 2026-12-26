#!/usr/bin/env bash
# Backs up the whole home server (Immich, Gogs, server files, SharedSMB) with Restic.
set -euo pipefail
umask 077

smb_dir="/Users/smbuser/SharedSMB"

# Interactive runs get restic's live progress bar; scheduled runs log a progress line per minute and notify.
interactive=0
[[ -t 1 ]] && interactive=1
(( interactive )) || export RESTIC_PROGRESS_FPS=0.0167

lock=""
cleanup() {
  local rc=$?
  if [[ -n "$lock" ]]; then
    rm -f -- "$lock/immich.sql.gz"
    rmdir -- "$lock" || true
  fi
  if (( ! interactive )); then
    local msg="completed"
    (( rc == 0 )) || msg="FAILED, see mac-server/backup/logs/backup.log"
    /usr/bin/osascript -e "display notification \"Mac server backup $msg\" with title \"Mac server backup\"" || true
  fi
}
trap cleanup EXIT

step() { printf '\n==> %s\n' "$*"; }

localrc="$HOME/.localrc"
if [[ ! -r "$localrc" ]]; then
  echo "Cannot read Restic credentials: $localrc" >&2
  exit 1
fi
# shellcheck source=/dev/null
source "$localrc"
: "${RESTIC_PASSWORD:?RESTIC_PASSWORD is empty after sourcing $localrc}"
: "${RESTIC_REPOSITORY:?RESTIC_REPOSITORY is empty after sourcing $localrc}"

step "Checking Restic repository: $RESTIC_REPOSITORY"
restic cat config >/dev/null

server_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$server_dir/immich-app"

# Use the same resolved storage paths as Compose, including absolute paths in .env.
config="$(docker compose config --format json)"
media="$(jq -er '.services["immich-server"].volumes[] | select(.type == "bind" and .target == "/data").source' <<<"$config")"
database="$(jq -er '.services.database.volumes[] | select(.type == "bind" and .target == "/var/lib/postgresql/data").source' <<<"$config")"
media="$(cd -- "$media" && pwd -P)"
database="$(cd -- "$database" && pwd -P)"

step "Dumping Immich database"
dump_dir="$PWD/.restic"
mkdir -p "$dump_dir"
if ! mkdir "$dump_dir/lock"; then
  echo "Cannot acquire the backup lock: $dump_dir/lock" >&2
  exit 1
fi
lock="$dump_dir/lock"
docker compose exec -T database sh -c \
  'exec pg_dump --clean --if-exists --username "$POSTGRES_USER" --dbname "$POSTGRES_DB"' \
  | gzip -c > "$lock/immich.sql.gz"
mv -f -- "$lock/immich.sql.gz" "$dump_dir/immich.sql.gz"

step "Dumping Gogs"
gogs_backup_dir="$server_dir/gogs/data/.restic"
mkdir -p "$gogs_backup_dir"
rm -f -- "$gogs_backup_dir/gogs-backup.zip"
docker compose -f "$server_dir/gogs/docker-compose.yml" exec -T --user git gogs \
  /app/gogs/gogs backup \
  --config /data/gogs/conf/app.ini \
  --target /data/.restic \
  --archive-name gogs-backup.zip
test -s "$gogs_backup_dir/gogs-backup.zip"

sources=("$server_dir" "$smb_dir")
case "$media" in "$server_dir"|"$server_dir/"*) ;; *) sources+=("$media") ;; esac

# Restic treats exclusion arguments as glob patterns, even when shell-quoted.
literal_pattern() {
  local path="${1//\\/\\\\}"
  path="${path//\*/\\*}"
  path="${path//\?/\\?}"
  printf '%s' "${path//\[/\\[}"
}

step "Running Restic backup"
restic backup "${sources[@]}" \
  --exclude "$(literal_pattern "$lock")" --exclude "$(literal_pattern "$database")" \
  --exclude "$(literal_pattern "$media/encoded-video")" --exclude "$(literal_pattern "$media/thumbs")"

step "Pruning old snapshots (7 daily, 4 weekly, 6 monthly)"
restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune

step "Backup finished"
