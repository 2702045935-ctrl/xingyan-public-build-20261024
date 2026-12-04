#!/usr/bin/env node
'use strict';

const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn, spawnSync } = require('child_process');
const { once } = require('events');
const { DatabaseSync } = require('node:sqlite');
const {
  MessageReliabilityStore,
  encodeMessagePayload
} = require('../lib/message-reliability');

const SERVER_DIR = path.resolve(__dirname, '..');
const PROJECT_DIR = path.resolve(SERVER_DIR, '..');
const CHAT_ID = 'c_persistent_message_soak';
const ALICE_ID = 'u_persistent_alice';
const BOB_ID = 'u_persistent_bob';
const PASSWORD = 'test123456';

function arg(name, fallback) {
  const prefix = `--${name}=`;
  const value = process.argv.slice(2).find((item) => item.startsWith(prefix));
  return value ? value.slice(prefix.length) : fallback;
}

function enabled(name, fallback) {
  return ['1', 'true', 'on', 'yes'].includes(
    String(arg(name, fallback)).toLowerCase()
  );
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, Math.max(0, ms)));
}

function percentile(values, fraction) {
  if (!values.length) return null;
  const sorted = values.slice().sort((left, right) => left - right);
  return sorted[Math.min(
    sorted.length - 1,
    Math.max(0, Math.ceil(sorted.length * fraction) - 1)
  )];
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

function account(id, username, nickname) {
  const salt = crypto.randomBytes(16).toString('hex');
  return {
    id,
    username,
    nickname,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 0,
    transferLimit: 20000,
    salt,
    passwordHash: crypto.scryptSync(PASSWORD, salt, 64).toString('hex'),
    createdAt: new Date().toISOString(),
    tokenVersion: 0,
    phoneSession: 0
  };
}

function safeRemoveTempDir(dataDir) {
  if (!fs.existsSync(path.resolve(String(dataDir || '')))) return false;
  const resolved = fs.realpathSync.native(path.resolve(String(dataDir || '')));
  const tempRoot = fs.realpathSync.native(os.tmpdir()).replace(/[\\\/]+$/, '') + path.sep;
  if (!resolved.startsWith(tempRoot)
      || !path.basename(resolved).startsWith('xingyan-persistent-message-soak-')) {
    throw new Error('refusing to remove unexpected directory: ' + resolved);
  }
  fs.rmSync(resolved, { recursive: true, force: true });
  return true;
}

async function writeFixtureMetadata(dataDir, count) {
  const createdAt = new Date(Date.now() - Math.max(1, count) * 1000).toISOString();
  const updatedAt = new Date().toISOString();
  fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
    users: [
      account(ALICE_ID, 'persistent_alice', '真实压测 Alice'),
      account(BOB_ID, 'persistent_bob', '真实压测 Bob')
    ]
  }, null, 2));
  fs.writeFileSync(path.join(dataDir, 'chats.json'), JSON.stringify({
    chats: [{
      id: CHAT_ID,
      type: 'direct',
      memberIds: [ALICE_ID, BOB_ID],
      memberNames: {},
      memberAvatars: {},
      name: '',
      avatar: '',
      ownerId: ALICE_ID,
      seq: count,
      createdAt,
      updatedAt,
      pinnedFor: [],
      mutedFor: [],
      muteMembers: [],
      aliases: {}
    }]
  }, null, 2));
  fs.writeFileSync(path.join(dataDir, 'security.json'), JSON.stringify({
    sliderLogin: 0
  }), 'utf8');
  fs.writeFileSync(path.join(dataDir, 'ui.json'), JSON.stringify({
    multiDevice: 1,
    maxHistory: 0
  }), 'utf8');
  fs.writeFileSync(path.join(dataDir, 'im.json'), JSON.stringify({
    allowStranger: true,
    recallMinutes: 120
  }), 'utf8');
  fs.writeFileSync(path.join(dataDir, 'risk-config.json'), JSON.stringify({
    enabled: false
  }), 'utf8');
  fs.mkdirSync(path.join(dataDir, 'messages'), { recursive: true });
  fs.writeFileSync(path.join(dataDir, '.messages-migrated'), 'persistent soak fixture\n');
  return { createdAt, updatedAt };
}

async function seedPersistentHistory(dataDir, count, options) {
  const total = Math.max(1, Math.floor(Number(count) || 0));
  const batchSize = Math.min(
    50000,
    Math.max(100, Math.floor(Number(options && options.batchSize) || 5000))
  );
  const onProgress = options && typeof options.onProgress === 'function'
    ? options.onProgress
    : null;
  const metadata = await writeFixtureMetadata(dataDir, total);
  const databaseFile = path.join(dataDir, 'message-reliability.sqlite3');
  const messagesFile = path.join(dataDir, 'messages', CHAT_ID + '.jsonl');

  const store = new MessageReliabilityStore({ databaseFile });
  store.close();
  const database = new DatabaseSync(databaseFile);
  database.exec(`
    PRAGMA journal_mode = WAL;
    PRAGMA synchronous = NORMAL;
    PRAGMA busy_timeout = 10000;
  `);
  const insert = database.prepare(`
    INSERT INTO reliable_messages
      (message_id, chat_id, sender_id, client_id, seq, payload_json,
       payload_blob, payload_codec, payload_bytes, event_seq, created_at)
    VALUES (?, ?, ?, ?, ?, '', ?, ?, ?, ?, ?)
  `);
  const baseTime = Date.parse(metadata.createdAt);
  const startedAt = Date.now();

  try {
    for (let offset = 1; offset <= total; offset += batchSize) {
      const end = Math.min(total, offset + batchSize - 1);
      database.exec('BEGIN IMMEDIATE');
      try {
        for (let seq = offset; seq <= end; seq += 1) {
          const senderId = seq % 2 === 0 ? BOB_ID : ALICE_ID;
          const message = {
            id: `m_persist_${String(seq).padStart(9, '0')}`,
            chatId: CHAT_ID,
            seq,
            senderId,
            clientId: `persist-client-${seq}`,
            kind: 'text',
            content: `真实持久化消息 ${seq}`,
            createdAt: new Date(baseTime + seq * 1000).toISOString(),
            recalled: false
          };
          const encodedPayload = encodeMessagePayload(message);
          insert.run(
            message.id,
            CHAT_ID,
            senderId,
            message.clientId,
            seq,
            encodedPayload.blob,
            encodedPayload.codec,
            encodedPayload.originalBytes,
            seq,
            message.createdAt
          );
        }
        database.exec('COMMIT');
      } catch (error) {
        try { database.exec('ROLLBACK'); } catch (_) { }
        throw error;
      }
      if (onProgress) onProgress(end, total, startedAt);
    }

    database.exec('BEGIN IMMEDIATE');
    try {
      database.prepare(`
        INSERT INTO chat_sequence(chat_id, last_seq, updated_at)
        VALUES (?, ?, ?)
        ON CONFLICT(chat_id) DO UPDATE SET
          last_seq = excluded.last_seq,
          updated_at = excluded.updated_at
      `).run(CHAT_ID, total, metadata.updatedAt);
      database.prepare(`
        INSERT INTO reliability_metadata(key, value, updated_at)
        VALUES (?, ?, ?)
        ON CONFLICT(key) DO UPDATE SET
          value = excluded.value,
          updated_at = excluded.updated_at
      `).run(
        'legacy-backfill-v1',
        JSON.stringify({
          version: 'legacy-backfill-v1',
          source: 'persistent-message-soak',
          chatId: CHAT_ID,
          total,
          completedAt: metadata.updatedAt
        }),
        metadata.updatedAt
      );
      database.exec('COMMIT');
    } catch (error) {
      try { database.exec('ROLLBACK'); } catch (_) { }
      throw error;
    }
    database.exec('PRAGMA wal_checkpoint(TRUNCATE);');
  } finally {
    database.close();
  }

  const verification = new DatabaseSync(databaseFile, { readOnly: true });
  const row = verification.prepare(
    'SELECT COUNT(*) AS count, MIN(seq) AS minSeq, MAX(seq) AS maxSeq FROM reliable_messages WHERE chat_id = ?'
  ).get(CHAT_ID);
  const storage = verification.prepare(`
    SELECT
      COALESCE(SUM(LENGTH(payload_blob)), 0) AS payloadBlobBytes,
      COALESCE(SUM(LENGTH(payload_json)), 0) AS payloadJsonBytes,
      COALESCE(SUM(payload_bytes), 0) AS originalPayloadBytes
    FROM reliable_messages
  `).get();
  const eventStorage = verification.prepare(`
    SELECT COALESCE(SUM(LENGTH(payload_json)), 0) AS eventPayloadBytes
    FROM message_events
  `).get();
  verification.close();
  return {
    count: Number(row.count) || 0,
    minSeq: Number(row.minSeq) || 0,
    maxSeq: Number(row.maxSeq) || 0,
    databaseBytes: fs.statSync(databaseFile).size,
    jsonlBytes: 0,
    payloadBlobBytes: Number(storage.payloadBlobBytes) || 0,
    payloadJsonBytes: Number(storage.payloadJsonBytes) || 0,
    originalPayloadBytes: Number(storage.originalPayloadBytes) || 0,
    eventPayloadBytes: Number(eventStorage.eventPayloadBytes) || 0,
    seedMs: Date.now() - startedAt
  };
}

async function startServer(dataDir, logs) {
  const port = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const mergeMax = Number(arg('file-merge-max-bytes', '67108864'));
  const child = spawn(process.execPath, ['server.js'], {
    cwd: SERVER_DIR,
    env: Object.assign({}, process.env, {
      DATA_DIR: dataDir,
      PORT: String(port),
      HOST: '127.0.0.1',
      TURN_PORT: String(await freePort()),
      CHRIS_LOCAL_ONLY: '1',
      AML_RUNTIME_ENABLED: '0',
      DISABLE_STARTUP_BOT_BACKFILL: '1',
      SHARD_SHADOW_ENABLED: '0',
      MESSAGE_RELIABILITY_ENABLED: '1',
      MESSAGE_RELIABILITY_BACKFILL: '0',
      MESSAGE_STORAGE_V4: '1',
      MESSAGE_V4_KEEP_MESSAGES: String(
        Math.max(1000, Number(arg('v4-keep-messages', '5000')) || 5000)
      ),
      MESSAGE_RELIABILITY_FORCE_PAGED_READ: enabled('force-paged-read', '0') ? '1' : '0',
      MESSAGE_PAGE_TRACE: enabled('trace-page', '0') ? '1' : '0',
      MESSAGE_HISTORY_FILE_MERGE_MAX_BYTES: String(
        Number.isFinite(mergeMax) && mergeMax >= 0 ? mergeMax : 67108864
      ),
      API_MAX_PER_WINDOW: '1000000',
      MSG_MAX_PER_WINDOW: '1000000',
      GLOBAL_MSG_PER_SEC: '1000000'
    }),
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true
  });
  const pushLog = (chunk) => {
    const text = String(chunk || '');
    logs.push(text);
    if (enabled('print-server-logs', '0')) process.stdout.write(text);
    if (logs.length > 240) logs.splice(0, logs.length - 240);
  };
  child.stdout.on('data', pushLog);
  child.stderr.on('data', pushLog);
  for (let attempt = 0; attempt < 1800; attempt += 1) {
    if (child.exitCode !== null) {
      throw new Error('persistent soak server exited:\n' + logs.join(''));
    }
    try {
      const response = await fetch(base + '/api/health');
      if (response.ok) return { child, base, logs };
    } catch (_) { }
    await sleep(100);
  }
  try { child.kill(); } catch (_) { }
  throw new Error('persistent soak server start timeout:\n' + logs.join(''));
}

async function stopServer(child) {
  if (!child || child.exitCode !== null) return;
  child.kill();
  await Promise.race([
    once(child, 'exit'),
    sleep(5000)
  ]);
}

async function call(base, cookie, method, route, body, deviceId) {
  const headers = {
    'x-device-kind': 'desktop',
    'x-device-id': deviceId || 'persistent-soak-desktop'
  };
  if (cookie) headers.Cookie = cookie;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + route, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let json = {};
  try { json = text ? JSON.parse(text) : {}; }
  catch (_) { json = { raw: text }; }
  return {
    status: response.status,
    data: json && json.data !== undefined ? json.data : json,
    headers: response.headers
  };
}

async function login(base) {
  const response = await call(base, '', 'POST', '/api/login', {
    username: 'persistent_alice',
    password: PASSWORD
  });
  if (response.status !== 200) {
    throw new Error('login failed: ' + JSON.stringify(response.data));
  }
  const setCookie = response.headers.getSetCookie
    ? response.headers.getSetCookie()
    : [response.headers.get('set-cookie') || ''];
  const cookie = String(setCookie[0] || '').split(';')[0];
  if (!cookie) throw new Error('login did not return a session cookie');
  return { cookie, user: response.data.user };
}

async function getJson(base, session, route, options) {
  const opts = options || {};
  const controller = new AbortController();
  const timeout = setTimeout(
    () => controller.abort(),
    Math.max(1000, Number(opts.timeoutMs) || 30000)
  );
  try {
    const response = await fetch(base + route, {
      headers: {
        Cookie: session.cookie,
        'x-device-kind': 'desktop',
        'x-device-id': 'persistent-soak-reader'
      },
      signal: controller.signal
    });
    const text = await response.text();
    let json = {};
    try { json = text ? JSON.parse(text) : {}; }
    catch (_) { json = { raw: text }; }
    return {
      status: response.status,
      data: json && json.data !== undefined ? json.data : json
    };
  } finally {
    clearTimeout(timeout);
  }
}

async function readPageWithRecovery(base, session, route, options) {
  const opts = options || {};
  const retries = Math.max(0, Number(opts.retries) || 0);
  const weakEvery = Math.max(0, Number(opts.weakEvery) || 0);
  const weakDelayMs = Math.max(0, Number(opts.weakDelayMs) || 0);
  let lastError = null;
  for (let attempt = 0; attempt <= retries; attempt += 1) {
    const startedAt = process.hrtime.bigint();
    try {
      if (attempt === 0 && weakEvery > 0 && opts.requestIndex > 0
          && opts.requestIndex % weakEvery === 0) {
        const controller = new AbortController();
        setTimeout(() => controller.abort(), 3).unref();
        await fetch(base + route, {
          headers: {
            Cookie: session.cookie,
            'x-device-kind': 'desktop',
            'x-device-id': 'persistent-soak-dropped-reader'
          },
          signal: controller.signal
        });
      }
      if (weakDelayMs) await sleep(weakDelayMs);
      const response = await getJson(base, session, route, opts);
      if (response.status === 503
          && response.data
          && response.data.details
          && response.data.details.circuitState === 'open') {
        const recovery = await waitForCircuitRecovery(base, session, opts.diagnostics);
        if (recovery.normal) continue;
      }
      if (response.status !== 200) {
        throw new Error('HTTP ' + response.status + ': ' + JSON.stringify(response.data));
      }
      return {
        response,
        latencyMs: Number(process.hrtime.bigint() - startedAt) / 1e6,
        retries: attempt
      };
    } catch (error) {
      lastError = error;
      if (attempt >= retries) throw error;
      await sleep(Math.min(2000, 100 * 2 ** attempt));
    }
  }
  throw lastError || new Error('page request failed');
}

async function waitForCircuitRecovery(base, session, diagnostics) {
  const result = {
    openedAt: new Date().toISOString(),
    snapshots: [],
    normal: false
  };
  for (let attempt = 0; attempt < 90; attempt += 1) {
    try {
      const health = await getJson(
        base,
        session,
        '/api/health',
        { retries: 0, timeoutMs: 5000 }
      );
      const circuit = health.data && health.data.resourceCircuit;
      if (circuit) {
        result.snapshots.push({
          at: new Date().toISOString(),
          state: circuit.state,
          reasons: circuit.reasons,
          metrics: circuit.metrics
        });
        if (result.snapshots.length > 24) result.snapshots.splice(0, 2);
        if (circuit.state === 'normal') {
          result.normal = true;
          result.recoveredAt = new Date().toISOString();
          break;
        }
      }
    } catch (_) { }
    await sleep(1000);
  }
  if (Array.isArray(diagnostics)) {
    diagnostics.push(result);
    if (diagnostics.length > 20) diagnostics.shift();
  }
  return result;
}

function validateSequences(messages, expectedStart, expectedEnd, limit) {
  if (!Array.isArray(messages)) throw new Error('messages is not an array');
  if (messages.length > limit) throw new Error(`page exceeded limit: ${messages.length} > ${limit}`);
  let expected = expectedStart;
  for (const message of messages) {
    const seq = Number(message && message.seq);
    if (seq !== expected) {
      throw new Error(`sequence mismatch: expected ${expected}, got ${seq}`);
    }
    expected += expectedStart <= expectedEnd ? 1 : -1;
  }
}

async function runScan(base, session, count, options) {
  const limit = Math.min(500, Math.max(20, Number(options.limit) || 500));
  const latencies = [];
  const samples = [];
  let pages = 0;
  let read = 0;
  let retryCount = 0;
  let expected = count;
  let before = 0;
  let hasMore = true;
  let restartCount = 0;
  let child = options.child;
  let warmupUntilPage = 10;
  let coldStartRssMb = null;
  let steadyBaselineRssMb = null;
  let steadyPeakRssMb = null;
  let allTimePeakRssMb = null;
  const restartAfterPages = Math.max(0, Number(options.restartAfterPages) || 0);
  const maxPages = Math.max(0, Number(options.maxPages) || 0);
  const logs = options.logs;

  while (hasMore && (maxPages === 0 || pages < maxPages)) {
    const route = before > 0
      ? `/api/chats/${encodeURIComponent(CHAT_ID)}/messages?before=${before}&limit=${limit}&segment=1`
      : `/api/chats/${encodeURIComponent(CHAT_ID)}/messages?limit=${limit}&segment=1`;
    const page = await readPageWithRecovery(base, session, route, {
      requestIndex: pages + 1,
      retries: options.retries,
      weakEvery: options.weakEvery,
      weakDelayMs: options.weakDelayMs
    });
    pages += 1;
    retryCount += page.retries;
    latencies.push(page.latencyMs);
    const messages = page.response.data.messages || [];
    if (!messages.length && hasMore) {
      hasMore = false;
      break;
    }
    const firstSeq = Number(messages[0].seq);
    const lastSeq = Number(messages[messages.length - 1].seq);
    if (expected <= 1 || messages.length < limit) {
      validateSequences(messages, Math.max(1, expected - messages.length + 1), expected, limit);
    } else {
      validateSequences(messages, expected - messages.length + 1, expected, limit);
    }
    if (lastSeq !== expected) {
      throw new Error(`page tail mismatch: expected ${expected}, got ${lastSeq}`);
    }
    expected = firstSeq - 1;
    before = firstSeq;
    read += messages.length;
    hasMore = page.response.data.hasMore === true;
    const sampleMemory = pages <= 10 || pages % 100 === 0;
    const currentRssMb = sampleMemory ? processMemoryMb(child.pid) : null;
    if (currentRssMb) {
      if (!allTimePeakRssMb || currentRssMb > allTimePeakRssMb) {
        allTimePeakRssMb = currentRssMb;
      }
      if (pages === 1) coldStartRssMb = currentRssMb;
      if (!steadyBaselineRssMb && pages === 10) {
        steadyBaselineRssMb = currentRssMb;
        steadyPeakRssMb = currentRssMb;
      }
      if (pages > warmupUntilPage
          && (!steadyPeakRssMb || currentRssMb > steadyPeakRssMb)) {
        steadyPeakRssMb = currentRssMb;
      }
    }
    if (pages <= 10 || pages % 100 === 0) {
      samples.push({
        page: pages,
        firstSeq,
        lastSeq,
        count: messages.length,
        latencyMs: Math.round(page.latencyMs * 100) / 100,
        retries: page.retries,
        serverRssMb: currentRssMb
      });
    }

    if (options.onPage) options.onPage(page, pages, child);
    if (restartAfterPages > 0 && pages === restartAfterPages) {
      await stopServer(child);
      const restarted = await startServer(options.dataDir, logs);
      child = restarted.child;
      session = await login(restarted.base);
      base = restarted.base;
      restartCount += 1;
      warmupUntilPage = pages + 300;
    }
  }

  if (maxPages === 0 && before > 0) {
    const route = `/api/chats/${encodeURIComponent(CHAT_ID)}/messages?before=${before}&limit=${limit}&segment=1`;
    const tail = await readPageWithRecovery(base, session, route, {
      requestIndex: pages + 1,
      retries: options.retries
    });
    if ((tail.response.data.messages || []).length) {
      throw new Error('history pages overlapped or did not terminate');
    }
  }

  return {
    child,
    base,
    session,
    report: {
      pages,
      messagesRead: read,
      retryCount,
      restartCount,
      coldStartRssMb,
      steadyBaselineRssMb,
      steadyPeakRssMb,
      allTimePeakRssMb,
      remainingBefore: Math.max(0, expected),
      fullHistoryConsumed: read === count || expected === 0,
      latencyMs: {
        p50: percentile(latencies, 0.5),
        p95: percentile(latencies, 0.95),
        p99: percentile(latencies, 0.99),
        max: latencies.length ? Math.max(...latencies) : null
      },
      samples
    }
  };
}

async function main() {
  const project = path.resolve(arg('project-dir', PROJECT_DIR));
  const requested = Math.max(1, Math.floor(Number(arg('messages', '10000')) || 10000));
  const batchSize = Math.max(100, Math.floor(Number(arg('batch-size', '5000')) || 5000));
  const existingDataDir = String(arg('existing-data-dir', '') || '').trim();
  const reuseData = !!existingDataDir;
  const keepData = reuseData || enabled('keep-data', '0');
  const dataDir = reuseData
    ? path.resolve(existingDataDir)
    : fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-persistent-message-soak-'));
  const logs = [];
  let child = null;
  const reportFile = path.resolve(
    arg('report', path.join(project, 'diagnostics',
      `persistent-message-soak-${new Date().toISOString().replace(/[:.]/g, '-')}.json`))
  );
  const report = {
    version: 1,
    mode: 'real-persistent-records-and-http-pages',
    startedAt: new Date().toISOString(),
    requestedMessages: requested,
    dataDir,
    serverPid: null,
    seed: null,
    baselineRssMb: null,
    peakRssMb: null,
    scan: null,
    forwardPaging: null,
    checks: {}
  };
  try {
    if (reuseData) {
      const databaseFile = path.join(dataDir, 'message-reliability.sqlite3');
      const messagesFile = path.join(dataDir, 'messages', CHAT_ID + '.jsonl');
      const database = new DatabaseSync(databaseFile, { readOnly: true });
      const row = database.prepare(
        'SELECT COUNT(*) AS count, MIN(seq) AS minSeq, MAX(seq) AS maxSeq FROM reliable_messages WHERE chat_id = ?'
      ).get(CHAT_ID);
      database.close();
      report.seed = {
        count: Number(row.count) || 0,
        minSeq: Number(row.minSeq) || 0,
        maxSeq: Number(row.maxSeq) || 0,
        databaseBytes: fs.statSync(databaseFile).size,
        jsonlBytes: fs.existsSync(messagesFile) ? fs.statSync(messagesFile).size : 0,
        seededEarlier: true
      };
      process.stdout.write(
        `[soak] reusing ${report.seed.count.toLocaleString()} persistent messages\n`
      );
    } else {
      process.stdout.write(`[soak] seeding ${requested.toLocaleString()} persistent messages\n`);
      report.seed = await seedPersistentHistory(dataDir, requested, {
        batchSize,
        onProgress: (done, total, startedAt) => {
          const elapsed = Math.max(1, Date.now() - startedAt);
          const rate = Math.round(done / (elapsed / 1000));
          if (done === total || done % Math.max(batchSize * 10, 10000) === 0) {
            process.stdout.write(
              `[soak] seeded ${done.toLocaleString()}/${total.toLocaleString()} (${rate.toLocaleString()}/s)\n`
            );
          }
        }
      });
    }
    if (report.seed.count !== requested
        || report.seed.minSeq !== 1
        || report.seed.maxSeq !== requested) {
      throw new Error('persistent seed verification failed: ' + JSON.stringify(report.seed));
    }
    if (enabled('seed-only', '0')) {
      console.log(JSON.stringify({
        mode: 'seed-only',
        dataDir,
        requestedMessages: requested,
        seed: report.seed
      }, null, 2));
      return;
    }

    let running = await startServer(dataDir, logs);
    child = running.child;
    report.serverPid = child.pid;
    let session = await login(running.base);
    report.baselineRssMb = processMemoryMb(child.pid);
    const restartAfterPages = Math.max(
      0,
      Number(arg('restart-after-pages', '5')) || 0
    );

    const scan = await runScan(running.base, session, requested, {
      dataDir,
      logs,
      child,
      diagnostics: report.circuitRecoverySamples = [],
      limit: Math.max(1, Number(arg('limit', '500')) || 500),
      retries: Math.max(1, Number(arg('retries', '8')) || 8),
      weakEvery: Math.max(0, Number(arg('weak-every', '997')) || 0),
      weakDelayMs: Math.max(0, Number(arg('weak-delay-ms', '2')) || 0),
      restartAfterPages,
      maxPages: Math.max(0, Number(arg('max-pages', '0')) || 0),
      onPage: (_page, pages, currentChild) => {
        if (pages % 100 === 0) {
          const rss = processMemoryMb(currentChild.pid);
          if (rss && (!report.peakRssMb || rss > report.peakRssMb)) report.peakRssMb = rss;
          process.stdout.write(`[soak] page ${pages.toLocaleString()} rss=${rss || '?'} MB\n`);
        }
      }
    });
    child = scan.child;
    running = { base: scan.base };
    session = scan.session;
    report.scan = scan.report;

    const forwardRoutes = [
      `/api/chats/${encodeURIComponent(CHAT_ID)}/messages?since=0&limit=100`,
      `/api/chats/${encodeURIComponent(CHAT_ID)}/messages?since=100&limit=100`
    ];
    report.forwardPaging = [];
    for (const route of forwardRoutes) {
      const page = await readPageWithRecovery(running.base, session, route, { retries: 3 });
      const messages = page.response.data.messages || [];
      report.forwardPaging.push({
        route,
        count: messages.length,
        firstSeq: messages[0] ? messages[0].seq : null,
        lastSeq: messages.length ? messages[messages.length - 1].seq : null,
        hasMore: page.response.data.hasMore === true
      });
    }

    const forwardOk = report.forwardPaging[0].firstSeq === 1
      && report.forwardPaging[0].lastSeq === 100
      && report.forwardPaging[1].firstSeq === 101
      && report.forwardPaging[1].lastSeq === Math.min(200, requested);
    const finalRss = processMemoryMb(child.pid);
    if (finalRss && (!report.peakRssMb || finalRss > report.peakRssMb)) report.peakRssMb = finalRss;
    const steadyBaselineRssMb = report.scan.steadyBaselineRssMb || report.baselineRssMb;
    const steadyPeakRssMb = Math.max(
      Number(report.scan.steadyPeakRssMb) || 0,
      Number(finalRss) || 0
    );
    report.checks = {
      persistentRowsStrictlyEqual: report.seed.count === requested,
      sequenceRangeComplete: report.seed.minSeq === 1 && report.seed.maxSeq === requested,
      networkPagesBounded: report.scan.pages > 0
        && report.scan.messagesRead <= requested
        && report.scan.samples.every((row) => row.count <= 500),
      fullHistoryConsumed: report.scan.fullHistoryConsumed,
      forwardPagingContiguous: forwardOk,
      reconnectRecovered: report.scan.restartCount > 0,
      serverAliveAtEnd: child.exitCode === null,
      rssStable: steadyBaselineRssMb !== null
        && steadyPeakRssMb > 0
        && steadyPeakRssMb <= steadyBaselineRssMb + 384
    };
    report.steadyBaselineRssMb = steadyBaselineRssMb;
    report.steadyPeakRssMb = steadyPeakRssMb;
    report.finalRssMb = finalRss;
    report.finishedAt = new Date().toISOString();
    report.durationMs = Date.parse(report.finishedAt) - Date.parse(report.startedAt);

    fs.mkdirSync(path.dirname(reportFile), { recursive: true });
    fs.writeFileSync(reportFile, JSON.stringify(report, null, 2) + '\n');
    process.stdout.write('[soak] report ' + reportFile + '\n');
    process.stdout.write('[soak] ' + JSON.stringify(report.checks) + '\n');
    if (!Object.values(report.checks).every(Boolean)) {
      process.exitCode = 1;
    }
  } catch (error) {
    report.error = {
      message: String(error && error.message || error),
      stack: String(error && error.stack || '')
    };
    report.finishedAt = new Date().toISOString();
    try {
      fs.mkdirSync(path.dirname(reportFile), { recursive: true });
      fs.writeFileSync(reportFile, JSON.stringify(report, null, 2) + '\n');
      process.stderr.write('[soak] failure report ' + reportFile + '\n');
    } catch (_) { }
    process.stderr.write('[soak] failed: ' + report.error.message + '\n');
    process.exitCode = 1;
  } finally {
    await stopServer(child);
    if (!keepData) {
      try { safeRemoveTempDir(dataDir); } catch (error) {
        process.stderr.write('[soak] cleanup failed: ' + String(error.message || error) + '\n');
      }
    } else {
      process.stdout.write('[soak] kept data ' + dataDir + '\n');
    }
  }
}

module.exports = {
  CHAT_ID,
  ALICE_ID,
  BOB_ID,
  seedPersistentHistory,
  safeRemoveTempDir
};

if (require.main === module) {
  main().catch((error) => {
    console.error(error.stack || error);
    process.exitCode = 1;
  });
}
