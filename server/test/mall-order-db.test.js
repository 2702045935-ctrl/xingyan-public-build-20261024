'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { MallInventoryDatabase } = require('../lib/mall-inventory-db');

const SERVER_DIR = path.resolve(__dirname, '..');
const SECRET = crypto.randomBytes(32).toString('hex');
const USERS = Math.max(2, Number(process.env.MALL_ORDER_USERS) || 30);
const STOCK = Math.max(1, Number(process.env.MALL_ORDER_STOCK) || 10);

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

function user(index) {
  return {
    id: 'u_mall_' + index,
    username: 'mall_' + index,
    nickname: 'Mall ' + index,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 1000,
    transferLimit: 20000,
    createdAt: '2026-01-01T00:00:00.000Z',
    tokenVersion: 0,
    phoneSession: 0
  };
}

function token(userId) {
  const payload = Buffer.from(JSON.stringify({
    sub: userId,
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
  throw new Error('mall order server start timeout:\n' + logs.join(''));
}

async function main() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'mall-order-db-'));
  const port = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  const users = Array.from({ length: USERS }, (_, index) => user(index));
  let child;
  try {
    fs.mkdirSync(path.join(dir, 'messages'), { recursive: true });
    fs.writeFileSync(path.join(dir, 'secret.key'), SECRET);
    fs.writeFileSync(path.join(dir, 'users.json'), JSON.stringify({ users }));
    fs.writeFileSync(path.join(dir, 'friendships.json'), JSON.stringify({ friendships: [] }));
    fs.writeFileSync(path.join(dir, 'chats.json'), JSON.stringify({ chats: [] }));
    fs.writeFileSync(path.join(dir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));
    fs.writeFileSync(path.join(dir, 'im.json'), JSON.stringify({ allowStranger: true }));
    fs.writeFileSync(path.join(dir, 'mall.json'), JSON.stringify({
      name: 'DB Mall',
      slogan: '',
      banners: [],
      categories: ['Test'],
      products: [{
        id: 'p1',
        em: '📦',
        title: 'Limited',
        price: 10,
        orig: 10,
        sold: '0',
        grp: 2,
        tags: [],
        shop: 'Test',
        cate: 'Test',
        stock: STOCK,
        on: true
      }]
    }));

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

    const responses = await Promise.all(users.map(async (buyer, index) => {
      const response = await fetch(base + '/api/mall/order', {
        method: 'POST',
        headers: {
          Cookie: 'chris_chat_session=' + encodeURIComponent(token(buyer.id)),
          'Content-Type': 'application/json',
          'x-device-kind': 'desktop',
          'x-device-id': 'mall-order-test-' + index
        },
        body: JSON.stringify({
          id: 'order-' + index,
          items: [{ pid: 'p1', title: 'Limited', price: 10, count: 1 }],
          total: 10,
          paid: true,
          status: 'wait',
          address: 'Test',
          payWay: 'wallet'
        })
      });
      return {
        status: response.status,
        userId: buyer.id,
        orderId: 'order-' + index
      };
    }));
    assert.strictEqual(responses.filter((row) => row.status === 200).length, STOCK);
    assert.strictEqual(responses.filter((row) => row.status === 409).length, USERS - STOCK);
    assert.strictEqual(responses.filter((row) => row.status !== 200 && row.status !== 409).length, 0);

    const inventory = new MallInventoryDatabase({
      file: path.join(dir, 'mall.sqlite')
    });
    assert.strictEqual(inventory.stock('p1'), 0);
    assert.strictEqual(inventory.stats().orders, STOCK);
    inventory.close();

    const winner = responses.find((row) => row.status === 200);
    const cancelled = await fetch(base + '/api/mall/order/cancel', {
      method: 'POST',
      headers: {
        Cookie: 'chris_chat_session=' + encodeURIComponent(token(winner.userId)),
        'Content-Type': 'application/json',
        'x-device-kind': 'desktop',
        'x-device-id': 'mall-order-cancel'
      },
      body: JSON.stringify({ id: winner.orderId })
    });
    const cancelText = await cancelled.text();
    assert.strictEqual(cancelled.status, 200, cancelText);

    const afterCancel = new MallInventoryDatabase({
      file: path.join(dir, 'mall.sqlite')
    });
    assert.strictEqual(afterCancel.stock('p1'), 1);
    afterCancel.close();

    const catalog = await (await fetch(base + '/api/mall')).json();
    assert.strictEqual(catalog.data.products[0].stock, 1);

    const health = await (await fetch(base + '/api/health')).json();
    assert.strictEqual(health.data.mall.inventory.ok, true);
    assert.strictEqual(health.data.mall.inventory.orders, STOCK);
    console.log('mall-order-db: passed');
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
