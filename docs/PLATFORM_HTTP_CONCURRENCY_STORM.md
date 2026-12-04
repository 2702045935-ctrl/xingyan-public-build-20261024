# Platform HTTP Concurrency Storm

This gate tests concurrency without creating a large pool of long-lived
WebSocket clients.

## Load

- 10,000 message writes at concurrency 1,000
- 2,000 Moment publishes at concurrency 500
- 2,000 registrations at concurrency 500
- no persistent client sockets

## Result

| Workload | Requests | Concurrency | QPS | P99 | Success |
|---|---:|---:|---:|---:|---:|
| Message writes | 10,000 | 1,000 | 460.5 | 2,397.4ms | 10,000/10,000 |
| Moments | 2,000 | 500 | 1,455.9 | 399.6ms | 2,000/2,000 |
| Registration | 2,000 | 500 | 197.4 | 2,850.4ms | 2,000/2,000 |

All returned unique IDs, all message rows were present in the reliability
store, and process RSS was approximately 361MB. This test runs with the
resource breaker disabled to measure the unprotected concurrency boundary.
