# Platform Graceful Cell Drain

Round 7 adds a controlled drain path for deployment, scale-in and maintenance.

## Drain Contract

Authenticated internal endpoint:

```http
POST /__shard/drain
X-Shard-Relay: <cluster relay secret>
```

The endpoint immediately:

1. marks the process as draining;
2. rejects new WebSocket upgrades with `503` and `Retry-After`;
3. sends `server-drain` to connected clients with the retry delay;
4. unregisters from the cluster cell directory;
5. waits for the configured drain grace period;
6. sends WebSocket close code `1012` (service restart);
7. closes the process.

`CELL_DRAIN_GRACE_MS` controls the wait. Dynamic cells default to 5 seconds;
local single-process tests default to immediate close.

## Verification

- single-cell test receives `server-drain`, observes `data.draining=true`,
  closes the socket and confirms process exit;
- dynamic etcd test drains a Cell that has a real WebSocket user;
- the remaining Cell observes membership drop, presence target removal and
  online count drop before the drained process exits.

The test is part of the iOS chat regression gate:

```sh
node server/test/graceful-cell-drain.test.js
node server/test/cluster-cell-etcd-process.test.js
```
