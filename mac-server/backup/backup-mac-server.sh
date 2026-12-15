#!/usr/bin/env bash
set -euo pipefail
umask 077

localrc="$HOME/.localrc"
if [[ ! -r "$localrc" ]]; then
  echo "Cannot read Restic credentials: $localrc" >&2
  exit 1
fi
# shellcheck source=/dev/null
source "$localrc"
if [[ -z "${RESTIC_PASSWORD:-}" ]]; then
  echo "RESTIC_PASSWORD is empty after sourcing $localrc" >&2
  exit 1
fi
if [[ -z "${RESTIC_REPOSITORY:-}" ]]; then
  echo "RESTIC_REPOSITORY is empty after sourcing $localrc" >&2
  exit 1
fi

server_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$server_dir/immich-app"

# Use the same resolved storage paths as Compose, including absolute paths in .env.
config="$(docker compose config --format json)"
media="$(jq -er '.services["immich-server"].volumes[] | select(.type == "bind" and .target == "/data").source' <<<"$config")"
database="$(jq -er '.services.database.volumes[] | select(.type == "bind" and .target == "/var/lib/postgresql/data").source' <<<"$config")"
media="$(cd -- "$media" && pwd -P)"
database="$(cd -- "$database" && pwd -P)"

dump_dir="$PWD/.restic"
mkdir -p "$dump_dir"
lock="$dump_dir/lock"
if ! mkdir "$lock"; then
  echo "Cannot acquire the backup lock: $lock" >&2
  exit 1
fi
trap 'rm -f -- "$lock/immich.sql.gz"; rmdir -- "$lock"' EXIT
docker compose exec -T database sh -c \
  'exec pg_dump --clean --if-exists --username "$POSTGRES_USER" --dbname "$POSTGRES_DB"' \
  | gzip -c > "$lock/immich.sql.gz"
mv -f -- "$lock/immich.sql.gz" "$dump_dir/immich.sql.gz"

gogs_backup_dir="$server_dir/gogs/data/.restic"
mkdir -p "$gogs_backup_dir"
rm -f -- "$gogs_backup_dir/gogs-backup.zip"
docker compose -f "$server_dir/gogs/docker-compose.yml" exec -T --user git gogs \
  /app/gogs/gogs backup \
  --config /data/gogs/conf/app.ini \
  --target /data/.restic \
  --archive-name gogs-backup.zip
test -s "$gogs_backup_dir/gogs-backup.zip"

sources=("$server_dir")
case "$media" in "$server_dir"|"$server_dir/"*) ;; *) sources+=("$media") ;; esac

# Restic treats exclusion arguments as glob patterns, even when shell-quoted.
literal_pattern() {
  local path="${1//\\/\\\\}"
  path="${path//\*/\\*}"
  path="${path//\?/\\?}"
  printf '%s' "${path//\[/\\[}"
}

status=0
repository="$RESTIC_REPOSITORY"
restic -r "$repository" backup "${sources[@]}" \
  --exclude "$(literal_pattern "$lock")" --exclude "$(literal_pattern "$database")" \
  --exclude "$(literal_pattern "$media/encoded-video")" --exclude "$(literal_pattern "$media/thumbs")" || status=$?
if (( status != 0 )); then
  exit "$status"
fi

restic -r "$repository" forget \
  --keep-daily 7 \
  --keep-weekly 4 \
  --keep-monthly 6 \
  --prune
exit "$status"
