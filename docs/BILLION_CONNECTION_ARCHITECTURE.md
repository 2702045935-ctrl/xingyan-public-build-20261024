# Billion Connection Architecture

This document describes the architecture required for 100 million concurrent
WebSocket connections. It does not claim that a single process or a single
machine has reached that load.

## Target topology

The default 100-million-connection plan uses:

- 1,500 stateless gateways at 100,000 connections each.
- 600 cells at 250,000 online sessions each.
- 128 logical data shards with three replicas in independent regions.
- Three regions and three availability zones.
- 1.5x peak headroom, with enough remaining capacity after one region loss.

The plan is generated and checked by
`server/lib/billion-topology-plan.js`.

## Connection lifecycle

1. The load balancer assigns a connection to a healthy gateway.
2. The gateway authenticates the token and creates a connection ID.
3. The connection directory stores:
   - user ID;
   - device ID;
   - gateway ID and region;
   - shard ID;
   - expiry time;
   - monotonically increasing epoch.
4. Heartbeats extend the TTL and increment the epoch.
5. Unregister only succeeds with the current epoch. A stale gateway cannot
   remove a newer connection.
6. Expired records are swept periodically, not on every registration.

`server/lib/connection-directory.js` owns this contract. Production must replace
the local adapter with a sharded, replicated directory implementation.

## Gateway placement

`server/lib/consistent-gateway-router.js` provides stable user-to-gateway
assignment with consistent hashing:

- Adding one gateway moves less than one percent of users in the contract test.
- Replica selection supports multiple gateways per user.
- Gateway drain can remove a node without reshuffling the full user space.

## Message delivery

The gateway does not read group membership from `chats.json`.

1. The chat owner commits the message and sequence.
2. The owner emits one durable event.
3. The event bus routes the event to gateways that currently hold online
   recipients.
4. Each gateway writes the event once to each local socket.
5. Message and client IDs deduplicate retries.

Groups larger than the inline preview limit use
`GroupMembershipDatabase`; only the active group membership is materialized.

## Backpressure

- Each socket has a bounded outbound buffer.
- A socket above the configured high-water mark is disconnected instead of
  growing the gateway heap without limit.
- Large-group writes are batched and yield between batches.
- New handshakes, messages, events, and connection registrations have independent
  rate limits.

## Required production adapters

The following services must be deployed outside the application process:

- distributed connection directory;
- durable message bus;
- presence directory;
- group membership database;
- object storage and CDN;
- metrics, tracing and SLO alerting.

The repository contains contracts and local adapters for development. Production
verification requires separate gateway machines and load generators.

## Acceptance ladder

| Stage | Connections | Minimum topology |
| --- | ---: | --- |
| Gateway baseline | 100,000 | 2 gateways |
| Regional pilot | 1,000,000 | 10 gateways |
| Multi-region | 10,000,000 | 100 gateways |
| Billion-connection plan | 100,000,000 | 1,500 gateways, 600 cells |

Each stage must pass:

- 30-minute steady state;
- 20% reconnect storm;
- one gateway restart without a reconnect avalanche;
- p99 message delivery below the stage budget;
- bounded heap and no stale-owner resurrection;
- zero duplicate or out-of-order messages after retry.
