#!/usr/bin/env bash
set -uo pipefail

PEER=root@43.242.194.89
STAGE=/opt/xingyan-dual-cell/physical-r1/stage/shards
KEY=/root/.ssh/xingyan-cluster
RUN_DIR=/run/xingyan-dual-cell-file-sync
CHECKSUM_MARKER="$RUN_DIR/checksum"
OK_MARKER="$RUN_DIR/ok"
STATUS_FILE="$RUN_DIR/status.json"
BACKOFF_FILE="$RUN_DIR/failure-backoff"
SSH_CONNECT_TIMEOUT="${SYNC_SSH_CONNECT_TIMEOUT:-8}"
SSH_ALIVE_INTERVAL="${SYNC_SSH_ALIVE_INTERVAL:-10}"
SSH_ALIVE_COUNT_MAX="${SYNC_SSH_ALIVE_COUNT_MAX:-3}"
RSYNC_TIMEOUT_SECONDS="${SYNC_RSYNC_TIMEOUT_SECONDS:-300}"
BACKOFF_BASE_SECONDS="${SYNC_BACKOFF_BASE_SECONDS:-5}"
BACKOFF_MAX_SECONDS="${SYNC_BACKOFF_MAX_SECONDS:-120}"

positive_int() {
  local value="${1:-}"
  local fallback="$2"
  case "$value" in
    ''|*[!0-9]*) printf '%s\n' "$fallback" ;;
    *)
      if [ "$value" -gt 0 ]; then
        printf '%s\n' "$value"
      else
        printf '%s\n' "$fallback"
      fi
      ;;
  esac
}

SSH_CONNECT_TIMEOUT="$(positive_int "$SSH_CONNECT_TIMEOUT" 8)"
SSH_ALIVE_INTERVAL="$(positive_int "$SSH_ALIVE_INTERVAL" 10)"
SSH_ALIVE_COUNT_MAX="$(positive_int "$SSH_ALIVE_COUNT_MAX" 3)"
RSYNC_TIMEOUT_SECONDS="$(positive_int "$RSYNC_TIMEOUT_SECONDS" 300)"
BACKOFF_BASE_SECONDS="$(positive_int "$BACKOFF_BASE_SECONDS" 5)"
BACKOFF_MAX_SECONDS="$(positive_int "$BACKOFF_MAX_SECONDS" 120)"
if [ "$BACKOFF_MAX_SECONDS" -lt "$BACKOFF_BASE_SECONDS" ]; then
  BACKOFF_MAX_SECONDS="$BACKOFF_BASE_SECONDS"
fi
ssh_opts=(
  -i "$KEY"
  -o BatchMode=yes
  -o StrictHostKeyChecking=accept-new
  -o ConnectTimeout="$SSH_CONNECT_TIMEOUT"
  -o ConnectionAttempts=1
  -o ServerAliveInterval="$SSH_ALIVE_INTERVAL"
  -o ServerAliveCountMax="$SSH_ALIVE_COUNT_MAX"
)

next_retry_delay() {
  local previous=0
  if [ -f "$BACKOFF_FILE" ]; then
    previous="$(cat "$BACKOFF_FILE" 2>/dev/null || true)"
    case "$previous" in
      ''|*[!0-9]*) previous=0 ;;
    esac
  fi
  if [ "$previous" -lt "$BACKOFF_BASE_SECONDS" ]; then
    printf '%s\n' "$BACKOFF_BASE_SECONDS"
  else
    local next=$((previous * 2))
    if [ "$next" -gt "$BACKOFF_MAX_SECONDS" ]; then
      next="$BACKOFF_MAX_SECONDS"
    fi
    printf '%s\n' "$next"
  fi
}

mkdir -p "$RUN_DIR"
rm -f "$OK_MARKER"
started_at="$(date -Is)"
printf '{"updatedAt":"%s","ok":false,"state":"running","failedShards":[]}\n' "$started_at" > "$STATUS_FILE.tmp"
mv "$STATUS_FILE.tmp" "$STATUS_FILE"

# rsync's default only compares size and mtime. Provisioning can give two
# different files the same timestamp, so run a deeper check at startup and at
# most once per hour. metrics-history is high-frequency telemetry; synchronizing
# it directly races with its writer and used to abort the whole replication loop.
checksum_args=()
if [ ! -f "$CHECKSUM_MARKER" ] || [ -n "$(find "$CHECKSUM_MARKER" -mmin +60 -print -quit)" ]; then
  checksum_args=(--checksum)
fi

failed_shards=()

sync_shard() {
  local shard="$1"
  local source="$2"
  local destination="$3"
  local marker="$RUN_DIR/shard-$shard.ok"
  rm -f "$marker"
  if timeout --signal=TERM --kill-after=10 "$RSYNC_TIMEOUT_SECONDS" \
      rsync -a "${checksum_args[@]}" --delete-delay \
        --exclude='*.tmp' --exclude='*.part' \
        --exclude='metrics-history.jsonl' \
        -e "ssh ${ssh_opts[*]}" \
        "$source" "$destination"; then
    date -Is > "$marker"
    return 0
  fi
  failed_shards+=("$shard")
  return 1
}

for shard in 0 1 2 3; do
  sync_shard "$shard" "$PEER:$STAGE/$shard/" "$STAGE/$shard/" || true
done
for shard in 4 5 6; do
  sync_shard "$shard" "$STAGE/$shard/" "$PEER:$STAGE/$shard/" || true
done

now="$(date -Is)"
if [ "${#failed_shards[@]}" -eq 0 ]; then
  rm -f "$BACKOFF_FILE"
  touch "$CHECKSUM_MARKER"
  printf '{"updatedAt":"%s","ok":true,"state":"ok","failedShards":[]}\n' "$now" > "$STATUS_FILE.tmp"
  mv "$STATUS_FILE.tmp" "$STATUS_FILE"
  touch "$OK_MARKER"
  exit 0
fi

failed_csv="$(IFS=,; echo "${failed_shards[*]}")"
retry_after="$(next_retry_delay)"
printf '%s\n' "$retry_after" > "$BACKOFF_FILE"
printf '{"updatedAt":"%s","ok":false,"state":"failed","failedShards":[%s],"retryAfterSeconds":%s}\n' "$now" "$failed_csv" "$retry_after" > "$STATUS_FILE.tmp"
mv "$STATUS_FILE.tmp" "$STATUS_FILE"
echo "dual-cell replication failed shards: $failed_csv; next retry in ${retry_after}s" >&2
# The outer service loops continuously. Sleeping here turns a dead peer from
# a 7-connection-per-second SSH storm into bounded exponential retries.
sleep "$retry_after"
exit 1
