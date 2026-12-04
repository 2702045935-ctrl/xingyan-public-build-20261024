# Message Storage V4

V4 keeps recent messages in the indexed reliability table and archives older
contiguous ranges into immutable, block-compressed segments.

## Runtime layout

- Hot tier: the latest `MESSAGE_V4_KEEP_MESSAGES` messages per chat.
- Cold tier: `archived_message_segments`, normally 512 messages per segment.
- Segment payload: canonical message JSON compressed with zstd level 6.
- Mutable state: recalls, deletes and card-state changes use
  `archived_message_overlays`; the immutable segment is not rewritten.
- Event sync: each segment stores its event-sequence range, so
  `/api/message-events` can still replay archived message-created events.
- History paging reads only the overlapping cold segments plus the hot table.

## Configuration

```text
MESSAGE_STORAGE_V2=1
MESSAGE_STORAGE_V4=1
MESSAGE_V4_KEEP_MESSAGES=5000
```

`server/run-dual-cell-shard.sh` enables V4 by default. V4 remains disabled for
ordinary local starts unless `MESSAGE_STORAGE_V4=1` is set.

## Migration and rollback

- Existing V2 rows remain readable.
- `message-storage-compact.js` converts legacy payloads and created events in
  bounded batches.
- `compactHotMessages()` archives only complete contiguous blocks.
- Dropping `MESSAGE_STORAGE_V4=1` stops new archival; archived data remains
  readable and writable through overlays.

## Acceptance

The V4 test covers contiguous sequence checks, historical forward/backward
paging, event replay, recall overlays, deletion tombstones and full chat
removal. The 100,000-message end-to-end soak must pass before the 400-million
prebuilt-segment scale run is accepted.
