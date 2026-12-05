'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { performance } = require('perf_hooks');
const { PushOutboxService } = require('../lib/push-outbox-service');

async function main() {
  const count = Math.max(1, Number(process.argv[2]) || 10_000);
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-push-bench-'));
  const keepAlive = setInterval(() => {}, 1000);
  const service = new PushOutboxService({
    dataDir: root,
    secret: 'push-bench-secret',
    checkpointDelayMs: 2,
    maxQueue: count + 1000,
    maxConcurrency: 32,
    maxAttempts: 3,
    pushToUser: async () => {}
  });
  try {
    const startedAt = performance.now();
    await Promise.all(Array.from({ length: count }, (_, index) =>
      service.enqueue('user-' + index, {
        kind: 'message',
        title: 'title-' + index,
        body: 'body-' + index,
        chatId: 'chat-' + (index % 100)
      }, 'push-bench-' + index)));
    const drained = await service.outbox.waitForIdle(120_000);
    const elapsedMs = performance.now() - startedAt;
    await service.outbox.flush();
    const snapshot = service.snapshot();
    const result = {
      count,
      drained,
      elapsedMs: Math.round(elapsedMs * 10) / 10,
      pushesPerSecond: Math.round(count * 1000 / Math.max(1, elapsedMs) * 10) / 10,
      queued: snapshot.outbox.queued,
      deadLetters: snapshot.outbox.deadLetters,
      encryptedPayloads: snapshot.encryptedPayloads,
      storage: snapshot.storage,
      pass: drained
        && snapshot.outbox.queued === 0
        && snapshot.outbox.deadLetters === 0
    };
    await service.stop();
    clearInterval(keepAlive);
    console.log(JSON.stringify(result, null, 2));
    if (!result.pass) process.exitCode = 2;
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
