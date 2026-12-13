from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("websocket-slot-release failed: " + message)


require(
    "let wsSlotReleased = false;" in SERVER
    and "const releaseWsSlot = () => {" in SERVER
    and "if (wsSlotReleased) return;" in SERVER
    and "socket.once('close', releaseWsSlot);" in SERVER
    and "socket.once('end', releaseWsSlot);" in SERVER
    and "socket.once('error', releaseWsSlot);" in SERVER,
    "WebSocket quota release must be idempotent across close, half-close and error",
)
require(
    "socket.setTimeout(15_000, () => socket.destroy());" in SERVER
    and "Number(process.env.WS_IDLE_TIMEOUT_MS) || 90_000" in SERVER
    and "socket.setTimeout(WS_IDLE_TIMEOUT_MS, () => socket.destroy());"
    in SERVER,
    "handshake and authenticated sockets need bounded idle watchdogs",
)
require(
    SERVER.count("releaseWsSlot();") >= 3,
    "unauthorized and banned handshake exits must release their quota slots immediately",
)

print("websocket-slot-release: passed")
