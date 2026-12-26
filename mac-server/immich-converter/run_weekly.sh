#!/usr/bin/env bash
set -euo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
compose_file="$script_dir/compose.yaml"
converter_url="${CONVERTER_URL:-http://127.0.0.1:8000}"
immich_api_base="${IMMICH_API_BASE:-http://immich-server:2283/api}"
dry_run="${DRY_RUN:-false}"
poll_seconds="${POLL_SECONDS:-30}"
users="${USERS:-amir sedighe}"

mkdir -p "$script_dir/data" "$script_dir/logs"
docker compose -f "$compose_file" up -d converter

wait_for_run() {
  local run_id="$1"
  local status

  while :; do
    status="$(curl -fsS "$converter_url/api/runs/$run_id" | jq -er '.status')"
    case "$status" in
      completed)
        check_run_failures "$run_id"
        printf 'Run %s completed.\n' "$run_id"
        return 0
        ;;
      failed|cancelled)
        printf 'Run %s ended with status: %s\n' "$run_id" "$status" >&2
        return 1
        ;;
      queued|running)
        printf 'Run %s: %s\n' "$run_id" "$status"
        sleep "$poll_seconds"
        ;;
      *)
        printf 'Run %s returned unknown status: %s\n' "$run_id" "$status" >&2
        return 1
        ;;
    esac
  done
}

check_run_failures() {
  local run_id="$1"
  local offset=0
  local total
  local response
  local failures
  local failed=0

  while :; do
    response="$(curl -fsS "$converter_url/api/runs/$run_id/assets?limit=1000&offset=$offset")"
    total="$(jq -er '.total' <<<"$response")"
    failures="$(jq -r '.items[] | select(.status | startswith("failed")) | "\(.status): \(.filename): \(.error // "unknown error")"' <<<"$response")"
    if [ -n "$failures" ]; then
      printf '%s\n' "$failures" >&2
      failed=1
    fi
    offset=$((offset + 1000))
    [ "$offset" -ge "$total" ] && break
  done

  if [ "$failed" -eq 1 ]; then
    printf 'Run %s completed with failed assets.\n' "$run_id" >&2
    return 1
  fi
}

for user in $users; do
  env_file="$script_dir/.env.$user"
  [ -f "$env_file" ] || continue

  unset IMMICH_API_KEY
  # These files are local, ignored configuration files owned by the account.
  # shellcheck disable=SC1090
  source "$env_file"
  : "${IMMICH_API_KEY:?IMMICH_API_KEY is missing in $env_file}"

  settings_file="$(mktemp "$script_dir/data/settings.XXXXXX.json")"
  run_file="$(mktemp "$script_dir/data/run.XXXXXX.json")"
  trap 'rm -f -- "$settings_file" "$run_file"' EXIT

  jq -n \
    --arg base "$immich_api_base" \
    --arg key "$IMMICH_API_KEY" \
    --argjson dry_run "$dry_run" \
    '{
      immich_api_base: $base,
      immich_api_key: $key,
      asset_types: "VIDEO",
      include_archived: false,
      include_deleted: false,
      video_target_codec: "av1",
      video_crf: 36,
      video_preset: 4,
      video_max_dimension: 1080,
      video_audio_bitrate: "64k",
      video_crf_retry: 40,
      enable_retry: true,
      accept_retry_output: false,
      allow_larger: false,
      concurrency: 1
    }' >"$settings_file"

  curl -fsS -X PUT \
    -H 'Content-Type: application/json' \
    --data-binary "@$settings_file" \
    "$converter_url/api/settings" >/dev/null

  jq -n --argjson dry_run "$dry_run" '{
    dry_run: $dry_run,
    asset_types: "VIDEO",
    concurrency: 1
  }' >"$run_file"

  run_id="$(
    curl -fsS -X POST \
      -H 'Content-Type: application/json' \
      --data-binary "@$run_file" \
      "$converter_url/api/runs" |
      jq -er '.id'
  )"
  printf '%s: started run %s (dry_run=%s)\n' "$(basename "$env_file")" "$run_id" "$dry_run"
  wait_for_run "$run_id"

  rm -f -- "$settings_file" "$run_file"
  trap - EXIT
done
