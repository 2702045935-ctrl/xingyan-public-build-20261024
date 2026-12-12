#!/usr/bin/env node
'use strict';

const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn, spawnSync } = require('child_process');
const {
  GroupMembershipDatabase
} = require('../lib/group-membership-database');

const SERVER_DIR = path.resolve(__dirname, '..');
const CHAT_ID = 'c_capacity_load';
const TOKEN_COOKIE = 'chris_chat_session';
const secret = process.env.CAPACITY_LOAD_SECRET || crypto.randomBytes(32).toString('hex');
process.env.CAPACITY_LOAD_SECRET = secret;
let activeLogs = [];

function arg(name, fallback) {
  const prefix = `--${name}=`;
  const value = process.argv.slice(2).find((item) => item.startsWith(prefix));
  return value ? value.slice(prefix.length) : fallback;
}

function percentile(values, fraction) {
  if (!values.length) return null;
  const sorted = values.slice().sort((a, b) => a - b);
  return sorted[Math.min(sorted.length - 1, Math.ceil(sorted.length * fraction) - 1)];
}

function freePort() {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const port = server.address().port;
      server.close(() => resolve(port));
    });
  });
}

function portAvailable(port) {
  return new Promise((resolve) => {
    const server = net.createServer();
    server.once('error', () => resolve(false));
    server.listen(port, '0.0.0.0', () => server.close(() => resolve(true)));
  });
}

async function freePortBlock(count) {
  for (let attempt = 0; attempt < 300; attempt += 1) {
    const base = 12000 + (
      Math.floor(Math.random() * 36000) + attempt * 997
    ) % 36000;
    const ports = Array.from({ length: count }, (_, index) => base + index * 100);
    if (ports[ports.length - 1] > 65000) continue;
    const available = await Promise.all(ports.map(portAvailable));
    if (available.every(Boolean)) return base;
  }
  throw new Error('unable to allocate server port block');
}

function signToken(userId) {
  const payload = Buffer.from(JSON.stringify({
    sub: userId,
    v: 0,
    exp: Date.now() + 2 * 60 * 60 * 1000,
    k: 'desktop'
  })).toString('base64url');
  const signature = crypto.createHmac('sha256', secret).update(payload).digest('base64url');
  return `${payload}.${signature}`;
}

function account(index, realProfiles = false) {
  const id = `u_capacity_${index}`;
  const row = {
    id,
    username: `capacity_${index}`,
    nickname: `Capacity ${index}`,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 0,
    transferLimit: 20000,
    createdAt: '2026-01-01T00:00:00.000Z',
    tokenVersion: 0,
    phoneSession: 0
  };
  if (realProfiles) {
    row.nickname = `真实用户 ${index}`;
    row.avatar = `/uploads/avatar-capacity-${index}.jpg`;
    row.bio = `capacity profile ${index}`;
    row.region = index % 3 === 0 ? '上海市' : '浙江省';
    row.notify = { on: true, sound: true, showDetail: true };
    row.devices = [{
      id: `capacity-device-${index}`,
      ip: '127.0.0.1',
      province: row.region,
      model: 'iPhone18,4',
      deviceMachine: 'iPhone18,4',
      device: 'iPhone',
      at: '2026-01-01T00:00:00.000Z'
    }];
  }
  return row;
}

function effectiveMomentFanout(userCount, requested) {
  const maximum = Math.max(0, userCount - 1);
  if (maximum <= 0) return 0;
  if (requested >= maximum) return maximum;
  return Math.max(2, requested - (requested % 2));
}

function capacityFriendships(users, momentStorm, momentAuthors,
                             soakMomentBurst, soakMomentFanout) {
  if (soakMomentBurst > 0 && users.length > 1) {
    const fanout = effectiveMomentFanout(users.length, soakMomentFanout);
    const outgoingLinks = Math.floor(fanout / 2);
    const seen = new Set();
    const rows = [];
    users.forEach((user, index) => {
      for (let offset = 1; offset <= outgoingLinks; offset += 1) {
        const target = users[(index + offset) % users.length];
        const pair = [user.id, target.id].sort().join('|');
        if (seen.has(pair)) continue;
        seen.add(pair);
        rows.push({
          id: `capacity-soak-friend-${index}-${offset}`,
          fromId: user.id,
          toId: target.id,
          status: 'accepted',
          createdAt: '2026-01-01T00:00:00.000Z'
        });
      }
    });
    return rows;
  }
  if (momentStorm <= 0) return [];
  if (momentAuthors > 0) {
    return users.slice(1, 1 + momentAuthors).map((user, index) => ({
      id: `capacity-friend-${index}`,
      fromId: user.id,
      toId: users[0].id,
      status: 'accepted',
      createdAt: '2026-01-01T00:00:00.000Z'
    }));
  }
  return users.slice(1).map((user, index) => ({
    id: `capacity-friend-${index}`,
    fromId: users[0].id,
    toId: user.id,
    status: 'accepted',
    createdAt: '2026-01-01T00:00:00.000Z'
  }));
}

function processMemoryMb(pid) {
  if (process.platform === 'win32') {
    const result = spawnSync('powershell.exe', [
      '-NoProfile',
      '-Command',
      `(Get-Process -Id ${Number(pid)} -ErrorAction Stop).WorkingSet64`
    ], { encoding: 'utf8', timeout: 5000, windowsHide: true });
    const value = Number(String(result.stdout || '').trim());
    return Number.isFinite(value) && value > 0 ? Math.round(value / 1024 / 1024) : null;
  }
  const result = spawnSync('ps', ['-o', 'rss=', '-p', String(pid)], {
    encoding: 'utf8',
    timeout: 5000
  });
  const value = Number(String(result.stdout || '').trim());
  return Number.isFinite(value) && value > 0 ? Math.round(value / 1024) : null;
}

async function connectionDirectoryHealth(base) {
  try {
    const response = await fetch(base + '/api/health');
    if (!response.ok) return null;
    const payload = await response.json();
    return payload && payload.data && payload.data.connectionDirectory
      ? payload.data.connectionDirectory
      : null;
  } catch (_) {
    return null;
  }
}

async function waitForHealth(base, child, logs) {
  for (let attempt = 0; attempt < 3600; attempt += 1) {
    if (child.exitCode !== null) {
      throw new Error(`capacity server exited:\n${logs.join('')}`);
    }
    try {
      if ((await fetch(`${base}/api/health`)).ok) return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error(`capacity server start timeout:\n${logs.join('')}`);
}

async function waitForRuntimeNormal(base, timeoutMs = 60000) {
  const startedAt = Date.now();
  let lastState = 'unknown';
  while (Date.now() - startedAt < timeoutMs) {
    try {
      const response = await fetch(`${base}/api/health`);
      const body = await response.json();
      lastState = String(
        body?.data?.resourceCircuit?.state
        || body?.resourceCircuit?.state
        || 'unknown'
      );
      if (response.ok && lastState === 'normal') return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  throw new Error(`runtime circuit did not recover: ${lastState}`);
}

function openSocket(base, user, host = '127.0.0.1', sourceHost = '127.0.0.1',
                    sourcePort = 0) {
  const token = signToken(user.id);
  const parsed = new URL(base);
  const port = Number(parsed.port || 80);
  const key = crypto.randomBytes(16).toString('base64');
  const connectOptions = { host, port, localAddress: sourceHost };
  if (sourcePort > 0) connectOptions.localPort = sourcePort;
  const netSocket = net.createConnection(connectOptions);
  const productionLimits = process.env.CAPACITY_LOAD_PRODUCTION_LIMITS === '1';
  const connection = {
    userId: user.id,
    base,
    host,
    sourceHost,
    sourcePort,
    socket: {
      close() {
        netSocket.destroy();
      }
    },
    ready: false,
    closed: false,
    closeCode: 0,
    closeReason: '',
    received: new Set(),
    duplicateCount: 0,
    orderViolations: 0,
    lastSeq: 0,
    momentIds: new Set(),
    momentEvents: 0,
    momentDuplicateCount: 0,
    momentUnread: null,
    momentBatched: false
  };
  connection.readyPromise = new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`websocket ready timeout: ${user.id}`)), 90000);
    let buffer = Buffer.alloc(0);
    let upgraded = false;

    function consumePayload(payload, opcode) {
      if (opcode === 0x8) {
        connection.closed = true;
        netSocket.end();
        return;
      }
      if (opcode === 0x9) {
        const mask = crypto.randomBytes(4);
        const frame = Buffer.alloc(6 + payload.length);
        frame[0] = 0x8a;
        frame[1] = 0x80 | payload.length;
        mask.copy(frame, 2);
        for (let index = 0; index < payload.length; index += 1) {
          frame[6 + index] = payload[index] ^ mask[index % 4];
        }
        netSocket.write(frame);
        return;
      }
      if (opcode !== 0x1) return;
      let eventPayload;
      try { eventPayload = JSON.parse(payload.toString('utf8')); } catch (_) { return; }
      if (eventPayload.type === 'ready') {
        connection.ready = true;
        clearTimeout(timer);
        resolve(connection);
      }
      if (eventPayload.type === 'message' && eventPayload.message) {
        const clientId = String(eventPayload.message.clientId || '');
        if (clientId) {
          if (connection.received.has(clientId)) {
            connection.duplicateCount += 1;
          }
          const seq = Number(eventPayload.message.seq || 0);
          if (seq > 0) {
            if (connection.lastSeq > 0 && seq < connection.lastSeq) {
              connection.orderViolations += 1;
            }
            connection.lastSeq = Math.max(connection.lastSeq, seq);
          }
          connection.received.add(clientId);
          deliverWaiter(clientId, connection, Date.now());
        }
      }
      if (eventPayload.type === 'moment'
          && ['new', 'newBatch'].includes(eventPayload.action)) {
        const momentId = String(eventPayload.moment?.id || '');
        const batchCount = eventPayload.action === 'newBatch'
          ? Math.max(1, Number(eventPayload.count) || 1)
          : 1;
        connection.momentEvents += batchCount;
        if (eventPayload.action === 'newBatch') connection.momentBatched = true;
        if (momentId && eventPayload.action === 'new') {
          if (connection.momentIds.has(momentId)) {
            connection.momentDuplicateCount += 1;
          }
          connection.momentIds.add(momentId);
        }
        const delta = Number(eventPayload.momentUnreadDelta);
        if (Number.isFinite(delta)) {
          connection.momentUnread = Math.max(0, (connection.momentUnread || 0) + delta);
        } else {
          const unread = Number(eventPayload.momentUnread ?? eventPayload.unread);
          if (Number.isFinite(unread)) connection.momentUnread = unread;
        }
      }
    }

    function consumeFrames() {
      while (buffer.length >= 2) {
        const opcode = buffer[0] & 0x0f;
        const masked = (buffer[1] & 0x80) !== 0;
        let length = buffer[1] & 0x7f;
        let offset = 2;
        if (length === 126) {
          if (buffer.length < 4) return;
          length = buffer.readUInt16BE(2);
          offset = 4;
        } else if (length === 127) {
          if (buffer.length < 10) return;
          const extended = buffer.readBigUInt64BE(2);
          if (extended > BigInt(Number.MAX_SAFE_INTEGER)) {
            netSocket.destroy();
            return;
          }
          length = Number(extended);
          offset = 10;
        }
        const maskOffset = masked ? 4 : 0;
        if (buffer.length < offset + maskOffset + length) return;
        let payload = buffer.subarray(
          offset + maskOffset,
          offset + maskOffset + length
        );
        if (masked) {
          const mask = buffer.subarray(offset, offset + 4);
          payload = Buffer.from(payload);
          for (let index = 0; index < payload.length; index += 1) {
            payload[index] ^= mask[index % 4];
          }
        }
        buffer = buffer.subarray(offset + maskOffset + length);
        consumePayload(payload, opcode);
      }
    }

    netSocket.setNoDelay(true);
    netSocket.on('connect', () => {
      const headers = [
        'GET /?token=' + encodeURIComponent(token) + ' HTTP/1.1',
        `Host: ${host}:${port}`,
        'Upgrade: websocket',
        'Connection: Upgrade',
        `Sec-WebSocket-Key: ${key}`,
        'Sec-WebSocket-Version: 13',
        'X-Device-Kind: desktop',
        'X-Device-Id: capacity-load',
        productionLimits
          ? 'CF-Connecting-IP: ' + simulatedClientIp(user.id)
          : null,
        '',
        ''
      ].filter((row) => row !== null);
      netSocket.write(headers.join('\r\n'));
    });
    netSocket.on('data', (chunk) => {
      buffer = buffer.length ? Buffer.concat([buffer, chunk]) : chunk;
      if (!upgraded) {
        const marker = buffer.indexOf('\r\n\r\n');
        if (marker < 0) return;
        const head = buffer.subarray(0, marker).toString('utf8');
        if (!/^HTTP\/1\.1 101\b/.test(head)) {
          clearTimeout(timer);
          reject(new Error(`websocket upgrade failed: ${user.id}: ${head.split('\r\n')[0]}`));
          netSocket.destroy();
          return;
        }
        upgraded = true;
        buffer = buffer.subarray(marker + 4);
      }
      consumeFrames();
    });
    netSocket.on('error', (error) => {
      clearTimeout(timer);
      reject(new Error(`websocket error: ${user.id}: ${error.message}`));
    });
    netSocket.on('close', () => {
      connection.closed = true;
      if (!connection.ready) {
        clearTimeout(timer);
        reject(new Error(`websocket closed before ready: ${user.id}`));
      }
    });
  });
  return connection;
}

function simulatedClientIp(userId) {
  const match = String(userId || '').match(/(\d+)$/);
  const value = Math.max(1, Number(match ? match[1] : 1));
  return `198.${(value >> 16) & 0xFF}.${(value >> 8) & 0xFF}.${value & 0xFF}`;
}

function uniqueLoopbackSource(index) {
  const value = Math.max(1, Number(index) + 1);
  const b = Math.floor(value / 65025) % 254 + 1;
  const c = Math.floor(value / 255) % 254 + 1;
  const d = value % 254 + 1;
  return `127.${b}.${c}.${d}`;
}

const waiters = new Map();
const sentClientIds = new Set();

function deliverWaiter(clientId, connection, at) {
  const waiter = waiters.get(clientId);
  if (!waiter || !waiter.missing.has(connection.userId)) return;
  waiter.missing.delete(connection.userId);
  waiter.latencies.push(at - waiter.startedAt);
  if (waiter.missing.size === 0) {
    clearTimeout(waiter.timer);
    waiters.delete(clientId);
    waiter.resolve(waiter);
  }
}

function waitForDelivery(clientId, users, timeoutMs) {
  return new Promise((resolve) => {
    const waiter = {
      clientId,
      missing: new Set(users.map((user) => user.id)),
      latencies: [],
      startedAt: Date.now(),
      resolve
    };
    waiter.timer = setTimeout(() => {
      waiters.delete(clientId);
      resolve(waiter);
    }, timeoutMs);
    waiters.set(clientId, waiter);
  });
}

async function sendMessage(base, sender, clientId) {
  let response;
  try {
    response = await fetch(`${base}/api/chats/${CHAT_ID}/messages`, {
      method: 'POST',
      headers: {
        Cookie: `${TOKEN_COOKIE}=${encodeURIComponent(signToken(sender.id))}`,
        'Content-Type': 'application/json',
        'x-device-kind': 'desktop',
        'x-device-id': 'capacity-load'
      },
      body: JSON.stringify({
        kind: 'text',
        content: `capacity message ${clientId}`,
        clientId,
        mentions: []
      })
    });
  } catch (error) {
    const cause = error && error.cause;
    const detail = cause
      ? ` cause=${cause.code || cause.name || 'unknown'}:${cause.message || ''}`
      : '';
    throw new Error(`send fetch failed: ${error && error.message || error}${detail}`);
  }
  if (!response.ok) {
    throw new Error(`send failed HTTP ${response.status}: ${await response.text()}`);
  }
  return clientId;
}

async function sendMessageWithRetry(bases, sender, clientId, timeoutMs = 15000) {
  const deadline = Date.now() + timeoutMs;
  let attempts = 0;
  let lastError;
  while (Date.now() < deadline) {
    for (const base of bases) {
      attempts += 1;
      try {
        await sendMessage(base, sender, clientId);
        return { base, attempts };
      } catch (error) {
        lastError = error;
      }
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error(
    `message retry deadline exceeded after ${attempts} attempts: `
    + String(lastError && lastError.message || lastError)
  );
}

async function runOfflineMessageStorm(
  bases, users, count, concurrency, idPrefix
) {
  const startedAt = performance.now();
  const latencies = [];
  let next = 0;
  let attempts = 0;
  async function worker() {
    while (true) {
      const index = next;
      next += 1;
      if (index >= count) return;
      const clientId = `${idPrefix}-${index}`;
      sentClientIds.add(clientId);
      const requestStartedAt = performance.now();
      const sender = users[(index + 1) % users.length];
      const result = await sendMessageWithRetry(
        bases,
        sender,
        clientId,
        15000
      );
      attempts += result.attempts;
      latencies.push(performance.now() - requestStartedAt);
    }
  }
  await Promise.all(
    Array.from({ length: Math.min(count, concurrency) }, () => worker())
  );
  const elapsedMs = performance.now() - startedAt;
  return {
    count,
    concurrency,
    elapsedMs: Math.round(elapsedMs * 10) / 10,
    qps: Math.round(count * 1000 / Math.max(1, elapsedMs) * 10) / 10,
    p50Ms: Math.round(percentile(latencies, 0.50) * 10) / 10,
    p95Ms: Math.round(percentile(latencies, 0.95) * 10) / 10,
    p99Ms: Math.round(percentile(latencies, 0.99) * 10) / 10,
    attempts
  };
}

async function openConnections(bases, users, target, existing, batchSize, hosts,
                               sources, sourceBase = 0, intervalMs = 0) {
  const sourcePortBase = Math.max(
    1024,
    Math.min(60000, Number(process.env.CAPACITY_LOAD_SOURCE_PORT_BASE) || 20000)
  );
  const sourcePortSpan = Math.max(1000, 65000 - sourcePortBase);
  let cursor = existing.length;
  while (cursor < target) {
    const batch = users.slice(cursor, Math.min(target, cursor + batchSize));
    const opened = await Promise.all(batch.map(async (user, offset) => {
      let lastError;
      for (let attempt = 0; attempt < 80; attempt += 1) {
        const globalIndex = sourceBase + cursor + offset;
        const sourceIndex = globalIndex % sources.length;
        const sourceSlot = Math.floor(globalIndex / sources.length);
        const uniqueSource = sources.length === 1 && sources[0] === 'unique';
        const ephemeralSource = process.env.CAPACITY_LOAD_EPHEMERAL_SOURCES === '1';
        const sourceHost = uniqueSource
          ? uniqueLoopbackSource(globalIndex)
          : sources[sourceIndex];
        const sourcePort = uniqueSource || ephemeralSource || attempt >= 8
          ? 0
          : sourcePortBase
            + ((sourceSlot + attempt * 7919) % sourcePortSpan);
        const connection = openSocket(
          bases[(cursor + offset) % bases.length],
          user,
          hosts[(cursor + offset) % hosts.length],
          sourceHost,
          sourcePort
        );
        try {
          await connection.readyPromise;
          return connection;
        } catch (error) {
          lastError = error;
          try { connection.socket.close(); } catch (_) {}
          if (!/EADDRINUSE|EACCES|ENOBUFS|ECONNREFUSED|503 Service Unavailable|handshake failed|closed before ready/.test(String(error))) {
            throw error;
          }
          await new Promise((resolve) => setTimeout(resolve, Math.min(
            250,
            25 * (attempt + 1)
          )));
        }
      }
      throw lastError;
    }));
    existing.push(...opened);
    cursor += opened.length;
    process.stdout.write(`connected ${cursor}/${target}\r`);
    if (intervalMs > 0 && cursor < target) {
      await new Promise((resolve) => setTimeout(resolve, intervalMs));
    }
  }
  process.stdout.write('\n');
}

async function runBroadcast(base, sender, connections, round) {
  const clientId = `capacity-${Date.now()}-${round}-${crypto.randomBytes(3).toString('hex')}`;
  sentClientIds.add(clientId);
  const delivery = waitForDelivery(
    clientId,
    connections.map((connection) => ({ id: connection.userId })),
    15000
  );
  await sendMessage(base, sender, clientId);
  const waiter = await delivery;
  return {
    clientId,
    delivered: waiter.latencies.length,
    missing: waiter.missing.size,
    p50Ms: percentile(waiter.latencies, 0.50),
    p95Ms: percentile(waiter.latencies, 0.95),
    p99Ms: percentile(waiter.latencies, 0.99),
    maxMs: waiter.latencies.length ? Math.max(...waiter.latencies) : null
  };
}

function strictDeliverySummary(connections) {
  const expectedIds = Array.from(sentClientIds);
  const expectedSet = new Set(expectedIds);
  let missing = 0;
  let duplicates = 0;
  let orderViolations = 0;
  let extra = 0;
  let inconsistentConnections = 0;
  for (const connection of connections) {
    let connectionMissing = 0;
    for (const id of expectedIds) {
      if (!connection.received.has(id)) connectionMissing += 1;
    }
    missing += connectionMissing;
    duplicates += connection.duplicateCount;
    orderViolations += connection.orderViolations;
    extra += Array.from(connection.received).filter((id) => !expectedSet.has(id)).length;
    if (connectionMissing || connection.received.size !== expectedIds.length) {
      inconsistentConnections += 1;
    }
  }
  return {
    expectedPerConnection: expectedIds.length,
    connectionsChecked: connections.length,
    missing,
    duplicates,
    orderViolations,
    extra,
    inconsistentConnections,
    pass: missing === 0 && duplicates === 0 && orderViolations === 0
      && extra === 0 && inconsistentConnections === 0
  };
}

async function auditStoredHistory(base, sender) {
  const expected = Array.from(sentClientIds);
  const rows = [];
  let since = 0;
  for (let page = 0; page < 50; page += 1) {
    const url = `${base}/api/chats/${CHAT_ID}/messages`
      + `?since=${since}&limit=500&all=1`;
    const response = await fetch(url, {
      headers: {
        Cookie: `${TOKEN_COOKIE}=${encodeURIComponent(signToken(sender.id))}`,
        'x-device-kind': 'desktop',
        'x-device-id': 'capacity-audit'
      }
    });
    if (!response.ok) {
      return { pass: false, error: `history HTTP ${response.status}` };
    }
    const payload = await response.json();
    const pageRows = Array.isArray(payload?.data?.messages)
      ? payload.data.messages
      : [];
    rows.push(...pageRows);
    const nextSince = pageRows.reduce(
      (max, row) => Math.max(max, Number(row.seq || 0)),
      since
    );
    if (!payload?.data?.hasMore || nextSince <= since) break;
    since = nextSince;
  }
  const ids = new Set();
  const clientIds = new Set();
  let idDuplicates = 0;
  let clientIdDuplicates = 0;
  let orderViolations = 0;
  let lastSeq = 0;
  for (const row of rows) {
    const id = String(row.id || '');
    const clientId = String(row.clientId || '');
    const seq = Number(row.seq || 0);
    if (ids.has(id)) idDuplicates += 1;
    ids.add(id);
    if (clientId) {
      if (clientIds.has(clientId)) clientIdDuplicates += 1;
      clientIds.add(clientId);
    }
    if (seq > 0) {
      if (lastSeq > 0 && seq < lastSeq) orderViolations += 1;
      lastSeq = Math.max(lastSeq, seq);
    }
  }
  const missing = expected.filter((id) => !clientIds.has(id)).length;
  return {
    rows: rows.length,
    expected: expected.length,
    missing,
    idDuplicates,
    clientIdDuplicates,
    orderViolations,
    pass: missing === 0 && idDuplicates === 0
      && clientIdDuplicates === 0 && orderViolations === 0
  };
}

function momentLoadPayload(index) {
  const imageCount = Math.max(0, Math.min(9, Number(arg('moment-image-count', '0')) || 0));
  const targetBytes = Math.max(0, Number(arg('moment-text-bytes', '0')) || 0);
  const images = Array.from(
    { length: imageCount },
    (_, offset) => `/uploads/capacity-moment-${index}-${offset}.jpg`
  );
  let content = `moment storm ${index} · 图片文字高并发`;
  if (targetBytes > 0) {
    const segment = '这是生活圈图片文字混排压测内容，需要验证长段落、九宫格图片和广播在高峰下仍能稳定完成。';
    while (Buffer.byteLength(content, 'utf8') < targetBytes) content += segment;
  }
  return { content, images };
}

async function createMoment(base, author, index) {
  const startedAt = performance.now();
  const payloadBody = momentLoadPayload(index);
  const response = await fetch(`${base}/api/moments`, {
    method: 'POST',
    headers: {
      Cookie: `${TOKEN_COOKIE}=${encodeURIComponent(signToken(author.id))}`,
      'Content-Type': 'application/json',
      'x-device-kind': 'desktop',
      'x-device-id': 'moment-storm'
    },
    body: JSON.stringify(payloadBody)
  });
  const raw = await response.text();
  let payload;
  try {
    payload = raw ? JSON.parse(raw) : {};
  } catch (_) {
    throw new Error(
      `moment create returned invalid JSON HTTP ${response.status}: ${raw.slice(0, 200)}`
    );
  }
  if (!response.ok) {
    throw new Error(`moment create failed HTTP ${response.status}: ${raw.slice(0, 500)}`);
  }
  return {
    id: String(payload?.data?.moment?.id || ''),
    latencyMs: performance.now() - startedAt
  };
}

async function createMomentBulk(base, authors, start, count) {
  const rows = Array.from({ length: count }, (_, offset) => {
    const author = authors[(start + offset) % authors.length];
    const payload = momentLoadPayload(start + offset);
    return {
      authorId: author.id,
      content: payload.content,
      images: payload.images,
      requestId: `capacity-moment-${start + offset}`
    };
  });
  const response = await fetch(`${base}/api/capacity/moments`, {
    method: 'POST',
    headers: {
      Cookie: `${TOKEN_COOKIE}=${encodeURIComponent(signToken(authors[0].id))}`,
      'Content-Type': 'application/json',
      'x-capacity-load-secret': secret
    },
    body: JSON.stringify({ moments: rows })
  });
  const raw = await response.text();
  let payload;
  try {
    payload = raw ? JSON.parse(raw) : {};
  } catch (_) {
    throw new Error(
      `moment bulk returned invalid JSON HTTP ${response.status}: ${raw.slice(0, 200)}`
    );
  }
  if (!response.ok) {
    throw new Error(`moment bulk failed HTTP ${response.status}: ${raw.slice(0, 500)}`);
  }
  return Array.isArray(payload?.data?.ids) ? payload.data.ids : [];
}

async function runMomentStorm(base, authors, viewers, count, concurrency, auditUser,
                              dataDir, bulkSize = 0) {
  const startedAt = Date.now();
  const createStartedAt = Date.now();
  const createLatencies = [];
  const ids = [];
  if (bulkSize > 0) {
    const requests = Math.ceil(count / bulkSize);
    for (let start = 0; start < requests; start += concurrency) {
      const end = Math.min(requests, start + concurrency);
      const batch = await Promise.all(
        Array.from({ length: end - start }, (_, offset) => {
          const requestIndex = start + offset;
          const rowStart = requestIndex * bulkSize;
          const requestStartedAt = performance.now();
          return createMomentBulk(
            base,
            authors,
            rowStart,
            Math.min(bulkSize, count - rowStart)
          ).then((result) => {
            createLatencies.push(performance.now() - requestStartedAt);
            return result;
          });
        })
      );
      batch.forEach((row) => ids.push(...row));
    }
  } else {
    for (let start = 0; start < count; start += concurrency) {
      const end = Math.min(count, start + concurrency);
      const batch = await Promise.all(
        Array.from({ length: end - start }, (_, offset) =>
          createMoment(base, authors[(start + offset) % authors.length], start + offset)
        )
      );
      batch.forEach((row) => {
        createLatencies.push(row.latencyMs);
        if (row.id) ids.push(row.id);
      });
    }
  }
  const createDurationMs = Date.now() - createStartedAt;
  const created = new Set(ids);
  const deliveryStartedAt = Date.now();
  const deadline = Date.now() + 30000;
  while (Date.now() < deadline
         && viewers.some((connection) => (connection.momentUnread || 0) < created.size)) {
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  const deliveryDurationMs = Date.now() - deliveryStartedAt;
  let missing = 0;
  let duplicates = 0;
  let extra = 0;
  let unreadMismatch = 0;
  let eventCountMismatch = 0;
  for (const connection of viewers) {
    if (!connection.momentBatched) {
      for (const id of created) {
        if (!connection.momentIds.has(id)) missing += 1;
      }
      extra += Array.from(connection.momentIds).filter((id) => !created.has(id)).length;
    }
    duplicates += connection.momentDuplicateCount;
    if (connection.momentUnread !== created.size) unreadMismatch += 1;
    if (connection.momentEvents !== created.size) eventCountMismatch += 1;
  }
  const auditStartedAt = Date.now();
  const feedIds = new Set();
  try {
    const base = JSON.parse(fs.readFileSync(path.join(dataDir, 'moments.json'), 'utf8'));
    (Array.isArray(base.moments) ? base.moments : []).forEach((row) => {
      if (row && row.id) feedIds.add(String(row.id));
    });
  } catch (_) {}
  try {
    const lines = fs.readFileSync(path.join(dataDir, 'moments-log.jsonl'), 'utf8')
      .split('\n');
    lines.forEach((line) => {
      if (!line.trim()) return;
      try {
        const record = JSON.parse(line);
        if (record.op === 'delete') feedIds.delete(String(record.id || ''));
        else if (record.moment && record.moment.id) {
          feedIds.add(String(record.moment.id));
        }
      } catch (_) {}
    });
  } catch (_) {}
  const storedMissing = Array.from(created).filter((id) => !feedIds.has(id)).length;
  const auditDurationMs = Date.now() - auditStartedAt;
  const feedStartedAt = Date.now();
  let feedResponse;
  let feed;
  while (Date.now() - feedStartedAt < 30000) {
    feedResponse = await fetch(`${base}/api/moments?page=1&pageSize=20`, {
      headers: {
        Cookie: `${TOKEN_COOKIE}=${encodeURIComponent(signToken(auditUser.id))}`
      }
    });
    feed = await feedResponse.json();
    if (feedResponse.ok) break;
    await new Promise((resolve) => setTimeout(resolve, 1000));
  }
  const feedMoments = Array.isArray(feed?.data?.moments)
    ? feed.data.moments
    : [];
  const feedTotal = Number(feed?.data?.total || 0);
  const feedRecoveryMs = Date.now() - feedStartedAt;
  const momentP99BudgetMs = Math.max(
    50,
    Number(arg('moment-p99-budget-ms', '300'))
  );
  const latencyMs = {
    p50: percentile(createLatencies, 0.5),
    p95: percentile(createLatencies, 0.95),
    p99: percentile(createLatencies, 0.99),
    max: createLatencies.length ? Math.max(...createLatencies) : null
  };
  return {
    mode: 'moment-instant-peak',
    viewers: viewers.length,
    moments: created.size,
    expectedDeliveries: viewers.length * created.size,
    deliveredUnique: viewers.reduce((sum, connection) => sum + connection.momentIds.size, 0),
    missing,
    duplicates,
    extra,
    unreadMismatch,
    eventCountMismatch,
    storedMissing,
    feedStatus: feedResponse.status,
    feedRows: feedMoments.length,
    feedTotal,
    feedRecoveryMs,
    durationMs: Date.now() - startedAt,
    createDurationMs,
    latencyMs,
    p99BudgetMs: momentP99BudgetMs,
    deliveryDurationMs,
    auditDurationMs,
    pass: missing === 0 && duplicates === 0 && extra === 0
      && unreadMismatch === 0 && eventCountMismatch === 0 && storedMissing === 0
      && feedResponse.ok && feedMoments.length === Math.min(20, created.size)
      && feedTotal === created.size
      && latencyMs.p99 <= momentP99BudgetMs
  };
}

async function runWorker() {
  const base = String(process.env.CAPACITY_LOAD_BASE || '');
  const bases = String(process.env.CAPACITY_LOAD_BASES || base)
    .split(',')
    .filter(Boolean);
  const start = Math.max(0, Number(process.env.CAPACITY_LOAD_START) || 0);
  const userStart = Math.max(
    0,
    Number(process.env.CAPACITY_LOAD_USER_START) || 0
  );
  const count = Math.max(1, Number(process.env.CAPACITY_LOAD_COUNT) || 1);
  const batch = Math.max(1, Number(process.env.CAPACITY_LOAD_BATCH) || 200);
  const intervalMs = Math.max(
    0,
    Number(process.env.CAPACITY_LOAD_CONNECT_INTERVAL_MS) || 0
  );
  const hosts = String(process.env.CAPACITY_LOAD_TARGETS || '127.0.0.1')
    .split(',')
    .filter(Boolean);
  const sources = String(process.env.CAPACITY_LOAD_SOURCES || '127.0.0.1')
    .split(',')
    .filter(Boolean);
  if (!base || typeof process.send !== 'function') {
    throw new Error('capacity worker requires an IPC parent and base URL');
  }
  const users = Array.from(
    { length: count },
    (_, index) => account(userStart + start + index)
  );
  const connections = [];
  try {
    await openConnections(
      bases,
      users,
      count,
      connections,
      batch,
      hosts,
      sources,
      start,
      intervalMs
    );
    process.send({ type: 'ready', count, pid: process.pid });
    process.on('message', async (message) => {
      if (!message) return;
      if (message.type === 'probe') {
        const aliveConnections = connections.filter(
          (connection) => connection.ready && !connection.closed
        );
        const alive = aliveConnections.length;
        const closedIds = connections
          .filter((connection) => !connection.ready || connection.closed)
          .map((connection) => connection.userId);
        process.send({
          type: 'alive',
          probeId: message.probeId,
          alive,
          closed: connections.length - alive,
          closedIds
        });
        return;
      }
      if (message.type === 'momentProbe') {
        const eventCounts = connections.map(
          (connection) => Number(connection.momentEvents || 0)
        );
        const unreadCounts = connections.map(
          (connection) => Number(connection.momentUnread || 0)
        );
        process.send({
          type: 'momentProbeResult',
          probeId: message.probeId,
          alive: connections.filter(
            (connection) => connection.ready && !connection.closed
          ).length,
          eventCount: eventCounts.reduce((sum, value) => sum + value, 0),
          unreadSum: unreadCounts.reduce((sum, value) => sum + value, 0),
          duplicateSum: connections.reduce(
            (sum, connection) => sum + Number(connection.momentDuplicateCount || 0),
            0
          ),
          eventMin: eventCounts.length ? Math.min(...eventCounts) : 0,
          eventMax: eventCounts.length ? Math.max(...eventCounts) : 0,
          unreadMin: unreadCounts.length ? Math.min(...unreadCounts) : 0,
          unreadMax: unreadCounts.length ? Math.max(...unreadCounts) : 0
        });
        return;
      }
      if (message.type === 'blackout') {
        const outageId = String(message.outageId || '');
        const closedBefore = connections.filter(
          (connection) => connection.ready && !connection.closed
        ).length;
        connections.forEach((connection) => {
          try { connection.socket.close(); } catch (_) {}
        });
        process.send({
          type: 'blackoutStarted',
          outageId,
          closedBefore,
          count
        });
        await new Promise((resolve) =>
          setTimeout(resolve, Math.max(0, Number(message.durationMs) || 0)));
        connections.length = 0;
        const reconnectStartedAt = Date.now();
        await openConnections(
          bases,
          users,
          count,
          connections,
          batch,
          hosts,
          sources,
          start,
          intervalMs
        );
        const alive = connections.filter(
          (connection) => connection.ready && !connection.closed
        ).length;
        process.send({
          type: 'blackoutRecovered',
          outageId,
          count,
          closedBefore,
          alive,
          reconnectDurationMs: Date.now() - reconnectStartedAt
        });
        return;
      }
      if (message.type !== 'expect') return;
      process.send({ type: 'expecting', clientId: message.clientId });
      const waiter = await waitForDelivery(
        message.clientId,
        users,
        Math.max(1000, Number(message.timeoutMs) || 30000)
      );
      process.send({
        type: 'delivered',
        clientId: message.clientId,
        delivered: waiter.latencies.length,
        missing: waiter.missing.size,
        p99Ms: percentile(waiter.latencies, 0.99),
        maxMs: waiter.latencies.length ? Math.max(...waiter.latencies) : null
      });
    });
    process.on('SIGTERM', () => {
      connections.forEach((connection) => {
        try { connection.socket.close(); } catch (_) {}
      });
    });
  } catch (error) {
    process.send({ type: 'error', error: String(error && error.stack || error) });
    throw error;
  }
}

function waitForChildMessage(record, predicate, timeoutMs, pending) {
  return new Promise((resolve, reject) => {
    const cached = record.messages.findIndex(predicate);
    if (cached >= 0) {
      const [message] = record.messages.splice(cached, 1);
      resolve(message);
      return;
    }
    const key = Symbol('waiter');
    pending.set(key, { record, predicate, resolve, reject });
    const timer = setTimeout(() => {
      pending.delete(key);
      reject(new Error(`worker ${record.worker.pid} message timeout`));
    }, timeoutMs);
    const resolver = pending.get(key);
    resolver.resolve = (message) => {
      clearTimeout(timer);
      pending.delete(key);
      resolve(message);
    };
  });
}

async function runDistributedBroadcast(base, users, workers, pending,
                                        clientId, timeoutMs = 35000,
                                        p99BudgetMs = 5000,
                                        sender = users[0]) {
  sentClientIds.add(clientId);
  const expecting = workers.map((record) =>
    waitForChildMessage(
      record,
      (message) => message.type === 'expecting' && message.clientId === clientId,
      10000,
      pending
    )
  );
  workers.forEach(({ worker }) => worker.send({
    type: 'expect',
    clientId,
    timeoutMs: 30000
  }));
  await Promise.all(expecting);
  await sendMessage(base, sender, clientId);
  const delivered = await Promise.all(workers.map((record) =>
    waitForChildMessage(
      record,
      (message) => message.type === 'delivered' && message.clientId === clientId,
      timeoutMs,
      pending
    )
  ));
  const connected = workers.reduce((sum, record) => sum + record.count, 0);
  const totalDelivered = delivered.reduce(
    (sum, row) => sum + Number(row.delivered || 0),
    0
  );
  const p99 = Math.max(...delivered.map((row) => Number(row.p99Ms) || timeoutMs));
  return {
    clientId,
    expected: connected,
    delivered: totalDelivered,
    deliveryRate: connected ? Number((totalDelivered / connected).toFixed(6)) : 0,
    p99Ms: p99,
    pass: totalDelivered === connected && p99 <= p99BudgetMs
  };
}

async function runMomentBulkStorm(base, users, count, bulkSize, concurrency) {
  const ids = [];
  const requests = Math.ceil(count / bulkSize);
  for (let start = 0; start < requests; start += concurrency) {
    const end = Math.min(requests, start + concurrency);
    const rows = await Promise.all(
      Array.from({ length: end - start }, (_, offset) => {
        const requestIndex = start + offset;
        const rowStart = requestIndex * bulkSize;
        return createMomentBulk(
          base,
          users,
          rowStart,
          Math.min(bulkSize, count - rowStart)
        );
      })
    );
    rows.forEach((row) => ids.push(...row));
  }
  return ids;
}

async function probeMomentWorkers(workers, pending) {
  const probeId = `moment-soak-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`;
  const waiters = workers.map((record) =>
    waitForChildMessage(
      record,
      (message) => message.type === 'momentProbeResult'
        && message.probeId === probeId,
      15000,
      pending
    )
  );
  workers.forEach(({ worker }) => worker.send({ type: 'momentProbe', probeId }));
  const rows = await Promise.all(waiters);
  return {
    alive: rows.reduce((sum, row) => sum + Number(row.alive || 0), 0),
    eventCount: rows.reduce((sum, row) => sum + Number(row.eventCount || 0), 0),
    unreadSum: rows.reduce((sum, row) => sum + Number(row.unreadSum || 0), 0),
    duplicateSum: rows.reduce(
      (sum, row) => sum + Number(row.duplicateSum || 0),
      0
    ),
    eventMin: rows.length ? Math.min(...rows.map((row) => Number(row.eventMin || 0))) : 0,
    eventMax: rows.length ? Math.max(...rows.map((row) => Number(row.eventMax || 0))) : 0,
    unreadMin: rows.length
      ? Math.min(...rows.map((row) => Number(row.unreadMin || 0)))
      : 0,
    unreadMax: rows.length
      ? Math.max(...rows.map((row) => Number(row.unreadMax || 0)))
      : 0
  };
}

async function runDistributed(base, bases, users, serverChildren, workerCount, rounds,
                              holdMs = 0, holdSampleMs = 60000,
                              holdBroadcastMs = 0, p99BudgetMs = 5000,
                              soakMomentBurst = 0,
                              soakMomentBulkSize = 10000,
                              soakMomentConcurrency = 8,
                              soakMomentFanout = 16,
                              holdChaosBurstSize = 0,
                              holdChaosConcurrency = 5,
                              holdChaosSenderCount = 50,
                              holdChaosBurstMs = 300000,
                              holdChaosP99BudgetMs = 5000,
                              blackoutAfterMs = 0,
                              blackoutMs = 5000,
                              blackoutMessages = 0,
                              blackoutMessageConcurrency = 20) {
  const child = serverChildren[0];
  const totalConnections = users.length;
  const perWorker = Math.ceil(totalConnections / workerCount);
  const userStart = Math.max(0, Number(arg('user-start', '0')) || 0);
  const skipWarmup = ['1', 'true', 'yes', 'on'].includes(
    String(arg('skip-warmup', '0')).toLowerCase()
  );
  const sourceMode = String(arg('sources', '127.0.0.1')).toLowerCase();
  const sourcePortsMode = String(
    arg('source-ports', 'assigned')
  ).toLowerCase();
  const sourcePortBase = Math.max(
    1024,
    Math.min(60000, Number(arg('source-port-base', '20000')) || 20000)
  );
  const workers = [];
  const pending = new Map();
  try {
    for (let index = 0; index < workerCount; index += 1) {
      const start = index * perWorker;
      const count = Math.min(perWorker, totalConnections - start);
      if (count <= 0) continue;
      const worker = require('child_process').fork(__filename, [], {
        env: Object.assign({}, process.env, {
          CAPACITY_LOAD_WORKER: '1',
          CAPACITY_LOAD_SECRET: secret,
          CAPACITY_LOAD_BASE: base,
          CAPACITY_LOAD_BASES: bases.join(','),
          CAPACITY_LOAD_START: String(start),
          CAPACITY_LOAD_USER_START: String(userStart),
          CAPACITY_LOAD_COUNT: String(count),
          CAPACITY_LOAD_BATCH: String(
            Math.max(25, Math.min(1000, Number(arg('batch', '100'))))
          ),
          CAPACITY_LOAD_CONNECT_INTERVAL_MS: String(
            Math.max(0, Number(arg('connect-interval-ms', '0')))
          ),
          CAPACITY_LOAD_TARGETS: String(arg('targets', '127.0.0.1')),
          CAPACITY_LOAD_EPHEMERAL_SOURCES:
            sourceMode === 'unique' || sourcePortsMode === 'ephemeral'
              ? '1'
              : '0',
          CAPACITY_LOAD_SOURCE_PORT_BASE: String(sourcePortBase),
          CAPACITY_LOAD_SOURCES: sourceMode === 'unique' || sourceMode === 'worker'
            ? `127.0.0.${index + 2}`
            : String(arg('sources', '127.0.0.1'))
        }),
        stdio: ['ignore', 'inherit', 'inherit', 'ipc']
      });
      const record = { worker, count, messages: [], ready: false };
      worker.on('message', (message) => {
        if (!message) return;
        if (message.type === 'ready') record.ready = true;
        if (message.type === 'error') {
          console.error(
            `capacity worker ${index} failed: ${message.error || 'unknown error'}`
          );
          for (const [key, waiter] of pending.entries()) {
            if (waiter.record !== record) continue;
            waiter.reject(new Error(message.error || 'capacity worker failed'));
            pending.delete(key);
          }
          return;
        }
        for (const [key, waiter] of pending.entries()) {
          if (waiter.record === record && waiter.predicate(message)) {
            waiter.resolve(message);
            pending.delete(key);
            return;
          }
        }
        record.messages.push(message);
        if (record.messages.length > 200) record.messages.shift();
      });
      worker.on('exit', (code, signal) => {
        if (record.ready) return;
        for (const [key, waiter] of pending.entries()) {
          if (waiter.record !== record) continue;
          waiter.reject(new Error(
            `capacity worker exited before ready code=${code} signal=${signal || ''}`
          ));
          pending.delete(key);
        }
      });
      workers.push(record);
    }
    const ready = await Promise.all(workers.map((record) =>
      waitForChildMessage(record, (message) => message.type === 'ready', 600000, pending)
    ));
    const connected = ready.reduce((sum, row) => sum + Number(row.count || 0), 0);
    let warmup = {
      skipped: true,
      expected: connected,
      delivered: connected,
      deliveryRate: 1,
      p99Ms: 0,
      pass: true
    };
    if (!skipWarmup) {
      const warmupClientId = `capacity-warmup-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`;
      warmup = await runDistributedBroadcast(
        base,
        users,
        workers,
        pending,
        warmupClientId,
        35000,
        p99BudgetMs
      );
    }
    console.log(`WARMUP ${JSON.stringify(warmup)}`);
    let momentBurst = null;
    if (soakMomentBurst > 0) {
      const burstStartedAt = Date.now();
      const ids = await runMomentBulkStorm(
        base,
        users,
        soakMomentBurst,
        soakMomentBulkSize,
        soakMomentConcurrency
      );
      const effectiveFanout = effectiveMomentFanout(
        totalConnections,
        soakMomentFanout
      );
      const expectedUnread = soakMomentBurst * effectiveFanout;
      const expectedEvents = soakMomentBurst * (effectiveFanout + 1);
      const expectedFeedTotal = effectiveFanout + 1;
      const deliveryDeadline = Date.now() + 15000;
      let probe = await probeMomentWorkers(workers, pending);
      while (Date.now() < deliveryDeadline
          && probe.unreadSum < expectedUnread) {
        await new Promise((resolve) => setTimeout(resolve, 1000));
        probe = await probeMomentWorkers(workers, pending);
      }
      const deliveryDurationMs = Date.now() - burstStartedAt;
      const feedStartedAt = Date.now();
      let response;
      let feed;
      while (Date.now() - feedStartedAt < 30000) {
        response = await fetch(
          `${base}/api/moments?page=1&pageSize=20`,
          {
            headers: {
              Cookie: `${TOKEN_COOKIE}=${encodeURIComponent(signToken(users[0].id))}`
            }
          }
        );
        feed = await response.json();
        if (response.ok) break;
        await new Promise((resolve) => setTimeout(resolve, 1000));
      }
      const feedMoments = Array.isArray(feed?.data?.moments)
        ? feed.data.moments
        : [];
      momentBurst = {
        requested: soakMomentBurst,
        accepted: ids.length,
        durationMs: Date.now() - burstStartedAt,
        deliveryDurationMs,
        fanout: effectiveFanout,
        expectedEvents,
        expectedUnread,
        probe,
        feedStatus: response.status,
        feedRecoveryMs: Date.now() - feedStartedAt,
        feedRows: feedMoments.length,
        feedTotal: Number(feed?.data?.total || 0),
        pass: ids.length === soakMomentBurst
          && probe.alive === connected
          && probe.eventCount === expectedEvents
          && probe.unreadSum === expectedUnread
          && probe.eventMin === effectiveFanout + 1
          && probe.eventMax === effectiveFanout + 1
          && probe.unreadMin === effectiveFanout
          && probe.unreadMax === effectiveFanout
          && probe.duplicateSum === 0
          && response.ok
          && feedMoments.length <= 20
          && Number(feed?.data?.total || 0) === expectedFeedTotal
      };
      console.log(`SOAK_MOMENT_BURST ${JSON.stringify(momentBurst)}`);
    }
    const memoryBefore = processMemoryMb(child.pid);
    let soak = null;
    let blackout = null;
    if (holdMs > 0) {
      const holdStartedAt = Date.now();
      let minActive = connected;
      let maxClosed = 0;
      let maxMemoryMb = memoryBefore;
      const droppedIds = new Set();
      let sampleIndex = 0;
      let lastBroadcastAt = Date.now();
      let lastChaosAt = Date.now();
      const soakBroadcasts = [];
      const chaosBursts = [];
      const samples = [];
      while (Date.now() - holdStartedAt < holdMs) {
        const remaining = holdMs - (Date.now() - holdStartedAt);
        await new Promise((resolve) =>
          setTimeout(resolve, Math.min(holdSampleMs, remaining))
        );
        sampleIndex += 1;
        const probeId = `soak-${Date.now()}-${sampleIndex}`;
        const probeWaiters = workers.map((record) =>
          waitForChildMessage(
            record,
            (message) => message.type === 'alive' && message.probeId === probeId,
            10000,
            pending
          )
        );
        workers.forEach(({ worker }) => worker.send({ type: 'probe', probeId }));
        const probes = await Promise.all(probeWaiters);
        const alive = probes.reduce((sum, row) => sum + Number(row.alive || 0), 0);
        const closed = probes.reduce((sum, row) => sum + Number(row.closed || 0), 0);
        probes.forEach((row) => {
          (row.closedIds || []).forEach((id) => droppedIds.add(String(id)));
        });
        const serverProcesses = serverChildren.map((server, index) => ({
          index,
          pid: server.pid,
          alive: server.exitCode === null && !server.killed
        }));
        const memoryMb = processMemoryMb(child.pid);
        if (holdBroadcastMs > 0
            && Date.now() - lastBroadcastAt >= holdBroadcastMs) {
          const clientId = `capacity-soak-${Date.now()}-${sampleIndex}-${crypto.randomBytes(3).toString('hex')}`;
          const broadcast = await runDistributedBroadcast(
            base,
            users,
            workers,
            pending,
            clientId,
            35000,
            p99BudgetMs
          );
          soakBroadcasts.push(broadcast);
          lastBroadcastAt = Date.now();
          console.log(`SOAK_BROADCAST ${JSON.stringify(broadcast)}`);
        }
        if (holdChaosBurstSize > 0
            && Date.now() - lastChaosAt >= holdChaosBurstMs) {
          const burstIndex = chaosBursts.length + 1;
          const burstStartedAt = Date.now();
          const broadcasts = [];
          for (
            let start = 0;
            start < holdChaosBurstSize;
            start += holdChaosConcurrency
          ) {
            const batchSize = Math.min(
              holdChaosConcurrency,
              holdChaosBurstSize - start
            );
            broadcasts.push(...await Promise.all(
              Array.from({ length: batchSize }, (_, offset) => {
                const ordinal = start + offset;
                const clientId = `capacity-chaos-${Date.now()}-${burstIndex}-${ordinal}-${crypto.randomBytes(3).toString('hex')}`;
                return runDistributedBroadcast(
                  base,
                  users,
                  workers,
                  pending,
                  clientId,
                  35000,
                  holdChaosP99BudgetMs,
                  users[
                    (burstIndex * holdChaosSenderCount + ordinal)
                      % users.length
                  ]
                );
              })
            ));
          }
          const summary = {
            burst: burstIndex,
            messages: broadcasts.length,
            senders: Math.min(holdChaosSenderCount, broadcasts.length),
            elapsedMs: Date.now() - burstStartedAt,
            expectedDeliveries: connected * broadcasts.length,
            delivered: broadcasts.reduce(
              (sum, row) => sum + row.delivered,
              0
            ),
            missing: broadcasts.reduce(
              (sum, row) => sum + (row.expected - row.delivered),
              0
            ),
            maxP99Ms: Math.max(
              ...broadcasts.map((row) => Number(row.p99Ms) || 0)
            ),
            p99BudgetMs: holdChaosP99BudgetMs,
            pass: broadcasts.every((row) =>
              row.delivered === connected
              && row.deliveryRate === 1
              && row.p99Ms <= holdChaosP99BudgetMs)
          };
          chaosBursts.push({ ...summary, broadcasts });
          lastChaosAt = Date.now();
          console.log(`SOAK_CHAOS_BURST ${JSON.stringify(summary)}`);
        }
        if (blackoutAfterMs > 0
            && !blackout
            && Date.now() - holdStartedAt >= blackoutAfterMs) {
          const outageId = `blackout-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`;
          const outageStartedAt = Date.now();
          const startWaiters = workers.map((record) =>
            waitForChildMessage(
              record,
              (message) => message.type === 'blackoutStarted'
                && message.outageId === outageId,
              15000,
              pending
            )
          );
          workers.forEach(({ worker }) => worker.send({
            type: 'blackout',
            outageId,
            durationMs: blackoutMs
          }));
          const started = await Promise.all(startWaiters);
          const probeId = `blackout-probe-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`;
          sentClientIds.add(probeId);
          const probe = await sendMessageWithRetry(
            bases,
            users[0],
            probeId,
            15000
          );
          const offlineStorm = blackoutMessages > 0
            ? await runOfflineMessageStorm(
              bases,
              users,
              blackoutMessages,
              blackoutMessageConcurrency,
              `blackout-storm-${outageId}`
            )
            : null;
          const recoveryWaiters = workers.map((record) =>
            waitForChildMessage(
              record,
              (message) => message.type === 'blackoutRecovered'
                && message.outageId === outageId,
              180000,
              pending
            )
          );
          const recovered = await Promise.all(recoveryWaiters);
          const recoveredAt = Date.now();
          await new Promise((resolve) => setTimeout(resolve, 500));
          const postRecoveryBroadcast = await runDistributedBroadcast(
            base,
            users,
            workers,
            pending,
            `blackout-recovery-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`,
            35000,
            p99BudgetMs
          );
          blackout = {
            outageId,
            requestedDurationMs: blackoutMs,
            closedBefore: started.reduce(
              (sum, row) => sum + Number(row.closedBefore || 0),
              0
            ),
            reconnected: recovered.reduce(
              (sum, row) => sum + Number(row.alive || 0),
              0
            ),
            recoveryDurationMs: recoveredAt - outageStartedAt,
            workerRecoveryMs: recovered.map((row) =>
              Number(row.reconnectDurationMs || 0)),
            probeId,
            probeBase: probe.base,
            probeAttempts: probe.attempts,
            offlineStorm,
            postRecoveryBroadcast,
            pass: started.reduce(
              (sum, row) => sum + Number(row.closedBefore || 0),
              0
            ) === connected
              && recovered.reduce(
                (sum, row) => sum + Number(row.alive || 0),
                0
              ) === connected
              && (!offlineStorm
                || offlineStorm.count === blackoutMessages)
              && postRecoveryBroadcast.pass
          };
          lastBroadcastAt = Date.now();
          console.log(`SOAK_BLACKOUT ${JSON.stringify(blackout)}`);
        }
        minActive = Math.min(minActive, alive);
        maxClosed = Math.max(maxClosed, closed);
        if (memoryMb != null) maxMemoryMb = Math.max(maxMemoryMb || 0, memoryMb);
        const sample = {
          atMs: Date.now() - holdStartedAt,
          alive,
          closed,
          memoryMb,
          serverProcessesAlive: serverProcesses.filter((row) => row.alive).length
        };
        samples.push(sample);
        console.log(`SOAK ${JSON.stringify(sample)}`);
      }
      soak = {
        durationMs: Date.now() - holdStartedAt,
        connections: connected,
        minActive,
        maxClosed,
        droppedIds: Array.from(droppedIds),
        serverProcessesAfter: serverChildren.map((server, index) => ({
          index,
          pid: server.pid,
          alive: server.exitCode === null && !server.killed
        })),
        memoryBeforeMb: memoryBefore,
        maxMemoryMb,
        broadcastCount: soakBroadcasts.length,
        broadcasts: soakBroadcasts,
        chaosBursts,
        blackout,
        samples
      };
    }
    const results = [];
    for (let round = 0; round < rounds; round += 1) {
      const clientId = `capacity-distributed-${Date.now()}-${round}-${crypto.randomBytes(3).toString('hex')}`;
      results.push(await runDistributedBroadcast(
        base, users, workers, pending, clientId, 35000, p99BudgetMs
      ));
    }
    const stored = blackout ? await auditStoredHistory(base, users[0]) : null;
    const connectionDirectories = await Promise.all(
      bases.map((item) => connectionDirectoryHealth(item))
    );
    const result = {
      isolated: true,
      mode: 'distributed-clients',
      connections: connected,
      workerCount: workers.length,
      rounds,
      storm: results,
      warmup,
      momentBurst,
      soak,
      stored,
      connectionDirectory: connectionDirectories[0] || null,
      connectionDirectories: connectionDirectories.filter(Boolean),
      serverMemoryBeforeMb: memoryBefore,
      serverMemoryAfterMb: processMemoryMb(child.pid),
      pass: results.every((row) => row.pass)
        && warmup.deliveryRate === 1
        && (!momentBurst || momentBurst.pass)
        && (!soak || (
          soak.minActive === connected
          && soak.maxClosed === 0
          && soak.droppedIds.length === 0
          && soak.serverProcessesAfter.every((row) => row.alive)
          && soak.broadcasts.every((row) => row.pass)
          && soak.chaosBursts.every((row) => row.pass)
          && (!soak.blackout || soak.blackout.pass)
          && (!stored || stored.pass)
        ))
    };
    console.log(JSON.stringify(result, null, 2));
    if (!result.pass) process.exitCode = 2;
  } finally {
    workers.forEach(({ worker }) => {
      try { worker.send({ type: 'stop' }); } catch (_) {}
      try { worker.kill(); } catch (_) {}
    });
  }
}

async function reconnectConnection(connection, user, hostCounter) {
  for (let attempt = 0; attempt < 30; attempt += 1) {
    const index = Number(hostCounter.get(connection.sourceHost) || 0);
    hostCounter.set(connection.sourceHost, index + 1);
    const sourcePort = 51000 + (index % 10000);
    const replacement = openSocket(
      connection.base,
      user,
      connection.host,
      connection.sourceHost,
      sourcePort
    );
    try {
      await replacement.readyPromise;
      return replacement;
    } catch (_) {
      try { replacement.socket.close(); } catch (_) {}
      await new Promise((resolve) =>
        setTimeout(resolve, Math.min(500, 30 + attempt * 20)));
    }
  }
  throw new Error('websocket reconnect failed after retries: ' + user.id);
}

async function main() {
  const stages = String(arg('stages', '100,500,1000'))
    .split(',')
    .map(Number)
    .filter((value) => Number.isInteger(value) && value > 0)
    .sort((a, b) => a - b);
  const maxConnections = Math.max(...stages);
  const userStart = Math.max(0, Number(arg('user-start', '0')) || 0);
  const rounds = Math.max(0, Number(arg('rounds', '3')));
  const connectionBatch = Math.max(1, Math.min(1000, Number(arg('batch', '200'))));
  const connectIntervalMs = Math.max(
    0,
    Number(arg('connect-interval-ms', '0'))
  );
  const workerCount = Math.max(0, Number(arg('workers', '0')));
  const serverCount = Math.max(1, Math.min(8, Number(arg('servers', '1'))));
  const realProfiles = ['1', 'true', 'yes', 'on'].includes(
    String(arg('real-profiles', '0')).toLowerCase()
  );
  const groupCount = Math.max(0, Number(arg('groups', '0')));
  const groupMembers = Math.max(0, Number(arg('group-members', '0')));
  const uniqueGroupMembers = ['1', 'true', 'yes', 'on'].includes(
    String(arg('unique-group-members', '0')).toLowerCase()
  );
  const membershipDirectoryEnabled = ['1', 'true', 'yes', 'on'].includes(
    String(arg('membership-directory', '0')).toLowerCase()
  ) || uniqueGroupMembers;
  const directoryGroupMembers = Math.max(
    0,
    Math.min(10000, groupMembers || maxConnections)
  );
  const momentStorm = Math.max(0, Number(arg('moments', '0')));
  const momentConcurrency = Math.max(1, Number(arg('moment-concurrency', '100')));
  const momentBulkSize = Math.max(0, Number(arg('moment-bulk-size', '0')));
  const soakMomentBurst = Math.max(0, Number(arg('soak-moment-burst', '0')));
  const soakMomentBulkSize = Math.max(
    1,
    Number(arg('soak-moment-bulk-size', '10000'))
  );
  const soakMomentConcurrency = Math.max(
    1,
    Number(arg('soak-moment-concurrency', '8'))
  );
  const soakMomentFanout = Math.max(
    1,
    Number(arg('soak-moment-fanout', '16'))
  );
  const momentAuthors = Math.max(0, Number(arg('moment-authors', '0')));
  const targetHosts = String(arg('targets', '127.0.0.1'))
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean);
  const sourceHosts = String(arg('sources', '127.0.0.1'))
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean);
  const reconnectFraction = Math.min(0.2, Math.max(0, Number(arg('reconnect', '0.1'))));
  const skipWarmup = ['1', 'true', 'yes', 'on'].includes(
    String(arg('skip-warmup', '0')).toLowerCase()
  );
  const p99BudgetMs = Math.max(100, Number(arg('p99-budget-ms', '1000')));
  const productionLimits = ['1', 'true', 'yes', 'on'].includes(
    String(arg('production-limits', '0')).toLowerCase()
  );
  process.env.CAPACITY_LOAD_PRODUCTION_LIMITS = productionLimits ? '1' : '0';
  const holdMs = Math.max(0, Number(arg('hold-ms', '0')));
  const holdSampleMs = Math.max(1000, Number(arg('hold-sample-ms', '30000')));
  const holdBroadcastMs = Math.max(0, Number(arg('hold-broadcast-ms', '0')));
  const holdChaosBurstSize = Math.max(
    0,
    Number(arg('hold-chaos-burst-size', '0'))
  );
  const holdChaosConcurrency = Math.max(
    1,
    Number(arg('hold-chaos-concurrency', '5'))
  );
  const holdChaosSenderCount = Math.max(
    1,
    Number(arg('hold-chaos-senders', '50'))
  );
  const holdChaosBurstMs = Math.max(
    1000,
    Number(arg('hold-chaos-burst-ms', '300000'))
  );
  const holdChaosP99BudgetMs = Math.max(
    100,
    Number(arg('hold-chaos-p99-budget-ms', '5000'))
  );
  const blackoutAfterMs = Math.max(
    0,
    Number(arg('blackout-after-ms', '0'))
  );
  const blackoutMs = Math.max(
    0,
    Number(arg('blackout-ms', '5000'))
  );
  const blackoutMessages = Math.max(
    0,
    Number(arg('blackout-messages', '0'))
  );
  const blackoutMessageConcurrency = Math.max(
    1,
    Number(arg('blackout-message-concurrency', '20'))
  );
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-capacity-load-'));
  const serverBasePort = serverCount > 1
    ? await freePortBlock(serverCount)
    : await freePort();
  const serverPorts = Array.from(
    { length: serverCount },
    (_, index) => serverBasePort + index * 100
  );
  const bases = serverPorts.map((port) => `http://127.0.0.1:${port}`);
  const base = bases[0];
  const logs = [];
  activeLogs = logs;
  const users = Array.from(
    { length: maxConnections },
    (_, index) => account(userStart + index, realProfiles)
  );
  const connections = [];
  const children = [];
  const childExits = [];

  try {
    fs.mkdirSync(path.join(dataDir, 'messages'), { recursive: true });
    fs.writeFileSync(path.join(dataDir, 'secret.key'), secret, 'utf8');
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({ users }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'friendships.json'), JSON.stringify({
      friendships: capacityFriendships(
        users,
        momentStorm,
        momentAuthors,
        soakMomentBurst,
        soakMomentFanout
      )
    }), 'utf8');
    const profileMemberIds = users.map((user) => user.id);
    const uniqueMemberId = (group, member) =>
      `u_group_${String(group).padStart(5, '0')}_${String(member).padStart(5, '0')}`;
    const previewForGroup = (index) => {
      if (!membershipDirectoryEnabled) {
        return profileMemberIds.slice(
          0,
          Math.min(maxConnections, groupMembers || maxConnections)
        );
      }
      return Array.from(
        { length: Math.min(64, directoryGroupMembers) },
        (_, member) => uniqueGroupMembers
          ? uniqueMemberId(index, member)
          : profileMemberIds[member]
      ).filter(Boolean);
    };
    const profileGroups = Array.from({ length: groupCount }, (_, index) => {
      const memberIds = previewForGroup(index);
      return {
        id: `c_capacity_profile_${index}`,
        type: 'group',
        name: `Capacity Group ${index}`,
        avatar: realProfiles ? `/uploads/group-capacity-${index}.jpg` : '',
        memberIds,
        memberIdsTruncated: membershipDirectoryEnabled
          && memberIds.length < directoryGroupMembers,
        membershipDirectory: membershipDirectoryEnabled,
        memberCount: membershipDirectoryEnabled
          ? directoryGroupMembers
          : memberIds.length,
        ownerId: users[0].id,
        seq: 0,
        createdAt: '2026-01-01T00:00:00.000Z',
        pinnedFor: [],
        mutedFor: [],
        muteMembers: [],
        aliases: {}
      };
    });
    const capacityMemberIds = membershipDirectoryEnabled
      ? profileMemberIds.slice(0, 64)
      : users.map((user) => user.id);
    fs.writeFileSync(path.join(dataDir, 'chats.json'), JSON.stringify({
      chats: [{
        id: CHAT_ID,
        type: 'group',
        name: `${maxConnections} capacity load`,
        avatar: '',
        memberIds: capacityMemberIds,
        memberIdsTruncated: membershipDirectoryEnabled
          && capacityMemberIds.length < users.length,
        membershipDirectory: membershipDirectoryEnabled,
        memberCount: users.length,
        ownerId: users[0].id,
        seq: 0,
        createdAt: '2026-01-01T00:00:00.000Z',
        pinnedFor: [],
        mutedFor: [],
        muteMembers: [],
        aliases: {}
      }].concat(profileGroups)
    }), 'utf8');
    let membershipSetupMs = 0;
    const membershipDatabaseFile = path.join(
      dataDir,
      'group-memberships.sqlite3'
    );
    if (membershipDirectoryEnabled) {
      const setupStartedAt = Date.now();
      const membershipDatabase = new GroupMembershipDatabase({
        file: membershipDatabaseFile
      });
      try {
        membershipDatabase.replaceGroup(CHAT_ID, profileMemberIds);
        for (let index = 0; index < groupCount; index += 1) {
          const members = Array.from(
            { length: directoryGroupMembers },
            (_, member) => uniqueGroupMembers
              ? uniqueMemberId(index, member)
              : profileMemberIds[member]
          ).filter(Boolean);
          membershipDatabase.replaceGroup(
            `c_capacity_profile_${index}`,
            members
          );
        }
      } finally {
        membershipDatabase.close();
      }
      membershipSetupMs = Date.now() - setupStartedAt;
    }
    fs.writeFileSync(path.join(dataDir, 'security.json'), JSON.stringify({
      sliderLogin: 0
    }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'risk-config.json'), JSON.stringify({
      enabled: false
    }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'ui.json'), JSON.stringify({
      multiDevice: 1
    }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'im.json'), JSON.stringify({
      allowStranger: true,
      maxGroupMembers: Math.max(10000, maxConnections)
    }), 'utf8');

    for (let serverId = 0; serverId < serverCount; serverId += 1) {
      const child = spawn(process.execPath, ['server.js'], {
        cwd: SERVER_DIR,
        env: Object.assign({}, process.env, {
          DATA_DIR: dataDir,
          PORT: String(serverPorts[serverId]),
          HOST: targetHosts.length > 1 ? '0.0.0.0' : '127.0.0.1',
          TURN_PORT: String(await freePort()),
          CHRIS_LOCAL_ONLY: '1',
          ALLOW_PLAIN_WS: '1',
          LISTEN_BACKLOG: '8192',
          AML_RUNTIME_ENABLED: '0',
          DISABLE_STARTUP_BOT_BACKFILL: '1',
          MESSAGE_RELIABILITY_ENABLED: '1',
          GROUP_MEMBERSHIP_ENABLED: membershipDirectoryEnabled ? '1' : '0',
          GROUP_MEMBERSHIP_DATABASE: membershipDatabaseFile,
          CONNECTION_DIRECTORY_SHADOW: '1',
          CONNECTION_GATEWAY_ID: `capacity-gw-${serverId}`,
          CONNECTION_DIRECTORY_MAX: String(maxConnections + 1000),
          CONNECTION_DIRECTORY_TTL_MS: '45000',
          SHARD_COUNT: String(serverCount),
          SHARD_BASE_PORT: String(serverBasePort),
          SHARD_RUNTIME_BASE_PORT: String(serverBasePort),
          SHARD_ID: String(serverId),
          // Extreme-load mode keeps these limits high. Production-limit mode
          // omits them so the server enforces its deployed defaults.
          ...(productionLimits ? {} : {
            WS_MAX_PER_IP: String(maxConnections + 1000),
            WS_NEW_PER_SEC: String(maxConnections + 1000),
            API_MAX_PER_WINDOW: String(Math.max(1_000_000, maxConnections * 1000)),
            MSG_MAX_PER_WINDOW: String(Math.max(1_000_000, maxConnections * 1000)),
          GLOBAL_MSG_PER_SEC: '1000000',
          LARGE_GROUP_BROADCAST_BATCH: String(
            Math.max(4096, Math.min(20000, Math.ceil(maxConnections / 4)))
          ),
          MOMENT_MAX_PER_MINUTE: '1000000',
            MOMENT_MAX_PER_DAY: '1000000'
          })
        }),
        stdio: ['ignore', 'pipe', 'pipe'],
        windowsHide: true
      });
      try {
        os.setPriority(
          child.pid,
          os.constants.priority.PRIORITY_HIGH
        );
      } catch (_) {}
      child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
      child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
      child.on('exit', (code, signal) => {
        logs.push(`[capacity server ${serverId} exited] code=${code} signal=${signal || ''}\n`);
      });
      children.push(child);
      childExits.push(new Promise((resolve) =>
        child.once('exit', resolve)));
    }
    await Promise.all(children.map((child, index) =>
      waitForHealth(bases[index], child, logs)
    ));
    if (productionLimits || soakMomentBurst > 0) {
      await Promise.all(bases.map((url) => waitForRuntimeNormal(url, 60000)));
    }
    const child = children[0];
    if (momentStorm > 0) {
      const inboxPeak = momentAuthors > 0;
      const authors = inboxPeak
        ? users.slice(1, 1 + momentAuthors)
        : [users[0]];
      const viewers = inboxPeak ? [users[0]] : users.slice(1);
      await openConnections(
        bases,
        viewers,
        viewers.length,
        connections,
        connectionBatch,
        targetHosts,
        sourceHosts,
        0,
        connectIntervalMs
      );
      await new Promise((resolve) => setTimeout(resolve, 800));
      const result = await runMomentStorm(
        base,
        authors,
        connections,
        momentStorm,
        momentConcurrency,
        users[0],
        dataDir,
        momentBulkSize
      );
      console.log(JSON.stringify({
        isolated: true,
        serverCount,
        serverMemoryMb: processMemoryMb(child.pid),
        ...result
      }, null, 2));
      if (process.env.MOMENTS_FEED_PROFILE === '1') {
        console.log(activeLogs.join('').split('\n')
          .filter((line) => line.includes('[朋友圈读性能]'))
          .join('\n'));
      }
      if (!result.pass) process.exitCode = 2;
      return;
    }
    if (workerCount > 1) {
      await runDistributed(
        base,
        bases,
        users,
        children,
        workerCount,
        Math.max(0, Number(arg('rounds', '3'))),
        holdMs,
        holdSampleMs,
        holdBroadcastMs,
        p99BudgetMs,
        soakMomentBurst,
        soakMomentBulkSize,
        soakMomentConcurrency,
        soakMomentFanout,
        holdChaosBurstSize,
        holdChaosConcurrency,
        holdChaosSenderCount,
        holdChaosBurstMs,
        holdChaosP99BudgetMs,
        blackoutAfterMs,
        blackoutMs,
        blackoutMessages,
        blackoutMessageConcurrency
      );
      return;
    }

    const results = [];
    for (const target of stages) {
      const startedAt = Date.now();
      await openConnections(
        bases,
        users,
        target,
        connections,
        connectionBatch,
        targetHosts,
        sourceHosts,
        0,
        connectIntervalMs
      );
      await new Promise((resolve) => setTimeout(resolve, serverCount > 1 ? 1600 : 500));
      const active = connections.filter((connection) =>
        connection.ready && !connection.closed
      );
      if (holdMs > 0) {
        const holdStartedAt = Date.now();
        let minActive = active.length;
        let maxClosed = 0;
        let maxMemoryMb = processMemoryMb(child.pid);
        let lastBroadcastAt = Date.now();
        let lastChaosAt = Date.now();
        const soakBroadcasts = [];
        const chaosBursts = [];
        const samples = [];
        while (Date.now() - holdStartedAt < holdMs) {
          await new Promise((resolve) =>
            setTimeout(resolve, Math.min(holdSampleMs,
              holdMs - (Date.now() - holdStartedAt)))
          );
          const alive = connections.filter((connection) =>
            connection.ready && !connection.closed
          ).length;
          const closed = connections.length - alive;
          const memoryMb = processMemoryMb(child.pid);
          if (holdBroadcastMs > 0
              && Date.now() - lastBroadcastAt >= holdBroadcastMs) {
            const broadcast = await runBroadcast(
              base,
              users[0],
              active,
              `soak-${samples.length + 1}`
            );
            soakBroadcasts.push(broadcast);
            lastBroadcastAt = Date.now();
            console.log(`SOAK_BROADCAST ${JSON.stringify(broadcast)}`);
          }
          if (holdChaosBurstSize > 0
              && Date.now() - lastChaosAt >= holdChaosBurstMs) {
            const burstIndex = chaosBursts.length + 1;
            const burstStartedAt = Date.now();
            const broadcasts = [];
            for (
              let start = 0;
              start < holdChaosBurstSize;
              start += holdChaosConcurrency
            ) {
              const batchSize = Math.min(
                holdChaosConcurrency,
                holdChaosBurstSize - start
              );
              broadcasts.push(...await Promise.all(
                Array.from({ length: batchSize }, (_, offset) => {
                  const ordinal = start + offset;
                  const sender = users[
                    (burstIndex * holdChaosSenderCount + ordinal)
                      % users.length
                  ];
                  return runBroadcast(
                    base,
                    sender,
                    active,
                    `chaos-${burstIndex}-${ordinal}`
                  );
                })
              ));
            }
            const summary = {
              burst: burstIndex,
              messages: broadcasts.length,
              senders: Math.min(
                holdChaosSenderCount,
                broadcasts.length
              ),
              elapsedMs: Date.now() - burstStartedAt,
              expectedDeliveries: active.length * broadcasts.length,
              delivered: broadcasts.reduce(
                (sum, row) => sum + row.delivered,
                0
              ),
              missing: broadcasts.reduce(
                (sum, row) => sum + row.missing,
                0
              ),
              maxP95Ms: Math.max(
                ...broadcasts.map((row) => Number(row.p95Ms) || 0)
              ),
              maxP99Ms: Math.max(
                ...broadcasts.map((row) => Number(row.p99Ms) || 0)
              ),
              p99BudgetMs: holdChaosP99BudgetMs,
              pass: broadcasts.every((row) =>
                row.delivered === target
                && row.missing === 0
                && Number(row.p99Ms) <= holdChaosP99BudgetMs)
            };
            chaosBursts.push({ ...summary, broadcasts });
            lastChaosAt = Date.now();
            console.log(`SOAK_CHAOS_BURST ${JSON.stringify(summary)}`);
          }
          minActive = Math.min(minActive, alive);
          maxClosed = Math.max(maxClosed, closed);
          if (memoryMb != null) maxMemoryMb = Math.max(maxMemoryMb || 0, memoryMb);
          samples.push({
            atMs: Date.now() - holdStartedAt,
            alive,
            closed,
            memoryMb
          });
        }
        const soak = {
          durationMs: Date.now() - holdStartedAt,
          connections: target,
          minActive,
          maxClosed,
          maxMemoryMb,
          broadcasts: soakBroadcasts,
          chaosBursts,
          samples,
          pass: minActive === target && maxClosed === 0
            && soakBroadcasts.every((row) =>
              row.delivered === target
              && row.missing === 0
              && Number(row.p99Ms) <= p99BudgetMs)
            && chaosBursts.every((row) => row.pass)
        };
        console.log(JSON.stringify({ type: 'long-connection-soak', ...soak }));
        if (!soak.pass) throw new Error('long-connection soak failed: '
          + JSON.stringify(soak));
      }
      active.forEach((connection) => {
        connection.received.clear();
        connection.duplicateCount = 0;
        connection.orderViolations = 0;
        connection.lastSeq = 0;
      });
      sentClientIds.clear();
      const memoryBefore = processMemoryMb(child.pid);
      const broadcasts = [];
      for (let round = 0; round < rounds; round += 1) {
        broadcasts.push(await runBroadcast(base, users[0], active, round));
      }

      const reconnectCount = Math.max(0, Math.round(active.length * reconnectFraction));
      if (reconnectCount > 0) {
        const reconnecting = active.slice(0, reconnectCount);
        reconnecting.forEach((connection) => connection.socket.close());
        await new Promise((resolve) => setTimeout(resolve, 250));
        const hostCounter = new Map();
        const replacements = await Promise.all(reconnecting.map((connection) => {
          const user = users.find((row) => row.id === connection.userId);
          return reconnectConnection(connection, user, hostCounter);
        }));
        for (let index = 0; index < active.length; index += 1) {
          if (active[index].closed) active[index] = replacements.shift();
        }
      }
      const reconnectBroadcast = await runBroadcast(base, users[0], active, 99);
      const strict = reconnectCount === 0 ? strictDeliverySummary(active) : null;
      const stored = reconnectCount === 0
        ? await auditStoredHistory(base, users[0])
        : null;
      const expected = active.length * (rounds + 1);
      const delivered = broadcasts.reduce((sum, row) => sum + row.delivered, 0)
        + reconnectBroadcast.delivered;
      const p99s = broadcasts.map((row) => row.p99Ms || 15000)
        .concat([reconnectBroadcast.p99Ms || 15000]);
      const stage = {
        connections: active.length,
        closedConnections: connections.filter((connection) => connection.closed)
          .slice(0, 20)
          .map((connection) => ({
            userId: connection.userId,
            code: connection.closeCode,
            reason: connection.closeReason
          })),
        connectDurationMs: Date.now() - startedAt,
        rounds: rounds + 1,
        reconnectCount,
        expectedDeliveries: expected,
        delivered,
        deliveryRate: expected ? Number((delivered / expected).toFixed(6)) : 0,
        p99Ms: Math.max(...p99s),
        p99BudgetMs,
        broadcasts,
        reconnectBroadcast,
        strict,
        stored,
        realProfiles,
        groupCount,
        groupMemberships: groupCount * (
          membershipDirectoryEnabled
            ? directoryGroupMembers
            : Math.min(maxConnections, groupMembers || maxConnections)
        ),
        uniqueGroupMembers,
        membershipDirectoryEnabled,
        directoryGroupMembers,
        membershipSetupMs,
        membershipDatabaseFile,
        serverMemoryBeforeMb: memoryBefore,
        serverMemoryAfterMb: processMemoryMb(child.pid)
      };
      stage.pass = stage.deliveryRate >= 0.999 && stage.p99Ms <= p99BudgetMs
        && stage.connections === target && (!strict || strict.pass)
        && (!stored || stored.pass);
      results.push(stage);
      console.log(JSON.stringify(stage));
      if (!stage.pass) break;
    }

    const passed = results.length === stages.length && results.every((row) => row.pass);
    console.log(JSON.stringify({
      isolated: true,
      dataDir,
      serverCount,
      realProfiles,
      groupCount,
      groupMemberships: groupCount * (
        membershipDirectoryEnabled
          ? directoryGroupMembers
          : Math.min(maxConnections, groupMembers || maxConnections)
      ),
      uniqueGroupMembers,
      membershipDirectoryEnabled,
      directoryGroupMembers,
      membershipSetupMs,
      membershipDatabaseFile,
      stages,
      passed,
      results
    }, null, 2));
    if (!passed) process.exitCode = 2;
  } finally {
    connections.forEach((connection) => {
      try { connection.socket.close(); } catch (_) {}
    });
    children.forEach((child) => {
      if (child && child.exitCode === null) child.kill();
    });
    await Promise.race([
      Promise.all(childExits),
      new Promise((resolve) => setTimeout(resolve, 5000))
    ]);
    try {
      fs.rmSync(dataDir, {
        recursive: true,
        force: true,
        maxRetries: 10,
        retryDelay: 100
      });
    } catch (error) {
      console.error(
        `capacity temporary-directory cleanup failed: ${error.message}`
      );
    }
  }
}

const entry = process.env.CAPACITY_LOAD_WORKER === '1' ? runWorker : main;
entry().catch((error) => {
  console.error(error.stack || error);
  if (activeLogs.length) {
    console.error('--- isolated server log tail ---');
    console.error(activeLogs.join('').split('\n').slice(-120).join('\n'));
  }
  process.exitCode = 1;
});
