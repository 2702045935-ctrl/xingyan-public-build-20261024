# Platform 100,000 WebSocket Connections

Round 6 completed a four-cell, stepped long-connection capacity gate.

## Configuration

- four isolated server processes
- 8 loopback source addresses with dynamic source ports
- stages: 25,000, 50,000, 100,000 connections
- one cross-cell broadcast per stage plus a final strict broadcast
- no intentional reconnect during the capacity run

## Results

| Stage | Deliveries | P99 | Missing | Duplicates | Ordering | Memory |
|---|---:|---:|---:|---:|---:|---:|
| 25,000 | 50,000/50,000 | 269ms | 0 | 0 | 0 | 427MB |
| 50,000 | 100,000/100,000 | 543ms | 0 | 0 | 0 | 481MB |
| 100,000 | 200,000/200,000 | 3,393ms | 0 | 0 | 0 | 559MB |

The second broadcast at the 100,000-connection stage delivered
100,000/100,000 with P99 982ms. The first broadcast immediately after reaching
100,000 connections had P99 3,393ms, retained here as warm-up behavior.

Strict per-connection and stored-history audits passed at every stage:

- missing: 0
- duplicates: 0
- ordering violations: 0
- extra deliveries: 0
- inconsistent connections: 0

## Client Constraint Found

The first attempt using one unique loopback address per connection hit Windows
client-side `bind ENOBUFS` at 16,000 connections. The server did not fail.
Retrying with the previously verified eight loopback sources and dynamic source
ports completed all stages.

## Scope

This proves connection capacity and directional delivery at 100,000 online
connections. It does not prove:

- 100,000 connections held for 30–60 minutes
- physical packet loss or network partitions
- cross-host gateway cutover
- production alerting, rollback and operator drills
