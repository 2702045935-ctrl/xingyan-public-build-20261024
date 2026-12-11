from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROXY = (ROOT / "server" / "tools" / "dual-cell-tls-proxy.js").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("realtime-failover failed: " + message)


require(
    "const backendHealth = new Map(OWNER_PORTS.map((port) => [port, true]));"
    in PROXY
    and "function probeBackendHealth(port)" in PROXY
    and "function refreshBackendHealth()" in PROXY
    and "const BACKEND_HEALTH_INTERVAL_MS" in PROXY
    and "const healthTimer = setInterval(" in PROXY,
    "the live proxy must continuously health-check every realtime shard",
)
require(
    "function upgradeCandidates(req, url)" in PROXY
    and "const healthy = OWNER_PORTS.filter(backendUpgradeReady);" in PROXY
    and "if (backendUpgradeReady(primary)) add(primary);" in PROXY,
    "WebSocket routing must prefer the account shard and fail over to healthy shards",
)
require(
    "const UPGRADE_ATTEMPT_TIMEOUT_MS" in PROXY
    and "const UPGRADE_COOLDOWN_MS" in PROXY
    and "upstream.setTimeout(UPGRADE_ATTEMPT_TIMEOUT_MS" in PROXY
    and "setImmediate(tryNext)" in PROXY
    and "noteUpgradeFailure(port)" in PROXY
    and "noteUpgradeSuccess(port)" in PROXY
    and "[429, 500, 502, 503, 504].includes(response.statusCode)"
    in PROXY,
    "a stalled or unhealthy WebSocket shard must be abandoned and retried",
)
require(
    "relayResponse(response)" in PROXY
    and "Object.keys(response.headers).forEach" in PROXY,
    "authentication and protocol responses must be relayed without false failover",
)

print("realtime-failover: passed")
