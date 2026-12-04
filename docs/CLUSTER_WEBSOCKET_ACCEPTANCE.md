# Four-Cell WebSocket Acceptance

Round 3 combines real WebSocket traffic with dynamic cell membership.

## Automated Gate

The iOS workflow runs a real four-process, 1,000-connection smoke:

```sh
node server/tools/chat-capacity-load.js \
  --servers=4 \
  --stages=1000 \
  --rounds=2 \
  --batch=250 \
  --reconnect=0.1 \
  --p99-budget-ms=3000
```

The process membership test also opens real WebSocket users on two cells,
force-kills one cell, restarts it with the same instance ID and a higher epoch,
then verifies that remote presence converges to the replacement port.

## Round 3 Results

Four cells, 8,000 WebSocket connections, three message rounds plus reconnect:

- 32,000/32,000 messages delivered
- 800 connections intentionally reconnected
- P99 82ms
- no missing deliveries
- server memory approximately 173MB

Strict no-reconnect audit:

- 8,000 connections
- 32,000/32,000 messages delivered
- P99 81ms
- missing 0
- duplicate 0
- ordering violations 0
- inconsistent connections 0
- stored-history missing/duplicate/order failures all 0
- server memory approximately 174MB

## Remaining Platform Gates

These are isolated local processes, not two physical production hosts. Round 3
does not replace:

- physical network partition and packet-loss testing
- 30–60 minute four-cell WebSocket soak
- 100,000 long-connection acceptance
- live scale-out/scale-in with a large connected population
- production observability, alerting and rollback drills

Round 4 keepalive and two-minute soak results are tracked in
`docs/PLATFORM_LONG_CONNECTION_SOAK.md`.
