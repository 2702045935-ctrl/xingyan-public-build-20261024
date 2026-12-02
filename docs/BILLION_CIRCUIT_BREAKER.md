# Billion-Scale Circuit Breaker

`server/lib/billion-circuit-breaker.js` is the hierarchical breaker above the
existing per-process `RuntimePressureGate`.

## Layers

1. Cell: memory, event-loop lag, P99, connections, queue lag and errors.
2. Gateway: reject rate, connection utilization and handshake latency.
3. Shard: replica lag, append latency and leader availability.
4. Dependency: object storage, media, database and external services.
5. Global aggregate: sample windows with enter/recovery hysteresis.

## States

- `normal`: all traffic allowed.
- `guarded`: connection admission 50%, message admission 70%; Moments,
  uploads, search, AI, games, music and mall are shed.
- `open`: no new connections, message admission 25%, high-cost domains
  blocked. Health, version and payment/ledger domains bypass this breaker
  because they have dedicated safety controls.

An open state lasts at least 15 seconds and recovers through `guarded`, never
directly to `normal`. This prevents fleet-wide oscillation.

## Guarantees

- A single degraded cell does not open the global breaker.
- A pressure ratio across many cells can degrade or open the fleet breaker.
- A missing shard leader opens the breaker for new work while reads remain
  available where safe.
- Payment and ledger services are never disabled by the IM breaker.
- Recovery requires consecutive healthy samples.
