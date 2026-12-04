# Platform Ten-Minute WebSocket Soak

Round 5 adds WebSocket observability and a sustained cross-cell traffic soak.

## Observability

`/api/health` now reports:

- local WebSocket users and sockets
- ping interval and idle timeout
- ping runs and total ping writes
- last ping and last pong timestamps
- connections that answered the latest ping
- connections still awaiting pong
- connections with stale pong timestamps

The keepalive test verifies that a connection stays open past the configured
idle timeout and that ping/pong metrics are populated.

## Ten-Minute Soak

Configuration:

- four server processes
- 8,000 WebSocket connections
- 10 minutes hold time
- one cross-cell broadcast every 30 seconds

Results:

- duration: 601,117ms
- minimum active connections: 8,000
- maximum closed connections: 0
- 19 sustained broadcasts
- 152,000/152,000 message deliveries
- typical P99: 65–83ms
- highest P99 outlier: 213ms near minute 9
- memory samples: 103–129MB

The outlier is retained in the diagnostic report. It remained below the 3s
acceptance budget and had zero missing deliveries.

## Reconnect Storm

After the soak, 20% of connections were intentionally reconnected:

- 1,600 reconnects
- 16,000/16,000 deliveries
- P99: 64ms
- memory after reconnect: 130MB

## Remaining Gates

- physical packet loss and partition testing
- 100,000 long connections held for a production-length soak
- production alerts, dashboards, rollback and operator drills

The stepped 100,000-connection capacity gate is recorded in
`docs/PLATFORM_HUNDRED_THOUSAND_CONNECTIONS.md`.
