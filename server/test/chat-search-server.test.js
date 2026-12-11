'use strict';

const assert = require('assert');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const {
  CHAT_ID,
  ALICE_ID,
  seedPersistentHistory,
  safeRemoveTempDir
} = require('../tools/persistent-message-soak');

const serverDir = path.resolve(__dirname, '..');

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
    'x-device-id': 'chat-search-server-test'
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
    password: 'test123456'
  });
  assert.strictEqual(response.status, 200, JSON.stringify(response.data));
  const setCookies = response.headers.getSetCookie
    ? response.headers.getSetCookie()
    : [response.headers.get('set-cookie') || ''];
  const cookie = String(setCookies[0] || '').split(';')[0];
  assert.ok(cookie);
  return cookie;
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-chat-search-http-'));
  let child = null;
  const logs = [];
  try {
    const total = 360;
    await seedPersistentHistory(dataDir, total, { batchSize: 180 });
    const port = await freePort();
    const base = 'http://127.0.0.1:' + port;
    child = spawn(process.execPath, ['server.js'], {
      cwd: serverDir,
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
        MESSAGE_HISTORY_FILE_MERGE_MAX_BYTES: '0',
        API_MAX_PER_WINDOW: '1000000'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitForHealth(base, child, logs);
    const cookie = await login(base);

    let response = await call(
      base,
      cookie,
      'GET',
      `/api/chats/${CHAT_ID}/search?q=${encodeURIComponent('真实')}&limit=25`
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual(response.data.total, total);
    assert.strictEqual(response.data.hasMore, true);
    assert.deepStrictEqual(
      response.data.messages.map((message) => message.seq),
      Array.from({ length: 25 }, (_, index) => total - index)
    );

    response = await call(
      base,
      cookie,
      'GET',
      `/api/chats/${CHAT_ID}/search?q=${encodeURIComponent('持久化')}&limit=25&before=336`
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual(response.data.total, total);
    assert.deepStrictEqual(
      response.data.messages.map((message) => message.seq),
      Array.from({ length: 25 }, (_, index) => 335 - index)
    );

    response = await call(
      base,
      cookie,
      'GET',
      `/api/chats/${CHAT_ID}/search?q=${encodeURIComponent('消息')}`
        + `&memberId=${encodeURIComponent(ALICE_ID)}&kind=text&limit=100`
    );
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual(response.data.total, total / 2);
    assert.ok(response.data.messages.every((message) => message.senderId === ALICE_ID));

    console.log('chat-search-server: passed');
  } finally {
    if (child && child.exitCode === null) child.kill();
    await new Promise((resolve) => setTimeout(resolve, 350));
    try { safeRemoveTempDir(dataDir); } catch (_) { }
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
