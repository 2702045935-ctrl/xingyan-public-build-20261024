# Platform Long-Connection Soak

Round 4 fixed server-side WebSocket keepalive and exercised live scale-out.

## Failure Found

The first two-minute soak kept 8,000 connections alive for about 63 seconds,
then every connection closed near the existing 90-second idle timeout. The
load client could answer ping frames but the server never initiated a ping.

The server now sends empty WebSocket ping frames in bounded batches every 30
seconds. Standard clients automatically answer with pong frames, refreshing
the socket idle timer without application traffic.

The regression test sets a 1.2-second idle timeout and 400ms ping interval,
waits beyond the timeout, and verifies the connection remains open.

## Successful Soak

- Four server processes
- 8,000 WebSocket connections
- 121 seconds continuous idle-soak duration with periodic server pings
- minimum active connections: 8,000
- maximum closed connections: 0
- maximum process memory observed: 170MB

## Reconnect Storm

After the soak, 20% of connections were intentionally closed and reopened:

- 1,600 reconnected connections
- 24,000/24,000 message deliveries
- delivery rate: 1
- P99: 77ms
- server memory after reconnect: 138MB

## Live Scale-Out

The etcd process test now starts Cell A first and attaches a real WebSocket
user before Cell B exists. Cell B is then added, receives a real WebSocket user,
is force-killed, and restarted with the same instance ID and a higher epoch.
The test verifies presence, routing target, port, and online count at each step.

## Remaining Gates

This is a two-minute isolated run. It does not replace a 30–60 minute
production-like soak, physical packet loss/partition tests, or the 100,000
long-connection gate.

The ten-minute follow-up and WebSocket observability contract are documented in
`docs/PLATFORM_TEN_MINUTE_SOAK.md`.
