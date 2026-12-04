# Cluster Presence Directory

The presence directory is the routing view used to choose which registered
cells receive a message or moment event for a user.

## Invariants

- A presence slot is identified by `cellId + shardId`.
- A slot replacement is identified by `instanceId`. When the instance changes,
  all online users and revision state from the previous instance are cleared
  before the replacement snapshot can publish new state.
- Events from an old instance are rejected even when the replacement uses the
  same host and relay port.
- Per-user revisions are monotonic inside an instance. Older events and older
  snapshots cannot roll state backward.
- A snapshot is considered fresh for 10 seconds. If any remote slot is not
  fresh, moment fanout uses a temporary all-remote fallback instead of treating
  users as offline.
- Removing a registry member immediately removes its routing target, online
  users, snapshot freshness, and queued presence updates.

## Verification

```sh
node server/test/cluster-presence-directory.test.js
node server/test/cluster-presence-soak.test.js
node server/test/cluster-cell-etcd-process.test.js
```

The process test starts two real servers with a shared relay secret and a
temporary etcd directory, force-kills one cell, restarts it with a new process
identity and port, and verifies that the remaining cell converges to the new
route.

The four-cell soak currently covers:

- 8,000 remote online users
- 80,000 versioned presence events
- 160,000 user-to-cell lookups
- 100 instance replacement cycles
- stale-instance event rejection on every cycle

Real four-process WebSocket acceptance and its remaining physical-network gates
are tracked in `docs/CLUSTER_WEBSOCKET_ACCEPTANCE.md`.

Reference local result on 2026-12-04:

```json
{
  "cells": 4,
  "onlineUsers": 8000,
  "eventsApplied": 80000,
  "routedLookups": 160000,
  "routedOnline": 120000,
  "churnCycles": 100,
  "elapsedMs": 43.01,
  "lookupMs": 24.57,
  "pass": true
}
```
