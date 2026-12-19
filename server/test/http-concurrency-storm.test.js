'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn, spawnSync } = require('child_process');
const { DatabaseSync } = require('node:sqlite');
const { MessageReliabilityStore } = require('../lib/message-reliability');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'test123456';
const CHAT_ID = 'c_http_concurrency';
function stormNumber(name, fallback, minimum) {
  const raw = process.env[name];
  if (raw === undefined || raw === '') return fallback;
  const value = Number(raw);
  if (!Number.isFinite(value)) return fallback;
  return Math.max(minimum, Math.floor(value));
}

const MESSAGE_STORM_COUNT = stormNumber('HTTP_STORM_MESSAGES', 10000, 0);
const MESSAGE_STORM_CONCURRENCY = stormNumber(
  'HTTP_STORM_MESSAGE_CONCURRENCY', 1000, 1
);
const MOMENT_STORM_COUNT = stormNumber('HTTP_STORM_MOMENTS', 2000, 0);
const MOMENT_STORM_CONCURRENCY = stormNumber(
  'HTTP_STORM_MOMENT_CONCURRENCY', 500, 1
);
const MOMENT_STORM_WAVES = stormNumber('HTTP_STORM_MOMENT_WAVES', 1, 1);
const REGISTRATION_STORM_COUNT = stormNumber(
  'HTTP_STORM_REGISTRATIONS', 2000, 0
);
const REGISTRATION_STORM_CONCURRENCY = stormNumber(
  'HTTP_STORM_REGISTRATION_CONCURRENCY', 500, 1
);
const EXPECT_MESSAGE_OUTBOX = ['1', 'true', 'on', 'yes'].includes(
  String(process.env.HTTP_STORM_EXPECT_MESSAGE_OUTBOX || '0').toLowerCase()
);
const EXPECT_PUSH_OUTBOX = ['1', 'true', 'on', 'yes'].includes(
  String(process.env.HTTP_STORM_EXPECT_PUSH_OUTBOX || '0').toLowerCase()
);
const EXPECT_MOMENT_OUTBOX = ['1', 'true', 'on', 'yes'].includes(
  String(process.env.HTTP_STORM_EXPECT_MOMENT_OUTBOX || '0').toLowerCase()
);
const MAX_STORM_SOCKETS = Math.max(
  500,
  MESSAGE_STORM_CONCURRENCY,
  MOMENT_STORM_CONCURRENCY,
  REGISTRATION_STORM_CONCURRENCY
);
const HTTP_AGENT = new http.Agent({
  keepAlive: true,
  /* The isolated Node server uses its 5s keep-alive expiry. Retire idle
     sockets just before that boundary so the storm never reuses a socket the
     server is already closing. */
  timeout: 4000,
  maxSockets: MAX_STORM_SOCKETS,
  maxFreeSockets: MAX_STORM_SOCKETS,
  scheduling: 'lifo'
});
let transportRetryCount = 0;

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

function transientTransportError(error) {
  if (!error) return false;
  const codes = [
    'ECONNRESET',
    'ECONNREFUSED',
    'EPIPE',
    'ECONNABORTED',
    'ETIMEDOUT',
    'ENETUNREACH',
    'EHOSTUNREACH',
    'EAI_AGAIN'
  ];
  if (codes.includes(error.code)) return true;
  const text = String(error.message || error);
  return codes.some((code) => text.includes(code));
}

async function callOnce(base, method, route, body, options = {}) {
  const headers = options.headers || {};
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const payload = body === undefined ? null : Buffer.from(JSON.stringify(body));
  if (payload) headers['Content-Length'] = String(payload.length);
  const url = new URL(base + route);
  const response = await new Promise((resolve, reject) => {
    const request = http.request(url, {
      method,
      headers,
      agent: HTTP_AGENT,
      timeout: 90000
    }, (incoming) => {
      const chunks = [];
      incoming.on('data', (chunk) => chunks.push(chunk));
      incoming.on('end', () => {
        resolve({
          status: incoming.statusCode || 0,
          body: Buffer.concat(chunks),
          rawHeaders: incoming.headers
        });
      });
    });
    request.on('timeout', () => request.destroy(new Error('request timeout')));
    request.on('error', reject);
    if (payload) request.write(payload);
    request.end();
  });
  const text = response.body.toString('utf8');
  let dataPayload = {};
  try { dataPayload = text ? JSON.parse(text) : {}; } catch (_) {}
  const headerValue = (name) => {
    const value = response.rawHeaders[String(name).toLowerCase()];
    return Array.isArray(value) ? value.join(', ') : (value || null);
  };
  return {
    status: response.status,
    data: dataPayload && dataPayload.data !== undefined
      ? dataPayload.data
      : dataPayload,
    headers: {
      get: headerValue,
      getSetCookie: () => {
        const value = response.rawHeaders['set-cookie'];
        return Array.isArray(value) ? value : (value ? [value] : []);
      }
    }
  };
}

async function call(base, method, route, body, options = {}) {
  for (let attempt = 0; attempt < 5; attempt += 1) {
    try {
      return await callOnce(base, method, route, body, options);
    } catch (error) {
      if (!transientTransportError(error) || attempt === 4) throw error;
      /* The server's five-second keep-alive expiry can race a reused socket
         on slower CI runners. Storm writes carry idempotency keys, so retry
         only the transport, never an HTTP failure response. */
      transportRetryCount += 1;
      const backoffMs = Math.min(640, 80 * 2 ** attempt);
      await new Promise((resolve) => setTimeout(resolve, backoffMs));
    }
  }
  throw new Error('unreachable transport retry state');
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
    latencies,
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
        REGISTRATION_WORKERS: '8',
        SERVER_KEEP_ALIVE_TIMEOUT_MS: '60000'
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

    let messageStorm = null;
    if (MESSAGE_STORM_COUNT > 0) {
      messageStorm = await runPool(
        MESSAGE_STORM_COUNT,
        MESSAGE_STORM_CONCURRENCY,
        async (index) => {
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
          return {
            status: result.status,
            id: result.data.message && result.data.message.id
          };
        }
      );
      assert.ok(messageStorm.results.every((row) => row.status === 200),
        JSON.stringify(messageStorm.results.filter((row) => row.status !== 200).slice(0, 5)));
    }

    const momentWaves = [];
    const momentStartedAt = performance.now();
    let momentOffset = 0;
    for (
      let wave = 0;
      wave < MOMENT_STORM_WAVES && momentOffset < MOMENT_STORM_COUNT;
      wave += 1
    ) {
      const remaining = MOMENT_STORM_COUNT - momentOffset;
      const waveCount = Math.min(
        remaining,
        Math.ceil(MOMENT_STORM_COUNT / MOMENT_STORM_WAVES)
      );
      const baseOffset = momentOffset;
      momentWaves.push(await runPool(
        waveCount,
        MOMENT_STORM_CONCURRENCY,
        async (index) => {
          const ordinal = baseOffset + index;
          const result = await call(base, 'POST', '/api/moments', {
            content: 'HTTP moment concurrency ' + ordinal,
            images: [],
            requestId: 'http-storm-moment-' + ordinal
          }, { headers: { Cookie: cookie, 'x-device-id': 'http-storm' } });
          return {
            status: result.status,
            id: result.data.moment && result.data.moment.id
          };
        }
      ));
      momentOffset += waveCount;
    }
    const momentElapsedMs = performance.now() - momentStartedAt;
    const momentLatencies = momentWaves.flatMap((wave) => wave.latencies);
    const momentResults = momentWaves.flatMap((wave) => wave.results);
    const momentStorm = {
      count: MOMENT_STORM_COUNT,
      concurrency: MOMENT_STORM_CONCURRENCY,
      results: momentResults,
      latencies: momentLatencies,
      elapsedMs: momentElapsedMs,
      qps: MOMENT_STORM_COUNT * 1000 / Math.max(1, momentElapsedMs),
      p50Ms: percentile(momentLatencies, 0.50),
      p95Ms: percentile(momentLatencies, 0.95),
      p99Ms: percentile(momentLatencies, 0.99)
    };
    assert.ok(momentStorm.results.every((row) => row.status === 200),
      JSON.stringify(momentStorm.results.filter((row) => row.status !== 200).slice(0, 5)));
    assert.strictEqual(
      new Set(momentStorm.results.map((row) => row.id)).size,
      MOMENT_STORM_COUNT
    );
    const persistedMomentIds = new Set();
    if (MOMENT_STORM_COUNT > 0) {
      await new Promise((resolve) => setTimeout(resolve, 100));
      const momentLogRows = fs.readFileSync(
        path.join(dataDir, 'moments-log.jsonl'),
        'utf8'
      ).split('\n').filter(Boolean).map((line) => JSON.parse(line));
      momentLogRows
        .filter((row) => row && (row.op === 'publish' || row.id))
        .map((row) => String(
          row.op === 'publish'
            ? (row.moment && row.moment.id) || ''
            : row.id || ''
        ))
        .filter(Boolean)
        .forEach((id) => persistedMomentIds.add(id));
      assert.strictEqual(persistedMomentIds.size, MOMENT_STORM_COUNT);
    }

    let registrationStorm = null;
    if (REGISTRATION_STORM_COUNT > 0) {
      registrationStorm = await runPool(
        REGISTRATION_STORM_COUNT,
        REGISTRATION_STORM_CONCURRENCY,
        async (index) => {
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
        }
      );
      assert.ok(registrationStorm.results.every((row) => row.status === 200),
        JSON.stringify(registrationStorm.results.filter((row) => row.status !== 200).slice(0, 5)));
      assert.strictEqual(
        new Set(registrationStorm.results.map((row) => row.id)).size,
        REGISTRATION_STORM_COUNT
      );
    }

    const store = new MessageReliabilityStore({
      databaseFile: path.join(dataDir, 'message-reliability.sqlite3')
    });
    const storedMessages = store.messageCount(CHAT_ID);
    store.close();
    assert.strictEqual(storedMessages, MESSAGE_STORM_COUNT);
    let messageOutbox = null;
    if (EXPECT_MESSAGE_OUTBOX) {
      const effectsFile = path.join(
        dataDir,
        'message-outbox-effects.sqlite3'
      );
      let effectsCount = 0;
      for (let attempt = 0; attempt < 2400; attempt += 1) {
        if (fs.existsSync(effectsFile)) {
          const effects = new DatabaseSync(effectsFile, { readOnly: true });
          try {
            effectsCount = Number(effects.prepare(
              'SELECT COUNT(*) AS count FROM applied_events'
            ).get().count);
          } finally {
            effects.close();
          }
        }
        if (effectsCount === MESSAGE_STORM_COUNT) break;
        await new Promise((resolve) => setTimeout(resolve, 25));
      }
      const health = await call(base, 'GET', '/api/health');
      assert.strictEqual(health.status, 200);
      assert.strictEqual(health.data.messageOutbox.enabled, true);
      assert.ok(health.data.messageOutbox.storage.databaseBytes > 0);
      assert.strictEqual(
        health.data.messageOutbox.search.indexedMessages,
        MESSAGE_STORM_COUNT
      );
      assert.ok(health.data.messageOutbox.search.indexedTokens > 0);
      assert.strictEqual(effectsCount, MESSAGE_STORM_COUNT);
      if (EXPECT_PUSH_OUTBOX) {
        assert.strictEqual(health.data.push.outbox.enabled, true);
        assert.strictEqual(health.data.push.outbox.outbox.queued, 0);
      }
      messageOutbox = health.data.messageOutbox;
    }
    let momentOutbox = null;
    if (EXPECT_MOMENT_OUTBOX) {
      for (let attempt = 0; attempt < 2400; attempt += 1) {
        const health = await call(base, 'GET', '/api/health');
        assert.strictEqual(health.status, 200);
        const row = health.data.momentOutbox;
        if (row
            && row.enabled
            && row.outbox.queued === 0
            && row.outbox.stats.completed >= MOMENT_STORM_COUNT) {
          momentOutbox = row;
          break;
        }
        await new Promise((resolve) => setTimeout(resolve, 25));
      }
      assert.ok(momentOutbox, 'moment outbox did not drain');
      assert.strictEqual(momentOutbox.outbox.deadLetters, 0);
    }
    const result = {
      messageStorm: messageStorm ? summarizePool(messageStorm) : null,
      momentStorm: summarizePool(momentStorm),
      momentWaves: momentWaves.length,
      registrationStorm: registrationStorm
        ? summarizePool(registrationStorm)
        : null,
      persistedMoments: persistedMomentIds.size,
      storedMessages,
      messageOutbox,
      momentOutbox,
      transportRetries: transportRetryCount,
      rssMb: processMemoryMb(child.pid),
      pass: true
    };
    // macOS loopback can recycle a small number of sockets while a 1000-way
    // client pool is still being accepted. Keep the request-level allowance
    // plus one bounded per-socket margin; HTTP/status failures still fail.
    const transportRetryBudget = Math.max(
      32,
      Math.ceil(
        (MESSAGE_STORM_COUNT + MOMENT_STORM_COUNT + REGISTRATION_STORM_COUNT) * 0.01
      ) + Math.ceil(MAX_STORM_SOCKETS * 0.25)
    );
    assert.ok(
      transportRetryCount <= transportRetryBudget,
      'transport retry budget exceeded: ' + transportRetryCount
        + '/' + transportRetryBudget
    );
    console.log(JSON.stringify(result));
    console.log('http-concurrency-storm: passed');
  } catch (error) {
    console.error('server exitCode=' + String(child && child.exitCode)
      + ' signalCode=' + String(child && child.signalCode));
    console.error('http-concurrency-storm server logs (tail):');
    console.error(logs.join('').slice(-12000));
    throw error;
  } finally {
    if (child && child.exitCode == null) child.kill('SIGTERM');
    await new Promise((resolve) => setTimeout(resolve, 500));
    HTTP_AGENT.destroy();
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
