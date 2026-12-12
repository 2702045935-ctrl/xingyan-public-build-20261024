# Dual-Cell Network Capacity

The two physical dual-cell hosts must use the same long-connection network
settings. A capacity run on 2026-12-12 showed that the weaker host delivered a
50,000-recipient broadcast with P99 around 21.8 seconds at its original
settings, then around 844 milliseconds after applying the queue and socket
buffer settings already used by the stronger host.

## Kernel Settings

Install `deploy/dual-cell/99-xingyan-network.conf` as
`/etc/sysctl.d/99-xingyan-network.conf` on both hosts:

```text
net.core.somaxconn = 16384
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.tcp_fin_timeout = 15
```

Apply without rebooting:

```sh
sysctl --system
```

Existing sockets keep their old kernel settings. New services and test
listeners receive the updated limits.

## Shard Environment

Both `a.env` and `b.env` set:

```text
LISTEN_BACKLOG=8192
WS_MAX_PER_ACCOUNT=20000
WS_NEW_PER_SEC_ACCOUNT=5000
WS_MAX_PER_DEVICE=20
WS_NEW_PER_SEC_DEVICE=10
```

The environment-file change requires a rolling restart of the seven shard
services on each host. Restart one shard at a time and require its local
`/api/health` gate before continuing.

## Rollout Order

1. Apply kernel settings on both hosts.
2. Run the isolated 50,000 and 100,000 broadcast gates.
3. Roll a replica-only shard first.
4. Roll owner shards one at a time.
5. Run the 100,000-connection and broadcast soak.
