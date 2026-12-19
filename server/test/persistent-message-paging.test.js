'use strict';

const assert = require('assert');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { DatabaseSync } = require('node:sqlite');
const {
  CHAT_ID,
  seedPersistentHistory,
  safeRemoveTempDir
} = require('../tools/persistent-message-soak');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'test123456';

function freePort() {
  return new Promise((resolve, reject) => {
    const socket = net.createServer();
    socket.once('error', reject);
    socket.listen(0, '127.0.0.1', () => {
      const port = socket.address().port;
      socket.close(() => resolve(port));
    });
  });
}

async function waitForHealth(base, child, logs) {
  for (let attempt = 0; attempt < 300; attempt += 1) {
    if (child.exitCode !== null) throw new Error('server exited:\n' + logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) { }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('server start timeout:\n' + logs.join(''));
}

async function call(base, cookie, method, route, body) {
  const headers = {
    'x-device-kind': 'desktop',
    'x-device-id': 'persistent-paging-test'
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
  assert.strictEqual(response.status, 200, JSON.stringify(response.data));
  const cookie = (response.headers.getSetCookie
    ? response.headers.getSetCookie()[0]
    : response.headers.get('set-cookie') || '').split(';')[0];
  assert.ok(cookie);
  return cookie;
}

async function startServer(dataDir) {
  const port = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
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
      MESSAGE_RELIABILITY_FORCE_PAGED_READ: '1',
      MESSAGE_HISTORY_FILE_MERGE_MAX_BYTES: '0',
      API_MAX_PER_WINDOW: '1000000'
    }),
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true
  });
  child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
  child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
  await waitForHealth(base, child, logs);
  return { child, base, logs };
}

async function stopServer(child) {
  if (child && child.exitCode === null) child.kill();
  await new Promise((resolve) => setTimeout(resolve, 350));
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-persistent-message-soak-test-'));
  let child = null;
  try {
    const total = 1203;
    const seed = await seedPersistentHistory(dataDir, total, { batchSize: 200 });
    assert.deepStrictEqual(
      { count: seed.count, minSeq: seed.minSeq, maxSeq: seed.maxSeq },
      { count: total, minSeq: 1, maxSeq: total }
    );
    fs.writeFileSync(
      path.join(dataDir, 'im.json'),
      JSON.stringify({ recallMinutes: 2 }),
      'utf8'
    );
    const oldMessageId = 'm_persist_000001001';
    const database = new DatabaseSync(
      path.join(dataDir, 'message-reliability.sqlite3')
    );
    database.prepare(
      'UPDATE reliable_messages SET created_at = ? WHERE message_id = ?'
    ).run(new Date(Date.now() - 3 * 60 * 60 * 1000).toISOString(), oldMessageId);
    database.close();
    const running = await startServer(dataDir);
    child = running.child;
    const cookie = await login(running.base);

    let response = await call(
      running.base,
      cookie,
      'GET',
      `/api/chats/${CHAT_ID}/messages?limit=100&segment=1`
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.deepStrictEqual(
      response.data.messages.map((message) => message.seq),
      Array.from({ length: 100 }, (_, index) => total - 99 + index)
    );
    assert.strictEqual(response.data.hasMore, true);
    assert.strictEqual(response.data.chat.lastMessage.id, `m_persist_${String(total).padStart(9, '0')}`);
    assert.strictEqual(response.data.chat.unread, 99,
      'long-history unread count must use the bounded summary window and cap at 99+');

    const before = response.data.messages[0].seq;
    response = await call(
      running.base,
      cookie,
      'GET',
      `/api/chats/${CHAT_ID}/messages?before=${before}&limit=100&segment=1`
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.deepStrictEqual(
      response.data.messages.map((message) => message.seq),
      Array.from({ length: 100 }, (_, index) => before - 100 + index)
    );
    assert.ok(response.data.messages.every((message) => message.seq < before));

    const anotherUsersId = 'm_persist_000001202';
    response = await call(
      running.base,
      cookie,
      'POST',
      `/api/messages/${anotherUsersId}/recall`,
      { chatId: CHAT_ID }
    );
    assert.strictEqual(response.status, 422, JSON.stringify(response.data));
    assert.ok(String(response.data.error || '').includes('只能撤回自己的消息'));

    response = await call(
      running.base,
      cookie,
      'POST',
      `/api/messages/${oldMessageId}/recall`,
      { chatId: CHAT_ID }
    );
    assert.strictEqual(response.status, 422, JSON.stringify(response.data));
    assert.ok(String(response.data.error || '').includes('超过 2 分钟'));

    fs.writeFileSync(
      path.join(dataDir, 'im.json'),
      JSON.stringify({ recallMinutes: 0 }),
      'utf8'
    );
    response = await call(
      running.base,
      cookie,
      'POST',
      '/api/messages/m_persist_000001201/recall',
      { chatId: CHAT_ID }
    );
    assert.strictEqual(response.status, 422, JSON.stringify(response.data));
    assert.ok(String(response.data.error || '').includes('管理员关闭了消息撤回'));
    fs.writeFileSync(
      path.join(dataDir, 'im.json'),
      JSON.stringify({ recallMinutes: 2 }),
      'utf8'
    );

    const latestId = `m_persist_${String(total).padStart(9, '0')}`;
    response = await call(
      running.base,
      cookie,
      'POST',
      `/api/messages/${latestId}/recall`,
      { chatId: CHAT_ID }
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));

    response = await call(
      running.base,
      cookie,
      'GET',
      `/api/chats/${CHAT_ID}/messages?limit=100&segment=1`
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const recalled = response.data.messages.find((message) => message.id === latestId);
    assert.ok(recalled && recalled.recalled === true,
      'bounded page did not reflect the recalled state from the durable store');
    assert.strictEqual(response.data.chat.lastMessage.id, latestId);

    console.log('persistent-message-paging: passed');
  } finally {
    await stopServer(child);
    safeRemoveTempDir(dataDir);
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
