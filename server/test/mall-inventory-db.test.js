'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { MallInventoryDatabase } = require('../lib/mall-inventory-db');
const DEFAULT_WORKERS = 8;
const DEFAULT_ATTEMPTS = 50;
const DEFAULT_STOCK = 100;

async function workerMode() {
  const db = new MallInventoryDatabase({ file: process.env.MALL_DB_FILE });
  const worker = Number(process.env.MALL_DB_WORKER) || 0;
  const attempts = Number(process.env.MALL_DB_ATTEMPTS) || 50;
  let created = 0;
  let outOfStock = 0;
  for (let index = 0; index < attempts; index += 1) {
    try {
      const result = db.createOrder({
        id: `order-${worker}-${index}`,
        userId: `user-${worker}`,
        buyer: `User ${worker}`,
        lines: [{ pid: 'p1', title: 'Limited', price: 10, count: 1 }],
        total: 10,
        paid: true,
        status: 'wait',
        stockApplied: false,
        stockReleased: false,
        logistics: []
      });
      if (result.created) created += 1;
    } catch (error) {
      if (error.code === 'OUT_OF_STOCK') outOfStock += 1;
      else throw error;
    }
  }
  db.close();
  process.stdout.write(JSON.stringify({ worker, created, outOfStock }));
}

function runWorker(file, worker, attempts) {
  return new Promise((resolve, reject) => {
    const child = spawn(process.execPath, [__filename], {
      env: Object.assign({}, process.env, {
        MALL_DB_FILE: file,
        MALL_DB_WORKER: String(worker),
        MALL_DB_ATTEMPTS: String(attempts)
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    let stdout = '';
    let stderr = '';
    child.stdout.on('data', (chunk) => { stdout += chunk.toString(); });
    child.stderr.on('data', (chunk) => { stderr += chunk.toString(); });
    child.on('exit', (code) => {
      if (code !== 0) return reject(new Error(stderr || `worker ${worker} exited ${code}`));
      try { resolve(JSON.parse(stdout)); } catch (error) { reject(error); }
    });
  });
}

async function main() {
  if (process.env.MALL_DB_FILE && process.env.MALL_DB_WORKER !== undefined) {
    await workerMode();
    return;
  }
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'mall-inventory-'));
  const file = path.join(dir, 'mall.sqlite');
  const workersCount = Math.max(1,
    Number(process.env.MALL_DB_WORKERS) || DEFAULT_WORKERS);
  const attempts = Math.max(1,
    Number(process.env.MALL_DB_ATTEMPTS) || DEFAULT_ATTEMPTS);
  const stock = Math.max(1,
    Number(process.env.MALL_DB_STOCK) || DEFAULT_STOCK);
  try {
    const seed = new MallInventoryDatabase({ file });
    seed.syncProducts([{ id: 'p1', title: 'Limited', stock }]);
    seed.close();

    const workers = await Promise.all(
      Array.from({ length: workersCount }, (_, index) =>
        runWorker(file, index, attempts))
    );
    const created = workers.reduce((sum, row) => sum + row.created, 0);
    const outOfStock = workers.reduce((sum, row) => sum + row.outOfStock, 0);
    assert.strictEqual(created, Math.min(stock, workersCount * attempts));
    assert.strictEqual(outOfStock, Math.max(0, workersCount * attempts - stock));

    const db = new MallInventoryDatabase({ file });
    assert.strictEqual(db.stock('p1'), 0);
    assert.strictEqual(db.stats().orders, Math.min(stock, workersCount * attempts));
    const order = db.listOrders({ limit: 1 })[0];
    const cancelled = db.cancelOrder(order.id, order.userId);
    assert.strictEqual(cancelled.status, 'cancel');
    assert.strictEqual(db.stock('p1'), 1);
    assert.throws(() => db.cancelOrder(order.id, order.userId), /不能取消/);
    assert.strictEqual(db.stock('p1'), 1, 'repeat cancel must not restore twice');

    const replay = db.createOrder(order);
    assert.strictEqual(replay.created, false);
    assert.strictEqual(db.stock('p1'), 1, 'replay must not deduct stock twice');
    db.close();
    console.log('mall-inventory-db: passed');
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
