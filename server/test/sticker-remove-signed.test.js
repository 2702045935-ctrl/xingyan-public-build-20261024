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
const USER_ID = 'u_sticker_signed';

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

function token() {
  const payload = Buffer.from(JSON.stringify({
    sub: USER_ID,
    v: 0,
    exp: Date.now() + 60 * 60 * 1000,
    k: 'desktop'
  })).toString('base64url');
  const signature = crypto.createHmac('sha256', SECRET)
    .update(payload)
    .digest('base64url');
  return payload + '.' + signature;
}

async function waitHealth(base, child, logs) {
  for (let index = 0; index < 160; index += 1) {
    if (child.exitCode !== null) throw new Error(logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('sticker server start timeout:\n' + logs.join(''));
}

async function call(base, method, route, body) {
  const response = await fetch(base + route, {
    method,
    headers: {
      Cookie: 'chris_chat_session=' + encodeURIComponent(token()),
      'Content-Type': 'application/json',
      'x-device-kind': 'desktop',
      'x-device-id': 'sticker-delete-test'
    },
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  const envelope = text ? JSON.parse(text) : {};
  return {
    status: response.status,
    data: envelope.data !== undefined ? envelope.data : envelope
  };
}

async function main() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sticker-delete-'));
  const port = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  let child;
  try {
    fs.mkdirSync(path.join(dir, 'messages'), { recursive: true });
    fs.writeFileSync(path.join(dir, 'secret.key'), SECRET);
    fs.writeFileSync(path.join(dir, 'users.json'), JSON.stringify({
      users: [{
        id: USER_ID,
        username: 'sticker_signed',
        nickname: 'Sticker Signed',
        avatar: '',
        bio: '',
        phone: '',
        gender: 'secret',
        balance: 0,
        transferLimit: 20000,
        createdAt: '2026-01-01T00:00:00.000Z',
        tokenVersion: 0,
        phoneSession: 0
      }]
    }));
    fs.writeFileSync(path.join(dir, 'friendships.json'), JSON.stringify({ friendships: [] }));
    fs.writeFileSync(path.join(dir, 'chats.json'), JSON.stringify({ chats: [] }));
    fs.writeFileSync(path.join(dir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dir,
        PORT: String(port),
        TURN_PORT: String(await freePort()),
        CHRIS_LOCAL_ONLY: '1',
        RESOURCE_BREAKER_ENABLED: '0',
        AML_RUNTIME_ENABLED: '0',
        DISABLE_STARTUP_BOT_BACKFILL: '1'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitHealth(base, child, logs);

    const raw = '/uploads/captured-sticker.png';
    let response = await call(base, 'POST', '/api/stickers/add', { sticker: raw });
    assert.strictEqual(response.status, 200);
    response = await call(base, 'GET', '/api/stickers');
    assert.strictEqual(response.data.mine.singles.length, 1);
    const signed = response.data.mine.singles[0];
    assert.match(signed, /^\/uploads\/captured-sticker\.png\?e=\d+&s=/);

    response = await call(base, 'POST', '/api/stickers/recent', { sticker: signed });
    assert.strictEqual(response.status, 200);
    response = await call(base, 'POST', '/api/stickers/remove', { sticker: signed });
    assert.strictEqual(response.status, 200);

    response = await call(base, 'GET', '/api/stickers');
    assert.strictEqual(response.data.mine.singles.length, 0);
    assert.strictEqual(response.data.mine.recent.length, 0);
    console.log('sticker-remove-signed: passed');
  } finally {
    if (child && child.exitCode === null) child.kill();
    await new Promise((resolve) => setTimeout(resolve, 200));
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
