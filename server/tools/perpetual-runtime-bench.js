'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { performance } = require('perf_hooks');
const { PerpetualRuntime } = require('../lib/perpetual-runtime');

async function main() {
  const count = Math.max(1, Number(process.argv[2]) || 10_000);
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-perpetual-bench-'));
  const keepAlive = setInterval(() => {}, 1000);
  const runtime = new PerpetualRuntime({
    databaseFile: path.join(root, 'runtime.sqlite3'),
    maxQueue: Math.max(1024, count),
    maxConcurrency: 64,
    maxRssMb: 4096,
    checkpointDelayMs: 2
  });
  runtime.on('error', (error) => { throw error; });
  let executed = 0;
  runtime.handle('bench', async () => {
    executed += 1;
  });
  const startedAt = performance.now();
  await Promise.all(Array.from({ length: count }, (_, index) =>
    runtime.submit({
      id: 'bench-' + index,
      type: 'bench',
      payload: { index }
    })));
  const drained = await runtime.waitForIdle(120_000);
  const elapsedMs = performance.now() - startedAt;
  await runtime.flush();
  const snapshot = runtime.snapshot();
  await runtime.stop();
  clearInterval(keepAlive);
  fs.rmSync(root, { recursive: true, force: true, maxRetries: 5 });
  const result = {
    count,
    executed,
    storage: snapshot.storage,
    drained,
    elapsedMs: Math.round(elapsedMs * 10) / 10,
    jobsPerSecond: Math.round(count * 1000 / Math.max(1, elapsedMs) * 10) / 10,
    checkpoints: snapshot.stats.checkpoints,
    deadLettered: snapshot.deadLetters,
    rssMb: snapshot.rssMb,
    pass: drained && executed === count && snapshot.deadLetters === 0
  };
  console.log(JSON.stringify(result, null, 2));
  if (!result.pass) process.exitCode = 2;
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
