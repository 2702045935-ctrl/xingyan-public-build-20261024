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
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-ws-keepalive-'));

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

function token(userId, secret) {
  const payload = Buffer.from(JSON.stringify({
    sub: userId,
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
      id: 'u_ws_keepalive',
      username: 'ws_keepalive',
      nickname: 'Keepalive',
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

async function ready(socket) {
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('ready timeout')), 5000);
    socket.addEventListener('message', (event) => {
      let data = null;
      try { data = JSON.parse(String(event.data || '{}')); } catch (_) {}
      if (data && data.type === 'ready') {
        clearTimeout(timer);
        resolve();
      }
    });
    socket.addEventListener('error', () => {
      clearTimeout(timer);
      reject(new Error('websocket error'));
    }, { once: true });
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
      WS_IDLE_TIMEOUT_MS: '1200',
      WS_PING_INTERVAL_MS: '400'
    }),
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true
  });
  let socket = null;
  try {
    await waitForHealth('http://127.0.0.1:' + port, child);
    socket = new WebSocket(
      'ws://127.0.0.1:' + port + '/?token='
        + encodeURIComponent(token('u_ws_keepalive', secret))
    );
    await ready(socket);
    await new Promise((resolve) => setTimeout(resolve, 2600));
    assert.strictEqual(
      socket.readyState,
      WebSocket.OPEN,
      'idle websocket must remain open through server ping/pong'
    );
    const payload = await (await fetch(
      'http://127.0.0.1:' + port + '/api/health'
    )).json();
    assert.ok(payload.data.websocket.pingRuns >= 2);
    assert.strictEqual(payload.data.websocket.sockets, 1);
    assert.strictEqual(payload.data.websocket.pongedLastPing, 1);
    assert.strictEqual(payload.data.websocket.awaitingPong, 0);
    assert.ok(payload.data.websocket.lastPongAt > 0);
    console.log('websocket-keepalive: passed');
  } finally {
    try { if (socket) socket.close(); } catch (_) { /* best effort */ }
    if (child.exitCode == null) child.kill('SIGTERM');
    await new Promise((resolve) => setTimeout(resolve, 300));
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
