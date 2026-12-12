#!/usr/bin/env bash
set -euo pipefail

HEALTH_URL="${XINGYAN_GATEWAY_HEALTH:-http://127.0.0.1:18443/xy-gateway-health}"
WINDOW_SECONDS="${XINGYAN_TUNNEL_WINDOW_SECONDS:-120}"
FAILURE_THRESHOLD="${XINGYAN_TUNNEL_FAILURE_THRESHOLD:-4}"

active_since="$(systemctl show cloudflared.service \
  -p ActiveEnterTimestamp --value)"
active_epoch="$(date -d "$active_since" +%s 2>/dev/null || printf '0')"
now_epoch="$(date +%s)"
if (( active_epoch == 0 || now_epoch - active_epoch < WINDOW_SECONDS )); then
  exit 0
fi

recent_tunnel_log="$(journalctl -u cloudflared \
  --since "-${WINDOW_SECONDS} seconds" --no-pager -o cat 2>/dev/null || true)"
origin_failures="$(printf '%s\n' "$recent_tunnel_log" \
  | grep -c 'Unable to reach the origin service' || true)"

if (( origin_failures < FAILURE_THRESHOLD )); then
  exit 0
fi

restarted_gateway=0
if ! curl -fsS --max-time 3 "$HEALTH_URL" >/dev/null 2>&1; then
  systemctl restart xingyan-api-gateway.service
  restarted_gateway=1
  sleep 2
fi

systemctl restart cloudflared.service
logger -t xingyan-selfheal \
  "restarted cloudflared gateway=${restarted_gateway} failures=${origin_failures}"
