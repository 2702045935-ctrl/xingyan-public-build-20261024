# Billion-Scale Topology

The planner in `server/lib/billion-topology-plan.js` converts a DAU target
into a verifiable region/cell/gateway topology. It is intentionally separate
from the chat and moment business code.

## Planning assumptions

- Peak concurrent users: 12% of DAU
- Capacity headroom: 1.5x
- Real online users per cell: 20,000
- Connections per stateless gateway: 60,000
- Regions: cn-east, cn-south, cn-north
- Availability zones per region: 3
- Logical message shards: 128
- Replicas per shard: 3, in independent regions
- One complete region must be expendable at peak concurrency

These are capacity planning assumptions, not measured production guarantees.
They must be replaced with observed per-cell data before procurement.

## Current plan

| DAU | Peak online | Required with headroom | Cells | Gateways |
| ---: | ---: | ---: | ---: | ---: |
| 1M | 120,000 | 180,000 | 9 | 3 |
| 10M | 1,200,000 | 1,800,000 | 90 | 30 |
| 100M | 12,000,000 | 18,000,000 | 900 | 300 |
| 1B | 120,000,000 | 180,000,000 | 9,000 | 3,000 |

Every shard receives three replicas in independent regions. A region loss
leaves enough capacity for peak concurrency, but not necessarily the full
1.5x procurement headroom.

At 100M DAU the gateway plan has a nominal 18M WebSocket capacity. Losing one
complete region leaves 12M connection slots, enough for peak concurrency but
without spare gateway headroom.

## Hard boundaries

- Gateways are stateless and do not own chat history.
- Presence is cell-local and is not globally replicated.
- Message ordering is per-chat, never global.
- Cross-region synchronous calls are forbidden on the send hot path.
- Payments use a separate strong-consistency domain and ledger.
- Images, video, and files upload directly to object storage and are served
  through CDN; chat cells do not relay media bytes.
- Moments use hybrid fanout rather than writing every post into millions of
  offline inboxes.
- Clients cache recent messages locally and roam older immutable segments.

## Elastic expansion

The same plan exposes an elastic controller decision:

- Scale-out target keeps average cell occupancy at or below 65%.
- Scale-out is triggered above 75% utilization.
- Scale-in is allowed only below 35% and never below the topology baseline.
- Cell additions are made symmetrically across the three regions.
- A P99 above 1 second or memory above 82% adds an additional 10% headroom.
- Scale jobs use a 10-minute cooldown and require healthy replicas before
  rerouting users.

## Commands

```powershell
node server/tools/billion-topology-plan.js --dau=100000000
node server/test/billion-topology-plan.test.js
```

The planner output is a deployment proposal. It is not an instruction to start
thousands of local processes, and it does not replace distributed load tests,
database benchmarks, object-storage tests, or multi-region failover drills.
