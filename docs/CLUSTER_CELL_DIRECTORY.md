# Cluster Cell Directory

The cluster cell directory replaces fixed peer-port discovery for presence,
chat relaying, large-group broadcast, and moment fanout.

## Contract

- Every runtime publishes one membership lease:
  `cellId + shardId -> instanceId, host, relayPort, runtimeBasePort, epoch`.
- Membership is renewed through compare-and-swap. A lost or expired instance
  cannot renew, unregister, publish presence for, or overwrite the replacement.
- `epoch` is monotonic per `cellId + shardId`. A replacement always receives a
  higher epoch.
- Expired members are removed from relay targets. Their presence state and
  queued relay entries are deleted at the same time.
- The local connection directory remains the shard-local fast path. The
  versioned presence snapshots form the delivery view across registered cells.

## Configuration

Static mode remains the development fallback. Production enables etcd:

```sh
CLUSTER_CELL_REGISTRY=etcd
CLUSTER_ETCD_URL=https://etcd.internal:2379
CLUSTER_CELL_ID=cell-a
CLUSTER_SHARD_ID=0
CLUSTER_RUNTIME_BASE_PORT=7080
CLUSTER_RELAY_HOST=10.0.0.10
CLUSTER_OWNED_SHARDS=0,1,2,3
CLUSTER_CELL_TTL_MS=15000
CLUSTER_CELL_HEARTBEAT_MS=5000
CLUSTER_CELL_REFRESH_MS=2000
```

`run-dual-cell-shard.sh` enables this mode automatically when
`DUAL_CELL_ETCD_URL` is present.

## Verification

Run the registry and adjacent contracts:

```sh
node server/test/cluster-cell-registry.test.js
node server/test/cluster-cell-relay.test.js
node server/test/cluster-cell-etcd-process.test.js
node server/test/server-cluster-smoke.js
node server/test/sharded-connection-directory.test.js
node server/test/etcd-lease.test.js
node server/test/dual-cell-lease-agent.test.js
node server/test/consistent-gateway-router.test.js
```

The directory tests cover memory and etcd registration, 2/4-member discovery,
lease expiry, stale-instance rejection, ownership lookup, re-registration after
lease loss, automatic delivery to a newly joined cell, and removal of an expired
relay target.
The process test starts a temporary etcd-compatible directory and two actual
server processes, verifies both see the same membership table, force-kills one
cell, and confirms the remaining cell removes it after lease expiry.

Presence routing invariants and the four-cell routing soak are documented in
`docs/CLUSTER_PRESENCE_DIRECTORY.md`.
