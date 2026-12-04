'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const ROOT = path.resolve(__dirname, '..', '..');
const SERVER_DIR = path.resolve(__dirname, '..');
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-cell-drain-'));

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

function token(str, secret) {
  const payload = Buffer.from(JSON.stringify({
    sub: 'u_drain',
    v: 0,
    exp: Date.now() + 3600000,
    k: 'desktop'
  })).toString('base64url');
  return payload + '.' + crypto.createHmac('sha256', secret)
    .update(payload).digest('base64url');
}

function writeData(secret) {
  const dataDir = path.join(root, 'data');
  fs.mkdirSync(path.join(dataDir, 'messages'), { recursive: true });
  fs.writeFileSync(path.join(dataDir, 'secret.key'), secret, 'utf8');
  fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
    users: [{
      id: 'u_drain',
      username: 'drain',
      nickname: 'Drain',
      avatar: '',
      bio: '',
      phone: '',
      gender: 'secret',
      balance: 0,
      transferLimit: 20000,
      salt: '',
      passwordHash: '',
      createdAt: '2026-01-01T00:00:00.000Z',
      tokenVersion: 0,
      phoneSession: 0
    }]
  }), 'utf8');
  return dataDir;
}

async function waitForHealth(base, child) {
  for (let attempt = 0; attempt < 80; attempt += 1) {
    if (child.exitCode != null) throw new Error('server exited before health');
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) {
      // Retry while startup initializes.
    }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('server health timeout');
}

async function waitReady(socket) {
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('ready timeout')), 5000);
    socket.addEventListener('message', (event) => {
      let row = null;
      try { row = JSON.parse(String(event.data || '{}')); } catch (_) {}
      if (row && row.type === 'ready') {
        clearTimeout(timer);
        resolve();
      }
    });
  });
}

async function main() {
  const port = await freePort();
  const turnPort = await freePort();
  const secret = crypto.randomBytes(32).toString('hex');
  const dataDir = writeData(secret);
  const child = spawn(process.execPath, [path.join(SERVER_DIR, 'server.js')], {
    cwd: ROOT,
    env: Object.assign({}, process.env, {
      DATA_DIR: dataDir,
      PORT: String(port),
      TURN_PORT: String(turnPort),
      CHRIS_LOCAL_ONLY: '1',
      DISABLE_STARTUP_BOT_BACKFILL: '1',
      CELL_DRAIN_GRACE_MS: '300'
    }),
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true
  });
  const exited = new Promise((resolve) => child.once('exit', resolve));
  const base = 'http://127.0.0.1:' + port;
  let socket = null;
  try {
    await waitForHealth(base, child);
    socket = new WebSocket(
      'ws://127.0.0.1:' + port + '/?token='
        + encodeURIComponent(token('u_drain', secret))
    );
    await waitReady(socket);
    const drainNotice = new Promise((resolve) => {
      socket.addEventListener('message', (event) => {
        try {
          const row = JSON.parse(String(event.data || '{}'));
          if (row.type === 'server-drain') resolve(row);
        } catch (_) {}
      });
    });
    const closed = new Promise((resolve) => {
      socket.addEventListener('close', (event) => resolve(event), { once: true });
    });
    const response = await fetch(base + '/__shard/drain', {
      method: 'POST',
      headers: { 'X-Shard-Relay': secret }
    });
    assert.strictEqual(response.status, 200);
    const notice = await Promise.race([
      drainNotice,
      new Promise((_, reject) =>
        setTimeout(() => reject(new Error('drain notice timeout')), 3000))
    ]);
    assert.ok(Number(notice.retryAfterMs) >= 250);
    const health = await waitForDraining(base);
    assert.strictEqual(health.data.draining, true);
    assert.strictEqual(health.data.readiness.ready, false);
    assert.ok(health.data.readiness.alerts.some((alert) =>
      alert.code === 'cell-draining'));
    await Promise.race([
      closed,
      new Promise((_, reject) =>
        setTimeout(() => reject(new Error('socket close timeout')), 3000))
    ]);
    await Promise.race([
      exited,
      new Promise((_, reject) =>
        setTimeout(() => reject(new Error('process exit timeout')), 5000))
    ]);
    console.log('graceful-cell-drain: passed');
  } finally {
    try { if (socket) socket.close(); } catch (_) { /* best effort */ }
    if (child.exitCode == null) child.kill('SIGTERM');
    await new Promise((resolve) => setTimeout(resolve, 300));
    fs.rmSync(root, { recursive: true, force: true });
  }
}

async function waitForDraining(base) {
  for (let attempt = 0; attempt < 20; attempt += 1) {
    try {
      const payload = await (await fetch(base + '/api/health')).json();
      if (payload.data && payload.data.draining === true) return payload;
    } catch (_) {
      // The server may finish draining while polling.
    }
    await new Promise((resolve) => setTimeout(resolve, 25));
  }
  throw new Error('draining health state timeout');
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
