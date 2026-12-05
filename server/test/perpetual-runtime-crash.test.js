'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { fork } = require('child_process');
const { DatabaseSync } = require('node:sqlite');
const { PerpetualRuntime } = require('../lib/perpetual-runtime');

const childMode = process.env.XINGYAN_PERPETUAL_CHILD === '1';

async function runChild() {
  const databaseFile = process.env.XINGYAN_PERPETUAL_DB;
  const effectFile = process.env.XINGYAN_PERPETUAL_EFFECTS;
  const effects = new DatabaseSync(effectFile);
  effects.exec('PRAGMA journal_mode = WAL;');
  effects.exec('PRAGMA synchronous = FULL;');
  effects.exec(`
    CREATE TABLE IF NOT EXISTS effects (
      id TEXT PRIMARY KEY,
      applied_at INTEGER NOT NULL
    )
  `);
  const effect = effects.prepare(
    'INSERT OR IGNORE INTO effects(id, applied_at) VALUES (?, ?)'
  );
  const runtime = new PerpetualRuntime({
    databaseFile,
    maxConcurrency: 4,
    checkpointDelayMs: 2
  });
  runtime.on('error', (error) => {
    if (process.send) process.send({ type: 'error', error: String(error.stack || error) });
  });
  runtime.handle('business-effect', async (payload) => {
    await new Promise((resolve) => setTimeout(resolve, 5));
    effect.run(String(payload.id), Date.now());
  });
  runtime.on('task-complete', (row) => {
    if (process.send) process.send({ type: 'processed', id: row.id });
  });
  runtime.once('idle', async () => {
    if (process.send) {
      process.send({
        type: 'drained',
        stats: runtime.snapshot().stats
      });
    }
    await runtime.stop();
    effects.close();
    process.exit(0);
  });
  const keepAlive = setInterval(() => {}, 1000);
  process.on('exit', () => {
    clearInterval(keepAlive);
    try { effects.close(); } catch (_) {}
  });
  runtime.start();
}

function startWorker(databaseFile, effectFile) {
  const child = fork(__filename, [], {
    env: Object.assign({}, process.env, {
      XINGYAN_PERPETUAL_CHILD: '1',
      XINGYAN_PERPETUAL_DB: databaseFile,
      XINGYAN_PERPETUAL_EFFECTS: effectFile
    }),
    stdio: ['ignore', 'inherit', 'inherit', 'ipc']
  });
  const messages = [];
  child.on('message', (message) => messages.push(message));
  const exited = new Promise((resolve) => {
    child.once('exit', (code, signal) => resolve({ code, signal }));
  });
  return { child, messages, exited };
}

async function runParent() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-perpetual-crash-'));
  const databaseFile = path.join(root, 'runtime.sqlite3');
  const effectFile = path.join(root, 'effects.sqlite3');
  try {
    const seed = new PerpetualRuntime({
      databaseFile,
      autoStart: false,
      checkpointDelayMs: 0,
      maxQueue: 256
    });
    seed.on('error', (error) => { throw error; });
    for (let index = 0; index < 100; index += 1) {
      seed.submit({
        id: 'crash-' + index,
        type: 'business-effect',
        payload: { id: index }
      }, { durable: false });
    }
    await seed.flush();
    await seed.stop();

    const first = startWorker(databaseFile, effectFile);
    const killed = new Promise((resolve) => {
      const timer = setInterval(() => {
        const processed = first.messages.filter(
          (message) => message.type === 'processed'
        ).length;
        if (processed < 10) return;
        clearInterval(timer);
        first.child.kill('SIGKILL');
        resolve(processed);
      }, 5);
    });
    const processedBeforeCrash = await killed;
    await first.exited;

    const second = startWorker(databaseFile, effectFile);
    const secondExit = await second.exited;
    assert.strictEqual(secondExit.code, 0);
    const drained = second.messages.find(
      (message) => message.type === 'drained'
    );
    assert.ok(drained, 'restarted runtime must drain');

    const effects = new DatabaseSync(effectFile, { readOnly: true });
    let effectCount = 0;
    let uniqueCount = 0;
    try {
      effectCount = Number(
        effects.prepare('SELECT COUNT(*) AS count FROM effects').get().count
      );
      uniqueCount = Number(
        effects.prepare('SELECT COUNT(DISTINCT id) AS count FROM effects').get().count
      );
    } finally {
      effects.close();
    }
    assert.strictEqual(effectCount, 100);
    assert.strictEqual(uniqueCount, 100);

    const verification = new PerpetualRuntime({
      databaseFile,
      autoStart: false,
      checkpointDelayMs: 0
    });
    verification.on('error', (error) => { throw error; });
    const snapshot = verification.snapshot();
    assert.strictEqual(snapshot.queued, 0);
    assert.strictEqual(snapshot.deadLetters, 0);
    await verification.stop();

    console.log(JSON.stringify({
      processedBeforeCrash,
      persistedEffects: effectCount,
      uniqueEffects: uniqueCount,
      recoveredJobs: drained.stats.recoveredJobs,
      pass: true
    }));
    console.log('perpetual-runtime-crash: passed');
  } finally {
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

if (childMode) {
  runChild().catch((error) => {
    console.error(error.stack || error);
    process.exitCode = 1;
  });
} else {
  runParent().catch((error) => {
    console.error(error.stack || error);
    process.exitCode = 1;
  });
}
