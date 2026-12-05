'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { PerpetualRuntime } = require('../lib/perpetual-runtime');

async function boundedStorage(root) {
  const databaseFile = path.join(root, 'bounded-storage.sqlite3');
  const runtime = new PerpetualRuntime({
    databaseFile,
    maxQueue: 1000,
    maxConcurrency: 32,
    maxCompletedTasks: 500,
    checkpointDelayMs: 2
  });
  runtime.on('error', (error) => { throw error; });
  let executed = 0;
  runtime.handle('bounded-storage', async () => { executed += 1; });
  for (let batch = 0; batch < 5; batch += 1) {
    await Promise.all(Array.from({ length: 1000 }, (_, offset) =>
      runtime.submit({
        id: `bounded-${batch}-${offset}`,
        type: 'bounded-storage',
        payload: { batch, offset }
      })));
    assert.strictEqual(await runtime.waitForIdle(30_000), true);
  }
  await runtime.flush();
  runtime.checkpoint();
  const stats = runtime.storageStats();
  assert.strictEqual(executed, 5000);
  assert.strictEqual(stats.jobs, 0);
  assert.ok(stats.completed <= 500, JSON.stringify(stats));
  assert.strictEqual(stats.deadLetters, 0);
  assert.ok(stats.databaseBytes + stats.walBytes < 20 * 1024 * 1024,
    JSON.stringify(stats));
  await runtime.stop();
  return stats;
}

async function diskLimitRecovery(root) {
  const databaseFile = path.join(root, 'disk-limit.sqlite3');
  const accepted = [];
  const first = new PerpetualRuntime({
    databaseFile,
    autoStart: false,
    maxQueue: 200,
    checkpointDelayMs: 0,
    sqliteMaxPageCount: 256
  });
  first.on('error', () => {});
  let failure = null;
  for (let index = 0; index < 100; index += 1) {
    const id = 'disk-task-' + index;
    try {
      await first.submit({
        id,
        type: 'disk-task',
        payload: { body: 'x'.repeat(64 * 1024) }
      });
      accepted.push(id);
    } catch (error) {
      failure = error;
      break;
    }
  }
  assert.ok(accepted.length > 0, 'at least one task must persist before full');
  assert.ok(failure, 'database page limit must eventually reject persistence');
  await first.stop().catch(() => {});

  const executed = [];
  const recovered = new PerpetualRuntime({
    databaseFile,
    maxQueue: 200,
    maxConcurrency: 4,
    checkpointDelayMs: 0
  });
  recovered.on('error', (error) => { throw error; });
  recovered.handle('disk-task', async (payload, context) => {
    assert.strictEqual(payload.body.length, 64 * 1024);
    executed.push(context.id);
  });
  recovered.start();
  assert.strictEqual(await recovered.waitForIdle(30_000), true);
  assert.deepStrictEqual(executed.sort(), accepted.slice().sort());
  const stats = recovered.storageStats();
  assert.strictEqual(stats.jobs, 0);
  assert.strictEqual(stats.deadLetters, 0);
  await recovered.stop();
  return {
    acceptedBeforeFull: accepted.length,
    failure: String(failure && failure.message || failure).slice(0, 200),
    recovered: executed.length
  };
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-storage-test-'));
  const keepAlive = setInterval(() => {}, 1000);
  try {
    const bounded = await boundedStorage(root);
    const disk = await diskLimitRecovery(root);
    console.log(JSON.stringify({ bounded, disk, pass: true }, null, 2));
    console.log('perpetual-runtime-storage: passed');
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
