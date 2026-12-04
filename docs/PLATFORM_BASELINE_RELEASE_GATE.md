# Platform Baseline Release Gate

Round 9 completes the isolated platform baseline evidence set.

## Required Gates

- four-cell real WebSocket delivery and reconnect
- WebSocket idle keepalive
- ten-minute 8k connection soak with sustained broadcasts
- stepped 100k connection capacity
- graceful Cell drain with real WebSocket users
- scoped physical network fault and recovery
- ten-minute 100k connection soak under sustained cross-cell broadcasts

Run:

```sh
python3 server/tools/platform-release-gate.py
```

The generated report differentiates:

- `platformBaselineReady`
- `readyForControlledProductionCanary`
- `productionTrafficFailoverExecuted`
- `wechatProductParity`

This is deliberately strict. The first two may be true when all isolated gates
pass. The last two remain false until a real controlled production canary,
operator rollback drill, real-device review, and product parity work are done.

## 100k Ten-Minute Result

- four isolated server processes
- 100,000 WebSocket connections
- 601 seconds with no disconnect
- nine sustained cross-cell broadcasts
- 900,000/900,000 delivered during the soak
- two final strict broadcasts: 200,000/200,000 delivered
- missing 0, duplicates 0, ordering violations 0
- memory samples 543–590MB
