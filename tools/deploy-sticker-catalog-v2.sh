#!/usr/bin/env bash
set -euo pipefail

TARGET=root@103.233.254.147
KEY=/root/.ssh/chris_cloud
SOURCE=/opt/chris/app/public/emoji
DEST=/opt/chris/app/public/emoji
SSH_OPTS=(-i "$KEY" -o BatchMode=yes -o StrictHostKeyChecking=no)
WORKERS="${STICKER_SYNC_WORKERS:-2}"
LIST_PREFIX=/tmp/sticker-sync-list

sync_directory() {
  local directory="$1"
  rm -f "${LIST_PREFIX}"-*
  find "$SOURCE/$directory" -maxdepth 1 -type f -printf '%f\n' |
    sort |
    awk -v workers="$WORKERS" -v prefix="$LIST_PREFIX" \
      '{ print > (prefix "-" (NR % workers)) }'

  local pids=()
  local list
  for list in "${LIST_PREFIX}"-*; do
    [ -s "$list" ] || continue
    rsync -a --files-from="$list" -e "ssh ${SSH_OPTS[*]}" \
      "$SOURCE/$directory/" "$TARGET:$DEST/$directory/" &
    pids+=("$!")
  done
  [ "${#pids[@]}" -gt 0 ]

  local failed=0
  local pid
  for pid in "${pids[@]}"; do
    wait "$pid" || failed=1
  done
  [ "$failed" -eq 0 ]
}

for directory in \
  covers \
  doro-daily \
  gif-motion-all \
  mygo-daily \
  mygo-update-01 \
  yuanshen-stills
do
  echo "sync $directory"
  sync_directory "$directory"
done

scp "${SSH_OPTS[@]}" \
  "$SOURCE/packs-v2.json" \
  "$TARGET:$DEST/packs-v2.json.tmp"
ssh "${SSH_OPTS[@]}" "$TARGET" \
  "mv '$DEST/packs-v2.json.tmp' '$DEST/packs-v2.json'"

ssh "${SSH_OPTS[@]}" "$TARGET" \
  "sha256sum '$DEST/packs-v2.json'"
