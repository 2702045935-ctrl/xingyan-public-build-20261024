'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn, spawnSync } = require('child_process');
const { MessageReliabilityStore } = require('../lib/message-reliability');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'test123456';
const CHAT_ID = 'c_http_concurrency';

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

function percentile(values, fraction) {
  if (!values.length) return 0;
  const sorted = values.slice().sort((left, right) => left - right);
  return sorted[Math.min(
    sorted.length - 1,
    Math.ceil(sorted.length * fraction) - 1
  )];
}

function account(id, username) {
  const salt = crypto.randomBytes(16).toString('hex');
  return {
    id,
    username,
    nickname: username,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 0,
    transferLimit: 20000,
    salt,
    passwordHash: crypto.scryptSync(PASSWORD, salt, 64).toString('hex'),
    createdAt: '2026-01-01T00:00:00.000Z',
    tokenVersion: 0,
    phoneSession: 0
  };
}

function processMemoryMb(processId) {
  if (process.platform === 'win32') {
    const result = spawnSync('powershell.exe', [
      '-NoProfile',
      '-Command',
      `(Get-Process -Id ${Number(processId)} -ErrorAction Stop).WorkingSet64`
    ], { encoding: 'utf8', timeout: 5000, windowsHide: true });
    const bytes = Number(String(result.stdout || '').trim());
    return Number.isFinite(bytes) && bytes > 0
      ? Math.round(bytes / 1024 / 1024) : 0;
  }
  const result = spawnSync('ps', ['-o', 'rss=', '-p', String(processId)], {
    encoding: 'utf8',
    timeout: 5000
  });
  const kb = Number(String(result.stdout || '').trim());
  return Number.isFinite(kb) && kb > 0 ? Math.round(kb / 1024) : 0;
}

async function waitForHealth(base, child, logs) {
  for (let attempt = 0; attempt < 100; attempt += 1) {
    if (child.exitCode != null) throw new Error(logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) {
      // Retry while startup initializes.
    }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('server health timeout');
}

async function call(base, method, route, body, options = {}) {
  const headers = options.headers || {};
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + route, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let payload = {};
  try { payload = text ? JSON.parse(text) : {}; } catch (_) {}
  return {
    status: response.status,
    data: payload && payload.data !== undefined ? payload.data : payload,
    headers: response.headers
  };
}

async function runPool(count, concurrency, callback) {
  let next = 0;
  const latencies = [];
  const results = [];
  const startedAt = performance.now();
  async function worker() {
    while (true) {
      const index = next;
      next += 1;
      if (index >= count) return;
      const requestStartedAt = performance.now();
      const result = await callback(index);
      latencies.push(performance.now() - requestStartedAt);
      results.push(result);
    }
  }
  await Promise.all(
    Array.from({ length: concurrency }, () => worker())
  );
  const elapsedMs = performance.now() - startedAt;
  return {
    count,
    concurrency,
    results,
    elapsedMs,
    qps: count * 1000 / Math.max(1, elapsedMs),
    p50Ms: percentile(latencies, 0.50),
    p95Ms: percentile(latencies, 0.95),
    p99Ms: percentile(latencies, 0.99)
  };
}

function summarizePool(storm) {
  const statusCounts = {};
  storm.results.forEach((row) => {
    const status = String(row.status);
    statusCounts[status] = (statusCounts[status] || 0) + 1;
  });
  return {
    count: storm.count,
    concurrency: storm.concurrency,
    elapsedMs: Math.round(storm.elapsedMs * 10) / 10,
    qps: Math.round(storm.qps * 10) / 10,
    p50Ms: Math.round(storm.p50Ms * 10) / 10,
    p95Ms: Math.round(storm.p95Ms * 10) / 10,
    p99Ms: Math.round(storm.p99Ms * 10) / 10,
    statusCounts,
    uniqueIds: new Set(storm.results.map((row) => row.id).filter(Boolean)).size
  };
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-http-storm-'));
  const dataDir = path.join(root, 'data');
  const messageDir = path.join(dataDir, 'messages');
  fs.mkdirSync(messageDir, { recursive: true });
  const port = await freePort();
  const turnPort = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  let child;
  try {
    const sender = account('u_http_sender', 'http_sender');
    fs.writeFileSync(path.join(dataDir, 'secret.key'),
      crypto.randomBytes(32).toString('hex'), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
      users: [sender]
    }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'chats.json'), JSON.stringify({
      chats: [{
        id: CHAT_ID,
        type: 'group',
        name: 'HTTP concurrency storm',
        avatar: '',
        memberIds: [sender.id],
        ownerId: sender.id,
        seq: 0,
        createdAt: '2026-01-01T00:00:00.000Z',
        pinnedFor: [],
        mutedFor: [],
        muteMembers: [],
        aliases: {}
      }]
    }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'security.json'),
      JSON.stringify({ sliderLogin: 0 }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'ui.json'),
      JSON.stringify({ multiDevice: 1 }), 'utf8');
    fs.writeFileSync(path.join(dataDir, 'im.json'),
      JSON.stringify({ allowStranger: true, maxGroupMembers: 10000 }), 'utf8');

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        PORT: String(port),
        TURN_PORT: String(turnPort),
        RESOURCE_BREAKER_ENABLED: '0',
        CHRIS_LOCAL_ONLY: '1',
        AML_RUNTIME_ENABLED: '0',
        DISABLE_STARTUP_BOT_BACKFILL: '1',
        MESSAGE_RELIABILITY_ENABLED: '1',
        MESSAGE_STORAGE_V4: '1',
        WS_MAX_PER_IP: '1000000',
        WS_NEW_PER_SEC: '1000000',
        API_MAX_PER_WINDOW: '10000000',
        MSG_MAX_PER_WINDOW: '10000000',
        GLOBAL_MSG_PER_SEC: '1000000',
        MOMENT_MAX_PER_MINUTE: '1000000',
        MOMENT_MAX_PER_DAY: '1000000',
        REGISTRATION_WORKERS: '8'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitForHealth(base, child, logs);
    const login = await call(base, 'POST', '/api/login', {
      username: sender.username,
      password: PASSWORD
    }, { headers: { 'x-device-kind': 'desktop' } });
    assert.strictEqual(login.status, 200, JSON.stringify(login.data));
    const cookie = (login.headers.getSetCookie
      ? login.headers.getSetCookie()[0]
      : login.headers.get('set-cookie') || '').split(';')[0];
    assert.ok(cookie);

    const messageStorm = await runPool(10000, 1000, async (index) => {
      const result = await call(
        base,
        'POST',
        '/api/chats/' + CHAT_ID + '/messages',
        {
          kind: 'text',
          content: 'http concurrency ' + index,
          clientId: 'http-storm-message-' + index,
          mentions: []
        },
        { headers: { Cookie: cookie, 'x-device-id': 'http-storm' } }
      );
      return { status: result.status, id: result.data.message && result.data.message.id };
    });
    assert.ok(messageStorm.results.every((row) => row.status === 200),
      JSON.stringify(messageStorm.results.filter((row) => row.status !== 200).slice(0, 5)));

    const momentStorm = await runPool(2000, 500, async (index) => {
      const result = await call(base, 'POST', '/api/moments', {
        content: 'HTTP moment concurrency ' + index,
        images: [],
        requestId: 'http-storm-moment-' + index
      }, { headers: { Cookie: cookie, 'x-device-id': 'http-storm' } });
      return {
        status: result.status,
        id: result.data.moment && result.data.moment.id
      };
    });
    assert.ok(momentStorm.results.every((row) => row.status === 200),
      JSON.stringify(momentStorm.results.filter((row) => row.status !== 200).slice(0, 5)));
    assert.strictEqual(new Set(momentStorm.results.map((row) => row.id)).size, 2000);

    const registrationStorm = await runPool(2000, 500, async (index) => {
      const username = 'http_storm_' + index;
      const result = await call(base, 'POST', '/api/register', {
        username,
        nickname: username,
        password: PASSWORD,
        phone: '',
        quick: true,
        captchaId: '',
        captcha: ''
      }, {
        headers: {
          'x-device-kind': 'phone',
          'x-forwarded-for': '10.' + Math.floor(index / 65536)
            + '.' + (Math.floor(index / 256) % 256) + '.' + (index % 256)
        }
      });
      return {
        status: result.status,
        id: result.data.user && result.data.user.id
      };
    });
    assert.ok(registrationStorm.results.every((row) => row.status === 200),
      JSON.stringify(registrationStorm.results.filter((row) => row.status !== 200).slice(0, 5)));
    assert.strictEqual(
      new Set(registrationStorm.results.map((row) => row.id)).size,
      2000
    );

    const store = new MessageReliabilityStore({
      databaseFile: path.join(dataDir, 'message-reliability.sqlite3')
    });
    const storedMessages = store.messageCount(CHAT_ID);
    store.close();
    assert.strictEqual(storedMessages, 10000);
    const result = {
      messageStorm: summarizePool(messageStorm),
      momentStorm: summarizePool(momentStorm),
      registrationStorm: summarizePool(registrationStorm),
      storedMessages,
      rssMb: processMemoryMb(child.pid),
      pass: true
    };
    console.log(JSON.stringify(result));
    console.log('http-concurrency-storm: passed');
  } finally {
    if (child && child.exitCode == null) child.kill('SIGTERM');
    await new Promise((resolve) => setTimeout(resolve, 500));
    fs.rmSync(root, {
      recursive: true,
      force: true,
      maxRetries: 10,
      retryDelay: 100
    });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
