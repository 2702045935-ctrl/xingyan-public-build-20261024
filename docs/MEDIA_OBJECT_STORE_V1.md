# Media Object Store V1

The media object store is the binary storage layer for images, video, audio and
files. It is independent of the message kernel and V4 message storage.

## Layout

```text
media-root/
  staging/                       incomplete uploads
  objects/<ab>/<cd>/<sha256>.luc atomic encrypted objects
  media-objects.sqlite3          object index and references
```

Each object is encrypted with AES-256-CTR. The plaintext SHA-256 identifies the
object, so equal content is stored once regardless of how many messages or
users reference it.

## Ingest transaction

1. Stream the source through SHA-256 and AES-256-CTR into `staging/`.
2. Enforce the configured maximum size while streaming.
3. `fsync` the completed file once.
4. Atomically rename it into the content-addressed object path on the same
   filesystem.
5. In one SQLite `BEGIN IMMEDIATE` transaction, create or reuse the object row
   and insert a unique reference.

The UI can complete as soon as the source is already local; hashing and sealing
run once at finalization rather than once per chunk.

## Crash recovery

- Staging files are never considered valid objects.
- An object written before its metadata transaction becomes an unreferenced
  orphan and is removed by garbage collection.
- A metadata row whose file is missing fails closed instead of returning a
  truncated image or video.
- Releasing a reference only decrements the reference count. Physical files are
  collected after an orphan grace period.

## Reads

Ranges are decrypted directly from the content object using the CTR block
offset. A video seek does not decrypt or read the complete file.

## Local benchmark

On the development Windows host, the local object path measured:

| Payload | Ingest | Range read |
|---:|---:|---:|
| 5 MB | about 18 ms | about 1 ms |
| 20 MB | about 57 ms | about 1 ms |
| 60 MB | about 131 ms | about 1 ms |

These numbers cover hashing, AES-CTR sealing, `fsync`, atomic installation and
the SQLite reference commit. They exclude public network transfer.

## Scope

This first layer is intentionally not wired into `/api/upload/raw` yet. Routing
will switch only after the object store passes duplicate-ingest, restart,
range-read, corruption, quota and garbage-collection gates.
