'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const SERVER_DIR = path.resolve(__dirname, '..');
const SECRET = crypto.randomBytes(32).toString('hex');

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

function token(userId) {
  const payload = Buffer.from(JSON.stringify({
    sub: userId,
    v: 0,
    exp: Date.now() + 60 * 60 * 1000,
    k: 'desktop'
  })).toString('base64url');
  const signature = crypto.createHmac('sha256', SECRET).update(payload).digest('base64url');
  return `${payload}.${signature}`;
}

function user(index) {
  return {
    id: `u_breaker_${index}`,
    username: `breaker_${index}`,
    nickname: `Breaker ${index}`,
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
}

async function waitForHealth(base, child, logs) {
  for (let attempt = 0; attempt < 160; attempt += 1) {
    if (child.exitCode !== null) {
      throw new Error(`server exited before health check:\n${logs.join('')}`);
    }
    try {
      if ((await fetch(`${base}/api/health`)).ok) return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error(`server health timeout:\n${logs.join('')}`);
}

async function request(base, options) {
  const headers = Object.assign({
    'x-device-kind': 'desktop',
    'x-device-id': 'production-breaker-test'
  }, options.headers || {});
  if (options.ip) {
    headers['cf-connecting-ip'] = options.ip;
    headers['x-forwarded-proto'] = 'https';
  }
  if (options.userId) {
    headers.Cookie = `chris_chat_session=${encodeURIComponent(token(options.userId))}`;
  }
  if (options.body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + options.path, {
    method: options.method || 'GET',
    headers,
    body: options.body === undefined ? undefined : JSON.stringify(options.body)
  });
  const text = await response.text();
  let data = {};
  try {
    data = text ? JSON.parse(text) : {};
  } catch (_) {
    data = { raw: text };
  }
  return { status: response.status, data, headers: response.headers };
}

function upgrade(base, userId, ip) {
  const url = new URL(base);
  const socket = net.createConnection({
    host: '127.0.0.1',
    port: Number(url.port)
  });
  const key = crypto.randomBytes(16).toString('base64');
  return new Promise((resolve, reject) => {
    let buffer = '';
    const timer = setTimeout(() => {
      socket.destroy();
      reject(new Error('websocket upgrade timeout'));
    }, 5000);
    socket.setNoDelay(true);
    socket.once('connect', () => {
      socket.write([
        `GET /?token=${encodeURIComponent(token(userId))} HTTP/1.1`,
        `Host: 127.0.0.1:${url.port}`,
        'Upgrade: websocket',
        'Connection: Upgrade',
        `Sec-WebSocket-Key: ${key}`,
        'Sec-WebSocket-Version: 13',
        'X-Device-Kind: desktop',
        'X-Device-Id: production-breaker-test',
        `CF-Connecting-IP: ${ip}`,
        '',
        ''
      ].join('\r\n'));
    });
    socket.on('data', (chunk) => {
      buffer += chunk.toString('utf8');
      const marker = buffer.indexOf('\r\n\r\n');
      if (marker < 0) return;
      clearTimeout(timer);
      const status = Number((buffer.split('\r\n')[0].match(/\s(\d{3})\s/) || [])[1]);
      resolve({ status, socket });
    });
    socket.on('error', (error) => {
      clearTimeout(timer);
      reject(error);
    });
  });
}

async function closeWebSocket(socket) {
  if (!socket || socket.destroyed) return;
  const payload = Buffer.from([0x03, 0xe8]);
  const mask = crypto.randomBytes(4);
  const frame = Buffer.alloc(6 + payload.length);
  frame[0] = 0x88;
  frame[1] = 0x80 | payload.length;
  mask.copy(frame, 2);
  for (let index = 0; index < payload.length; index += 1) {
    frame[6 + index] = payload[index] ^ mask[index % 4];
  }
  await new Promise((resolve) => {
    const timer = setTimeout(resolve, 2000);
    socket.once('close', () => {
      clearTimeout(timer);
      resolve();
    });
    socket.write(frame);
  });
  socket.destroy();
}

async function withServer(extraEnv, run) {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-breaker-'));
  const port = await freePort();
  const base = `http://127.0.0.1:${port}`;
  const logs = [];
  let child;
  try {
    const users = [user(0), user(1)];
    fs.mkdirSync(path.join(dataDir, 'messages'), { recursive: true });
    fs.writeFileSync(path.join(dataDir, 'secret.key'), SECRET, 'utf8');
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({ users }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'friendships.json'), JSON.stringify({
      friendships: []
    }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'chats.json'), JSON.stringify({
      chats: [{
        id: 'c_breaker',
        type: 'group',
        name: 'breaker test',
        avatar: '',
        memberIds: users.map((row) => row.id),
        ownerId: users[0].id,
        seq: 0,
        createdAt: '2026-01-01T00:00:00.000Z',
        pinnedFor: [],
        mutedFor: [],
        muteMembers: [],
        aliases: {}
      }]
    }), 'utf8');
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
      maxGroupMembers: 10000
    }), 'utf8');

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        PORT: String(port),
        TURN_PORT: String(await freePort()),
        CHRIS_LOCAL_ONLY: '1',
        ALLOW_PLAIN_WS: '1',
        AML_RUNTIME_ENABLED: '0',
        DISABLE_STARTUP_BOT_BACKFILL: '1',
        MESSAGE_RELIABILITY_ENABLED: '0'
      }, extraEnv),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitForHealth(base, child, logs);
    try {
      await run(base, users);
    } catch (error) {
      error.message += `\nserver logs:\n${logs.join('')}`;
      throw error;
    }
  } finally {
    if (child && child.exitCode === null) child.kill();
    await new Promise((resolve) => setTimeout(resolve, 200));
    try {
      fs.rmSync(dataDir, { recursive: true, force: true });
    } catch (_) {}
  }
}

async function testApiWindow() {
  await withServer({
    API_MAX_PER_WINDOW: '3',
    WS_MAX_PER_IP: '100',
    WS_NEW_PER_SEC: '100'
  }, async (base) => {
    const ip = '198.51.100.10';
    for (let index = 0; index < 3; index += 1) {
      const response = await request(base, { path: '/api/health', ip });
      assert.strictEqual(response.status, 200,
        `API request ${index + 1}: ${JSON.stringify(response.data)}`);
    }
    let response = await request(base, { path: '/api/health', ip });
    assert.strictEqual(response.status, 429,
      `API budget must open the breaker: ${JSON.stringify(response.data)}`);
    await new Promise((resolve) => setTimeout(resolve, 10250));
    response = await request(base, { path: '/api/health', ip });
    assert.strictEqual(response.status, 200,
      `API breaker must recover after its window: ${JSON.stringify(response.data)}`);
  });
}

async function testWebSocketCountAndRelease() {
  await withServer({
    WS_MAX_PER_IP: '1',
    WS_NEW_PER_SEC: '100',
    API_MAX_PER_WINDOW: '100'
  }, async (base, users) => {
    const ip = '198.51.100.11';
    const first = await upgrade(base, users[0].id, ip);
    assert.strictEqual(first.status, 101);
    const blocked = await upgrade(base, users[1].id, ip);
    assert.strictEqual(blocked.status, 429, 'connection count breaker must reject');
    await closeWebSocket(first.socket);
    blocked.socket.destroy();
    await new Promise((resolve) => setTimeout(resolve, 250));
    const recovered = await upgrade(base, users[1].id, ip);
    assert.strictEqual(recovered.status, 101, 'closing a socket must release count budget');
    recovered.socket.destroy();
  });
}

async function testWebSocketRateAndRecovery() {
  await withServer({
    WS_MAX_PER_IP: '10',
    WS_NEW_PER_SEC: '1',
    API_MAX_PER_WINDOW: '100'
  }, async (base, users) => {
    const ip = '198.51.100.12';
    const first = await upgrade(base, users[0].id, ip);
    assert.strictEqual(first.status, 101);
    const blocked = await upgrade(base, users[1].id, ip);
    assert.strictEqual(blocked.status, 429, 'connection-rate breaker must reject');
    first.socket.destroy();
    blocked.socket.destroy();
    await new Promise((resolve) => setTimeout(resolve, 1150));
    const recovered = await upgrade(base, users[1].id, ip);
    assert.strictEqual(recovered.status, 101, 'connection-rate breaker must recover');
    recovered.socket.destroy();
  });
}

async function testWebSocketUserIsolation() {
  await withServer({
    WS_MAX_PER_IP: '100',
    WS_NEW_PER_SEC: '100',
    WS_MAX_PER_USER: '1',
    API_MAX_PER_WINDOW: '100'
  }, async (base, users) => {
    const first = await upgrade(base, users[0].id, '198.51.100.18');
    assert.strictEqual(first.status, 101);
    const blocked = await upgrade(base, users[0].id, '198.51.100.19');
    assert.strictEqual(blocked.status, 429,
      'one account must not open more sockets than its own budget');
    blocked.socket.destroy();
    const otherUser = await upgrade(base, users[1].id, '198.51.100.19');
    assert.strictEqual(otherUser.status, 101,
      'a different account on the same network must remain independent');
    await closeWebSocket(first.socket);
    await closeWebSocket(otherUser.socket);
    await new Promise((resolve) => setTimeout(resolve, 250));
    const recovered = await upgrade(base, users[0].id, '198.51.100.19');
    assert.strictEqual(recovered.status, 101,
      'closing the account socket must release its own budget');
    recovered.socket.destroy();
  });
}

async function testMessageAndMomentRate() {
  await withServer({
    API_MAX_PER_WINDOW: '100',
    WS_MAX_PER_IP: '100',
    WS_NEW_PER_SEC: '100',
    MSG_MAX_PER_WINDOW: '2',
    GLOBAL_MSG_PER_SEC: '100',
    MOMENT_MAX_PER_MINUTE: '1',
    MOMENT_MAX_PER_DAY: '10'
  }, async (base, users) => {
    const ip = '198.51.100.13';
    for (let index = 0; index < 2; index += 1) {
      const response = await request(base, {
        method: 'POST',
        path: '/api/chats/c_breaker/messages',
        ip,
        userId: users[0].id,
        body: {
          kind: 'text',
          content: `breaker ${index}`,
          clientId: `breaker-${index}`
        }
      });
      assert.strictEqual(response.status, 200, `message ${index + 1}`);
    }
    let response = await request(base, {
      method: 'POST',
      path: '/api/chats/c_breaker/messages',
      ip,
      userId: users[0].id,
      body: {
        kind: 'text',
        content: 'breaker blocked',
        clientId: 'breaker-blocked'
      }
    });
    assert.strictEqual(response.status, 429, 'message breaker must reject excess');

    response = await request(base, {
      method: 'POST',
      path: '/api/moments',
      ip,
      userId: users[0].id,
      body: { content: 'breaker moment', images: [] }
    });
    assert.strictEqual(response.status, 200, 'first moment');
    response = await request(base, {
      method: 'POST',
      path: '/api/moments',
      ip,
      userId: users[0].id,
      body: { content: 'breaker moment blocked', images: [] }
    });
    assert.strictEqual(response.status, 429, 'moment breaker must reject excess');
  });
}

async function testGlobalMessageGate() {
  await withServer({
    API_MAX_PER_WINDOW: '100',
    WS_MAX_PER_IP: '100',
    WS_NEW_PER_SEC: '100',
    MSG_MAX_PER_WINDOW: '100',
    GLOBAL_MSG_PER_SEC: '1'
  }, async (base, users) => {
    while (Date.now() % 1000 > 100) {
      await new Promise((resolve) => setTimeout(resolve, 25));
    }
    let response = await request(base, {
      method: 'POST',
      path: '/api/chats/c_breaker/messages',
      ip: '198.51.100.14',
      userId: users[0].id,
      body: {
        kind: 'text',
        content: 'global gate first',
        clientId: 'global-gate-first'
      }
    });
    assert.strictEqual(response.status, 200, 'global gate first message');
    response = await request(base, {
      method: 'POST',
      path: '/api/chats/c_breaker/messages',
      ip: '198.51.100.15',
      userId: users[1].id,
      body: {
        kind: 'text',
        content: 'global gate blocked',
        clientId: 'global-gate-blocked'
      }
    });
    assert.strictEqual(response.status, 429,
      'global message-rate gate must shed excess traffic');
  });
}

async function testResourceGuardedCircuit() {
  await withServer({
    API_MAX_PER_WINDOW: '100',
    WS_MAX_PER_IP: '100',
    WS_NEW_PER_SEC: '100',
    RESOURCE_BREAKER_ENABLED: '1',
    RESOURCE_BREAKER_SAMPLE_MS: '100',
    RESOURCE_BREAKER_WARMUP_MS: '0',
    RESOURCE_BREAKER_ENTER_GUARDED_SAMPLES: '1',
    RESOURCE_BREAKER_ENTER_OPEN_SAMPLES: '2',
    RESOURCE_BREAKER_GUARD_ELU: '0',
    RESOURCE_BREAKER_GUARD_LAG_P99_MS: '999999',
    RESOURCE_BREAKER_OPEN_LAG_P99_MS: '999999',
    RESOURCE_BREAKER_GUARD_RSS_MB: '999999',
    RESOURCE_BREAKER_OPEN_RSS_MB: '999999',
    RESOURCE_BREAKER_GUARD_LOAD_PER_CORE: '999999',
    RESOURCE_BREAKER_OPEN_LOAD_PER_CORE: '999999'
  }, async (base, users) => {
    await new Promise((resolve) => setTimeout(resolve, 350));
    let response = await request(base, {
      path: '/api/health',
      ip: '198.51.100.16'
    });
    assert.strictEqual(response.status, 200);
    assert.strictEqual(response.data.data.resourceCircuit.state, 'guarded');
    response = await request(base, {
      method: 'POST',
      path: '/api/moments',
      ip: '198.51.100.16',
      userId: users[0].id,
      body: { content: 'should shed', images: [] }
    });
    assert.strictEqual(response.status, 503,
      'guarded state must shed high-cost APIs');
    assert.strictEqual(response.headers.get('retry-after'), '1');
    response = await request(base, {
      method: 'POST',
      path: '/api/chats/c_breaker/messages',
      ip: '198.51.100.16',
      userId: users[0].id,
      body: {
        kind: 'text',
        content: 'chat remains available',
        clientId: 'guarded-chat'
      }
    });
    assert.strictEqual(response.status, 200,
      'guarded state must keep core chat writes available');
    const socket = await upgrade(base, users[0].id, '198.51.100.16');
    assert.strictEqual(socket.status, 101,
      'guarded state must keep realtime connections under existing limits');
    await closeWebSocket(socket.socket);
  });
}

async function testResourceOpenCircuit() {
  await withServer({
    API_MAX_PER_WINDOW: '100',
    WS_MAX_PER_IP: '100',
    WS_NEW_PER_SEC: '100',
    RESOURCE_BREAKER_ENABLED: '1',
    RESOURCE_BREAKER_SAMPLE_MS: '100',
    RESOURCE_BREAKER_WARMUP_MS: '0',
    RESOURCE_BREAKER_ENTER_GUARDED_SAMPLES: '1',
    RESOURCE_BREAKER_ENTER_OPEN_SAMPLES: '1',
    RESOURCE_BREAKER_GUARD_ELU: '0',
    RESOURCE_BREAKER_GUARD_LAG_P99_MS: '0',
    RESOURCE_BREAKER_OPEN_LAG_P99_MS: '0',
    RESOURCE_BREAKER_GUARD_RSS_MB: '999999',
    RESOURCE_BREAKER_OPEN_RSS_MB: '999999',
    RESOURCE_BREAKER_GUARD_LOAD_PER_CORE: '999999',
    RESOURCE_BREAKER_OPEN_LOAD_PER_CORE: '999999'
  }, async (base, users) => {
    await new Promise((resolve) => setTimeout(resolve, 350));
    let response = await request(base, {
      path: '/api/health',
      ip: '198.51.100.17'
    });
    assert.strictEqual(response.status, 200);
    assert.strictEqual(response.data.data.resourceCircuit.state, 'open');
    response = await request(base, {
      method: 'POST',
      path: '/api/chats/c_breaker/messages',
      ip: '198.51.100.17',
      userId: users[0].id,
      body: {
        kind: 'text',
        content: 'must be shed',
        clientId: 'open-chat'
      }
    });
    assert.strictEqual(response.status, 503,
      'open state must stop new mutating traffic');
    assert.strictEqual(response.headers.get('retry-after'), '2');
    const socket = await upgrade(base, users[0].id, '198.51.100.17');
    assert.strictEqual(socket.status, 503,
      'open state must pause new realtime connections');
    socket.socket.destroy();
  });
}

async function main() {
  await testApiWindow();
  console.log('production-circuit-breaker: api window passed');
  await testWebSocketCountAndRelease();
  console.log('production-circuit-breaker: websocket count/release passed');
  await testWebSocketRateAndRecovery();
  console.log('production-circuit-breaker: websocket rate/recovery passed');
  await testWebSocketUserIsolation();
  console.log('production-circuit-breaker: websocket account isolation passed');
  await testMessageAndMomentRate();
  console.log('production-circuit-breaker: message/moment limits passed');
  await testGlobalMessageGate();
  console.log('production-circuit-breaker: global message gate passed');
  await testResourceGuardedCircuit();
  console.log('production-circuit-breaker: resource guarded state passed');
  await testResourceOpenCircuit();
  console.log('production-circuit-breaker: resource open state passed');
  console.log('production-circuit-breaker: passed');
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
