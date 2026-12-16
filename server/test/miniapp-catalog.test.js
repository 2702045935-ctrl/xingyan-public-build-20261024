'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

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

function user(id, username, nickname) {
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

async function waitForHealth(base, child, logs) {
  for (let i = 0; i < 100; i++) {
    if (child.exitCode !== null) {
      throw new Error('测试服务器提前退出：\n' + logs.join(''));
    }
    try {
      const response = await fetch(base + '/api/health');
      if (response.ok) return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('测试服务器启动超时：\n' + logs.join(''));
}

async function call(base, cookie, method, url, body) {
  const headers = { 'x-device-kind': 'desktop' };
  if (cookie) headers.Cookie = cookie;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + url, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let envelope = {};
  try { envelope = text ? JSON.parse(text) : {}; } catch (_) {}
  return {
    status: response.status,
    data: envelope.data !== undefined ? envelope.data : envelope,
    headers: response.headers
  };
}

async function login(base, username) {
  const response = await call(base, '', 'POST', '/api/login', {
    username,
    password: PASSWORD
  });
  assert.equal(response.status, 200, JSON.stringify(response.data));
  const cookie = (response.headers.getSetCookie
    ? response.headers.getSetCookie()[0]
    : response.headers.get('set-cookie') || '').split(';')[0];
  assert.ok(cookie);
  return cookie;
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-miniapp-catalog-'));
  const port = await freePort();
  const turnPort = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  let child;

  const items = [];
  for (let i = 0; i < 350; i++) {
    const food = i % 2 === 0;
    items.push({
      id: 'ma_test_' + i,
      name: (i === 173 ? 'Target 星言工具 ' : '服务 ' + i),
      desc: food ? '餐饮点餐' : '通用工具箱',
      icon: '🧩',
      kind: 'mini',
      url: '/miniapps/' + i + '/index.html',
      category: food ? 'food' : 'tools',
      capabilities: food ? ['点餐', '外卖'] : ['工具'],
      provider: '星言开放平台',
      featured: i < 3,
      version: '1.0.' + i,
      enabled: true
    });
  }

  try {
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
      users: [user('u_miniapp_catalog', 'miniapp_catalog', 'Catalog')]
    }, null, 2));
    fs.writeFileSync(path.join(dataDir, 'security.json'),
      JSON.stringify({ sliderLogin: 0 }, null, 2));
    fs.writeFileSync(path.join(dataDir, 'miniapps.json'),
      JSON.stringify({ items }, null, 2));

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        PORT: String(port),
        TURN_PORT: String(turnPort),
        CHRIS_LOCAL_ONLY: '1',
        RESOURCE_BREAKER_ENABLED: '0'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitForHealth(base, child, logs);
    const cookie = await login(base, 'miniapp_catalog');

    const legacy = await call(base, cookie, 'GET', '/api/miniapps');
    assert.equal(legacy.status, 200, JSON.stringify(legacy.data));
    assert.equal(legacy.data.items.length, 350,
      'legacy catalog must no longer be truncated at 200 entries');

    const first = await call(base, cookie, 'GET',
      '/api/miniapps?page=1&limit=60');
    assert.equal(first.status, 200, JSON.stringify(first.data));
    assert.equal(first.data.items.length, 60);
    assert.equal(first.data.total, 350);
    assert.equal(first.data.hasMore, true);
    assert.equal(first.data.categoryCounts.food, 175);
    assert.equal(first.data.categoryCounts.tools, 175);
    assert.equal(first.data.items[0].featured, true,
      'featured entries must rank first without losing admin order');
    assert.equal(first.data.items[0].runtime, '');

    const last = await call(base, cookie, 'GET',
      '/api/miniapps?page=6&limit=60');
    assert.equal(last.data.items.length, 50);
    assert.equal(last.data.hasMore, false);

    const search = await call(base, cookie, 'GET',
      '/api/miniapps?q=Target&page=1&limit=60');
    assert.equal(search.data.total, 1);
    assert.equal(search.data.items[0].id, 'ma_test_173');

    const food = await call(base, cookie, 'GET',
      '/api/miniapps?category=food&page=1&limit=60');
    assert.equal(food.data.total, 175);
    assert.ok(food.data.items.every((x) => x.category === 'food'));

    console.log('miniapp-catalog: passed');
  } finally {
    if (child && child.exitCode === null) {
      child.kill();
      await new Promise((resolve) => setTimeout(resolve, 80));
    }
    try { fs.rmSync(dataDir, { recursive: true, force: true }); } catch (_) {}
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exit(1);
});
