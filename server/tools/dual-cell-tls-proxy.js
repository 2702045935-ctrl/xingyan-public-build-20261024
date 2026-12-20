#!/usr/bin/env node
'use strict';

const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const https = require('https');
const { isMediaObjectPath } = require('../lib/media-object-routing');

const PORT = Number(process.env.TLS_PORT || 5443);
const CERT = process.env.TLS_CERT || '/opt/chris/tls/u.crt';
const KEY = process.env.TLS_KEY || '/opt/chris/tls/u.key';
const SHARDS = Math.max(1, Number(process.env.SHARD_COUNT || 7));
const OWNER_PORTS = String(process.env.SHARD_OWNER_PORTS || '')
  .split(',').map((value) => Number(value.trim()));
const ROUTE_PLAN_FILE = String(process.env.ROUTE_PLAN_FILE || '');
const ROUTE_PLAN_FILE_SHA256 = String(process.env.ROUTE_PLAN_FILE_SHA256 || '').toLowerCase();
const USER_DIRECTORY_FILE = String(process.env.USER_DIRECTORY_FILE || '');
const PAYMENT_FAIL_CLOSED = process.env.PAYMENT_FAIL_CLOSED !== '0';
const PAYMENT_UPSTREAM_PORT = Number(process.env.PAYMENT_UPSTREAM_PORT || 0);
const BACKEND_HEALTH_INTERVAL_MS = Math.max(
  1000,
  Number(process.env.TLS_BACKEND_HEALTH_INTERVAL_MS) || 3000
);
const BACKEND_HEALTH_TIMEOUT_MS = Math.max(
  250,
  Number(process.env.TLS_BACKEND_HEALTH_TIMEOUT_MS) || 900
);
const UPGRADE_ATTEMPT_TIMEOUT_MS = Math.max(
  500,
  Number(process.env.TLS_UPGRADE_ATTEMPT_TIMEOUT_MS) || 1800
);
const UPGRADE_COOLDOWN_MS = Math.max(
  UPGRADE_ATTEMPT_TIMEOUT_MS,
  Number(process.env.TLS_UPGRADE_COOLDOWN_MS) || 15000
);
const backendHealth = new Map(OWNER_PORTS.map((port) => [port, true]));
const backendUpgradeCoolingUntil = new Map();

if (OWNER_PORTS.length !== SHARDS
    || OWNER_PORTS.some((port) => !Number.isInteger(port) || port <= 0 || port > 65535)) {
  throw new Error('SHARD_OWNER_PORTS must contain one valid port per shard');
}

function routeHash(value) {
  let hash = 2166136261;
  const text = String(value || '');
  for (let index = 0; index < text.length; index += 1) {
    hash ^= text.charCodeAt(index);
    hash = Math.imul(hash, 16777619);
  }
  return hash >>> 0;
}

let routePlan = null;
if (ROUTE_PLAN_FILE) {
  const raw = fs.readFileSync(ROUTE_PLAN_FILE);
  if (!/^[a-f0-9]{64}$/.test(ROUTE_PLAN_FILE_SHA256)
      || crypto.createHash('sha256').update(raw).digest('hex') !== ROUTE_PLAN_FILE_SHA256) {
    throw new Error('route plan file hash mismatch');
  }
  routePlan = JSON.parse(raw.toString('utf8'));
  if (!routePlan || routePlan.version !== 1 || routePlan.algorithm !== 'fnv1a32'
      || Number(routePlan.shardCount) !== SHARDS || !routePlan.assignments) {
    throw new Error('invalid route plan');
  }
}

let userDirectory = null;
if (USER_DIRECTORY_FILE && fs.existsSync(USER_DIRECTORY_FILE)) {
  const directory = JSON.parse(fs.readFileSync(USER_DIRECTORY_FILE, 'utf8'));
  if (!directory || directory.kind !== 'user-directory' || !Array.isArray(directory.entries)) {
    throw new Error('invalid user directory');
  }
  const aliases = new Map();
  directory.entries.forEach((entry) => {
    for (const [kind, value] of [
      ['username', entry.username],
      ['phone', entry.phone],
      ['email', entry.email]
    ]) {
      if (value) aliases.set(kind + ':' + value, entry);
    }
  });
  userDirectory = {
    byId: (id) => directory.entries.find((entry) => entry.id === String(id || '')) || null,
    byAlias: (kind, value) => aliases.get(kind + ':' + String(value || '').trim().toLowerCase()) || null
  };
}

function shardFor(kind, id) {
  const key = (kind === 'chat' ? 'c:' : 'u:') + String(id || '');
  const fixed = routePlan && Number(routePlan.assignments[key]);
  if (Number.isInteger(fixed) && fixed >= 0 && fixed < SHARDS) return fixed;
  return routeHash(key) % SHARDS;
}

function tokenFrom(req, url) {
  let token = String(req.headers.authorization || '').replace(/^Bearer /i, '');
  if (!token) token = url.searchParams.get('token') || '';
  if (!token) {
    const match = String(req.headers.cookie || '').match(/chris_chat_session=([^;]+)/);
    if (match) token = decodeURIComponent(match[1]);
  }
  return token;
}

function backFor(req, url, body) {
  if (isMediaObjectPath(req.method, url.pathname)) return OWNER_PORTS[0];
  if (url.pathname === '/api/join' && body && typeof body === 'object') {
    const code = String(body.code || '');
    const dot = code.lastIndexOf('.');
    if (dot > 0) {
      return OWNER_PORTS[shardFor('chat', code.slice(0, dot))];
    }
  }
  const chat = String(url.pathname || '').match(/^\/api\/chats\/([^/]+)/);
  if (chat && !['direct', 'group', 'face', 'export', 'import'].includes(chat[1])) {
    return OWNER_PORTS[shardFor('chat', decodeURIComponent(chat[1]))];
  }
  if (/^\/api\/messages\/[^/]+\/recall$/.test(String(url.pathname || ''))) {
    const chatId = body && typeof body === 'object' ? String(body.chatId || '') : '';
    if (chatId) return OWNER_PORTS[shardFor('chat', chatId)];
  }
  try {
    const token = tokenFrom(req, url);
    const body = token ? Buffer.from(token.split('.')[0], 'base64url').toString('utf8') : '';
    const claims = body ? JSON.parse(body) : null;
    if (claims && claims.sub) return OWNER_PORTS[shardFor('user', claims.sub)];
  } catch (_) { /* fall through to shard 0 */ }
  if (userDirectory) {
    const candidate = body && typeof body === 'object' ? body : {};
    const values = [
      ['username', candidate.username || candidate.account || url.searchParams.get('u')],
      ['phone', candidate.phone],
      ['email', candidate.email]
    ];
    for (const [kind, value] of values) {
      const entry = value ? userDirectory.byAlias(kind, value) : null;
      if (entry && Number.isInteger(entry.shard) && entry.shard < SHARDS) {
        return OWNER_PORTS[entry.shard];
      }
    }
  }
  return OWNER_PORTS[0];
}

function backendHealthy(port) {
  return backendHealth.get(Number(port)) !== false;
}

function backendUpgradeReady(port) {
  return backendHealthy(port)
    && Number(backendUpgradeCoolingUntil.get(Number(port)) || 0) <= Date.now();
}

function noteUpgradeFailure(port) {
  backendUpgradeCoolingUntil.set(Number(port), Date.now() + UPGRADE_COOLDOWN_MS);
}

function noteUpgradeSuccess(port) {
  backendUpgradeCoolingUntil.delete(Number(port));
}

function probeBackendHealth(port) {
  return new Promise((resolve) => {
    let done = false;
    const finish = (ok) => {
      if (done) return;
      done = true;
      resolve(ok);
    };
    const probe = http.request({
      host: '127.0.0.1',
      port,
      path: '/api/health',
      method: 'GET',
      timeout: BACKEND_HEALTH_TIMEOUT_MS,
      headers: { 'x-health-probe': 'dual-cell-tls-proxy' }
    }, (response) => {
      response.resume();
      finish(response.statusCode === 200);
    });
    probe.on('timeout', () => {
      probe.destroy();
      finish(false);
    });
    probe.on('error', () => finish(false));
    probe.end();
  });
}

function refreshBackendHealth() {
  Promise.all(OWNER_PORTS.map(async (port) => {
    const ok = await probeBackendHealth(port);
    backendHealth.set(port, ok);
  })).catch(() => { /* individual probes already fail closed */ });
}

function upgradeCandidates(req, url) {
  const primary = backFor(req, url, null);
  const healthy = OWNER_PORTS.filter(backendUpgradeReady);
  const pool = healthy.length ? healthy : OWNER_PORTS.slice();
  const token = tokenFrom(req, url);
  const seed = token || String(req.socket && req.socket.remoteAddress || '');
  const offset = routeHash(seed) % pool.length;
  const ordered = [];
  const add = (port) => {
    if (!ordered.includes(port)) ordered.push(port);
  };
  if (backendUpgradeReady(primary)) add(primary);
  for (let index = 0; index < pool.length; index += 1) {
    add(pool[(offset + index) % pool.length]);
  }
  add(primary);
  OWNER_PORTS.forEach(add);
  return ordered;
}

function headers(req) {
  const next = Object.assign({}, req.headers);
  const ip = req.socket && req.socket.remoteAddress || '';
  next['x-forwarded-proto'] = 'https';
  next['x-forwarded-for'] = (req.headers['x-forwarded-for']
    ? req.headers['x-forwarded-for'] + ','
    : '') + ip;
  next['x-real-ip'] = ip;
  return next;
}

function safeSocket(socket) {
  if (!socket || socket.__dualGuarded) return;
  socket.__dualGuarded = true;
  socket.on('error', () => {
    try { socket.destroy(); } catch (_) { /* ignore */ }
  });
  if (socket.setNoDelay) socket.setNoDelay(true);
  if (socket.setKeepAlive) socket.setKeepAlive(true, 30000);
}

function isPaymentPath(pathname) {
  return /^\/api\/(?:pay|payment|transfers|redpacket|redpackets|wallet|bills|gifts)(?:\/|$)/.test(pathname)
    || /^\/api\/(?:me\/wallet|mall\/order|shop\/order)(?:\/|$)/.test(pathname);
}

function forward(req, res, body, url, parsedBody) {
  const upstream = http.request({
    host: '127.0.0.1',
    port: backFor(req, url, parsedBody),
    path: req.url,
    method: req.method,
    headers: headers(req)
  }, (response) => {
    res.writeHead(response.statusCode, response.headers);
    response.pipe(res);
  });
  upstream.on('error', () => {
    if (!res.headersSent) res.writeHead(502, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('dual-cell backend unavailable');
  });
  if (body) upstream.end(body);
  else req.pipe(upstream);
}

function forwardPayment(req, res) {
  const upstream = https.request({
    host: '127.0.0.1',
    port: PAYMENT_UPSTREAM_PORT,
    path: req.url,
    method: req.method,
    headers: headers(req),
    rejectUnauthorized: false
  }, (response) => {
    res.writeHead(response.statusCode, response.headers);
    response.pipe(res);
  });
  upstream.on('error', () => {
    if (!res.headersSent) {
      res.writeHead(503, { 'Content-Type': 'application/json; charset=utf-8' });
    }
    res.end(JSON.stringify({
      ok: false,
      error: '支付系统暂时不可用，请稍后重试',
      code: 'PAYMENT_UPSTREAM_UNAVAILABLE'
    }));
  });
  req.pipe(upstream);
}

const server = https.createServer({
  cert: fs.readFileSync(CERT),
  key: fs.readFileSync(KEY)
}, (req, res) => {
  safeSocket(req.socket);
  const url = new URL(req.url || '/', 'http://x');
  if (isPaymentPath(url.pathname) && PAYMENT_UPSTREAM_PORT > 0) {
    forwardPayment(req, res);
    return;
  }
  if (PAYMENT_FAIL_CLOSED && isPaymentPath(url.pathname)) {
    res.writeHead(503, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify({
      ok: false,
      error: '支付系统正在切换到独立权威分区，请稍后再试',
      code: 'DUAL_CELL_PAYMENT_MAINTENANCE'
    }));
    return;
  }
  const bodyPath = /^\/api\/(login|account\/state|join|messages\/[^/]+\/recall)/.test(url.pathname)
    && req.method === 'POST';
  if (bodyPath) {
    const chunks = [];
    let size = 0;
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size <= 256 * 1024) chunks.push(chunk);
    });
    req.on('end', () => {
      let body = null;
      try { body = JSON.parse(Buffer.concat(chunks).toString('utf8')); } catch (_) { body = null; }
      forward(req, res, Buffer.concat(chunks), url, body);
    });
    req.on('error', () => {
      if (!res.headersSent) res.writeHead(400);
      res.end();
    });
    return;
  }
  forward(req, res, null, url);
});

server.on('upgrade', (req, socket, head) => {
  safeSocket(socket);
  const candidates = upgradeCandidates(req, new URL(req.url || '/', 'http://x'));
  let settled = false;

  const relayResponse = (response) => {
    let raw = 'HTTP/1.1 ' + response.statusCode + ' '
      + (response.statusMessage || '') + '\r\n';
    Object.keys(response.headers).forEach((key) => {
      raw += key + ': ' + response.headers[key] + '\r\n';
    });
    socket.write(raw + '\r\n');
    response.pipe(socket);
  };

  const tryNext = () => {
    if (settled || socket.destroyed) return;
    const port = candidates.shift();
    if (port == null) {
      settled = true;
      try { socket.destroy(); } catch (_) { /* ignore */ }
      return;
    }
    let attemptStarted = false;
    let attemptDone = false;
    const abandon = () => {
      if (attemptDone) return;
      attemptDone = true;
      noteUpgradeFailure(port);
      try { upstream.destroy(); } catch (_) { /* ignore */ }
      setImmediate(tryNext);
    };
    const upstream = http.request({
      host: '127.0.0.1',
      port,
      path: req.url,
      method: req.method,
      headers: headers(req)
    });
    upstream.on('upgrade', (response, upstreamSocket, upstreamHead) => {
      if (attemptDone || settled) {
        try { upstreamSocket.destroy(); } catch (_) { /* ignore */ }
        return;
      }
      attemptDone = true;
      settled = true;
      noteUpgradeSuccess(port);
      safeSocket(upstreamSocket);
      let raw = 'HTTP/1.1 101 Switching Protocols\r\n';
      Object.keys(response.headers).forEach((key) => {
        raw += key + ': ' + response.headers[key] + '\r\n';
      });
      socket.write(raw + '\r\n');
      if (upstreamHead && upstreamHead.length) upstreamSocket.unshift(upstreamHead);
      if (head && head.length) upstreamSocket.write(head);
      upstreamSocket.pipe(socket);
      socket.pipe(upstreamSocket);
    });
    upstream.on('response', (response) => {
      if (attemptDone || settled) {
        response.resume();
        return;
      }
      attemptDone = true;
      if ([429, 500, 502, 503, 504].includes(response.statusCode)
          && candidates.length) {
        noteUpgradeFailure(port);
        response.resume();
        setImmediate(tryNext);
        return;
      }
      settled = true;
      relayResponse(response);
    });
    upstream.setTimeout(UPGRADE_ATTEMPT_TIMEOUT_MS, () => {
      attemptStarted = true;
      abandon();
    });
    upstream.on('error', () => {
      if (attemptDone) return;
      attemptDone = true;
      noteUpgradeFailure(port);
      setImmediate(tryNext);
    });
    attemptStarted = true;
    upstream.end();
    if (!attemptStarted) abandon();
  };

  tryNext();
});

server.on('connection', safeSocket);
server.on('secureConnection', safeSocket);
server.on('tlsClientError', (_, socket) => safeSocket(socket));
server.on('clientError', (_, socket) => safeSocket(socket));
server.keepAliveTimeout = 65000;
server.headersTimeout = 70000;
server.requestTimeout = 0;
server.timeout = 0;
server.maxConnections = Number(process.env.TLS_MAX_CONNECTIONS || 20000);

server.listen(PORT, '0.0.0.0', () => {
  refreshBackendHealth();
  const healthTimer = setInterval(
    refreshBackendHealth,
    BACKEND_HEALTH_INTERVAL_MS
  );
  if (healthTimer.unref) healthTimer.unref();
  console.log(JSON.stringify({
    service: 'dual-cell-tls-proxy',
    port: PORT,
    shards: SHARDS,
    ownerPorts: OWNER_PORTS,
    routePlanHash: routePlan ? routePlan.hash : ''
  }));
});
