#!/usr/bin/env bash
set -euo pipefail

HEALTH_URL="${XINGYAN_GATEWAY_HEALTH:-http://127.0.0.1:18443/xy-gateway-health}"
PUBLIC_HEALTH_URL="${XINGYAN_PUBLIC_HEALTH:-https://mail.xingyanmail.site/xy-gateway-health}"
PUBLIC_FAIL_FILE="/run/xingyan-selfheal-public-fail"

restarted_gateway=0
if ! curl -fsS --max-time 3 "$HEALTH_URL" >/dev/null 2>&1; then
  systemctl restart xingyan-api-gateway.service
  restarted_gateway=1
  sleep 2
fi

local_upgrade_ok=0
if timeout 6 python3 - <<'PY' >/dev/null 2>&1
import base64
import os
import socket

key = base64.b64encode(os.urandom(16)).decode()
request = (
    "GET /xy/?nonce=local-selfheal HTTP/1.1\r\n"
    "Host: mail.xingyanmail.site\r\n"
    "Connection: Upgrade\r\n"
    f"Sec-WebSocket-Key: {key}\r\n"
    "Sec-WebSocket-Version: 13\r\n"
    "Upgrade: websocket\r\n\r\n"
)
with socket.create_connection(("127.0.0.1", 18443), timeout=4) as sock:
    sock.sendall(request.encode())
    sock.settimeout(4)
    line = sock.recv(4096).split(b"\r\n", 1)[0]
if not line.startswith(b"HTTP/1.1 "):
    raise SystemExit(1)
PY
then
  local_upgrade_ok=1
fi

if (( local_upgrade_ok == 0 )); then
  systemctl restart xingyan-api-gateway.service
  restarted_gateway=1
fi

public_ok=0
if curl -fsS --max-time 5 "$PUBLIC_HEALTH_URL" >/dev/null 2>&1 \
    && timeout 10 python3 - <<'PY' >/dev/null 2>&1
import base64
import os
import socket
import ssl

key = base64.b64encode(os.urandom(16)).decode()
request = (
    "GET /xy/?nonce=public-selfheal HTTP/1.1\r\n"
    "Host: mail.xingyanmail.site\r\n"
    "Connection: Upgrade\r\n"
    f"Sec-WebSocket-Key: {key}\r\n"
    "Sec-WebSocket-Version: 13\r\n"
    "Upgrade: websocket\r\n\r\n"
)
context = ssl.create_default_context()
with socket.create_connection(("mail.xingyanmail.site", 443), timeout=5) as raw:
    with context.wrap_socket(raw, server_hostname="mail.xingyanmail.site") as sock:
        sock.sendall(request.encode())
        sock.settimeout(5)
        line = sock.recv(4096).split(b"\r\n", 1)[0]
if not line.startswith(b"HTTP/1.1 "):
    raise SystemExit(1)
PY
then
  public_ok=1
fi

if (( public_ok == 1 )); then
  rm -f "$PUBLIC_FAIL_FILE"
else
  fails=0
  if [ -r "$PUBLIC_FAIL_FILE" ]; then
    fails=$(cat "$PUBLIC_FAIL_FILE" 2>/dev/null || echo 0)
  fi
  fails=$((fails + 1))
  printf '%s\n' "$fails" > "$PUBLIC_FAIL_FILE"
  state=$(systemctl is-active cloudflared.service 2>/dev/null || true)
  if (( fails >= 2 )) && [ "$state" != "activating" ] && [ "$state" != "deactivating" ]; then
    rm -f "$PUBLIC_FAIL_FILE"
    systemctl restart cloudflared.service
  fi
fi

logger -t xingyan-selfheal \
  "gateway=${restarted_gateway} local_upgrade=${local_upgrade_ok} public=${public_ok}"
