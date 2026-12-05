'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const {
  PerpetualRuntime,
  QueueFullError
} = require('../lib/perpetual-runtime');

async function basicProcessing(root) {
  const databaseFile = path.join(root, 'basic.sqlite3');
  const seen = new Set();
  const runtime = new PerpetualRuntime({
    databaseFile,
    maxQueue: 64,
    maxConcurrency: 8,
    checkpointDelayMs: 0
  });
  runtime.on('error', (error) => { throw error; });
  runtime.handle('deliver', async (payload) => {
    await new Promise((resolve) => setTimeout(resolve, 2));
    assert.ok(!seen.has(payload.id), 'task must not be concurrently duplicated');
    seen.add(payload.id);
  });
  await Promise.all(Array.from({ length: 32 }, (_, index) =>
    runtime.submit({
      id: 'basic-' + index,
      type: 'deliver',
      payload: { id: index }
    })));
  assert.strictEqual(await runtime.waitForIdle(5000), true);
  assert.strictEqual(seen.size, 32);
  assert.strictEqual(runtime.stats.completed, 32);
  assert.ok(runtime.stats.checkpoints > 0);
  assert.strictEqual(runtime.snapshot().storage, 'sqlite-wal');
  assert.strictEqual(runtime.snapshot().queued, 0);
  await runtime.stop();
}

async function retryAndDeadLetter(root) {
  const retryFile = path.join(root, 'retry.sqlite3');
  const attempts = new Map();
  const runtime = new PerpetualRuntime({
    databaseFile: retryFile,
    maxConcurrency: 2,
    maxAttempts: 3,
    retryBaseMs: 5,
    retryMaxMs: 20,
    checkpointDelayMs: 0
  });
  runtime.on('error', (error) => { throw error; });
  runtime.handle('retry', async (payload) => {
    const count = (attempts.get(payload.id) || 0) + 1;
    attempts.set(payload.id, count);
    if (count < 3) throw new Error('transient');
  });
  runtime.handle('poison', async () => {
    throw new Error('poison');
  });
  await runtime.submit({
    id: 'retry-once',
    type: 'retry',
    payload: { id: 'retry-once' }
  });
  await runtime.submit({
    id: 'poison-once',
    type: 'poison',
    payload: null
  });
  assert.strictEqual(await runtime.waitForIdle(5000), true);
  assert.strictEqual(attempts.get('retry-once'), 3);
  assert.strictEqual(runtime.stats.completed, 1);
  assert.strictEqual(runtime.stats.retried, 4);
  assert.strictEqual(runtime.stats.deadLettered, 1);
  assert.strictEqual(runtime.deadLetters[0].id, 'poison-once');
  assert.strictEqual(runtime.deadLetters[0].attempts, 3);
  await runtime.stop();
}

async function recoverAfterRestart(root) {
  const databaseFile = path.join(root, 'recovery.sqlite3');
  const first = new PerpetualRuntime({
    databaseFile,
    autoStart: false,
    maxQueue: 16,
    checkpointDelayMs: 0
  });
  first.on('error', (error) => { throw error; });
  for (let index = 0; index < 10; index += 1) {
    first.submit({
      id: 'recover-' + index,
      type: 'recover',
      payload: { index }
    }, { durable: false });
  }
  await first.flush();
  await first.stop();

  const recovered = [];
  const second = new PerpetualRuntime({
    databaseFile,
    maxConcurrency: 4,
    checkpointDelayMs: 0
  });
  second.on('error', (error) => { throw error; });
  second.handle('recover', async (payload) => {
    recovered.push(payload.index);
  });
  second.start();
  assert.strictEqual(await second.waitForIdle(5000), true);
  assert.strictEqual(second.stats.recoveredJobs, 10);
  assert.deepStrictEqual(recovered.sort((a, b) => a - b),
    Array.from({ length: 10 }, (_, index) => index));
  await second.stop();
}

async function boundedQueue(root) {
  const runtime = new PerpetualRuntime({
    databaseFile: path.join(root, 'bounded.sqlite3'),
    autoStart: false,
    maxQueue: 3,
    checkpointDelayMs: 0
  });
  runtime.on('error', (error) => { throw error; });
  for (let index = 0; index < 3; index += 1) {
    await runtime.submit({
      id: 'bounded-' + index,
      type: 'bounded',
      payload: { index }
    });
  }
  await assert.rejects(
    runtime.submit({ id: 'overflow', type: 'bounded', payload: {} }),
    (error) => error instanceof QueueFullError && error.code === 'QUEUE_FULL'
  );
  assert.strictEqual(runtime.snapshot().queued, 3);
  await runtime.stop();
}

async function migrateLegacyJson(root) {
  const stateFile = path.join(root, 'legacy.json');
  const legacy = new PerpetualRuntime({
    stateFile,
    autoStart: false,
    checkpointDelayMs: 0
  });
  legacy.on('error', (error) => { throw error; });
  await legacy.submit({
    id: 'legacy-task',
    type: 'migrate',
    payload: { source: 'json' }
  });
  await legacy.stop();

  let migrated = null;
  const databaseFile = path.join(root, 'migrated.sqlite3');
  const runtime = new PerpetualRuntime({
    stateFile,
    databaseFile,
    checkpointDelayMs: 0
  });
  runtime.on('error', (error) => { throw error; });
  runtime.handle('migrate', async (payload) => {
    migrated = payload.source;
  });
  runtime.start();
  assert.strictEqual(await runtime.waitForIdle(5000), true);
  assert.strictEqual(migrated, 'json');
  assert.strictEqual(runtime.snapshot().storage, 'sqlite-wal');
  await runtime.stop();
}

async function resourceCooling(root) {
  let rssMb = 2048;
  const runtime = new PerpetualRuntime({
    databaseFile: path.join(root, 'cooling.sqlite3'),
    maxConcurrency: 2,
    maxRssMb: 1024,
    coolingMs: 20,
    checkpointDelayMs: 0,
    rssProvider: () => rssMb
  });
  runtime.on('error', (error) => { throw error; });
  runtime.handle('cooling', async () => {});
  const pressure = new Promise((resolve) => {
    runtime.once('resource-pressure', resolve);
  });
  runtime.submit({ id: 'cooling-task', type: 'cooling', payload: null });
  await pressure;
  assert.strictEqual(runtime.state, 'cooling');
  assert.strictEqual(runtime.stats.coolingEntries, 1);
  rssMb = 128;
  assert.strictEqual(await runtime.waitForIdle(5000), true);
  assert.strictEqual(runtime.stats.completed, 1);
  await runtime.stop();
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-perpetual-test-'));
  const keepAlive = setInterval(() => {}, 1000);
  try {
    await basicProcessing(root);
    await retryAndDeadLetter(root);
    await recoverAfterRestart(root);
    await boundedQueue(root);
    await migrateLegacyJson(root);
    await resourceCooling(root);
    console.log('perpetual-runtime: passed');
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 5 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
