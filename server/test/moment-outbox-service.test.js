'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { MomentOutboxService } = require('../lib/moment-outbox-service');

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-moment-outbox-'));
  const keepAlive = setInterval(() => {}, 1000);
  try {
    const moments = new Map();
    const broadcasts = [];
    const service = new MomentOutboxService({
      dataDir: root,
      checkpointDelayMs: 0,
      maxConcurrency: 8,
      maxAttempts: 3,
      loadMoment: (id) => moments.get(id) || null,
      broadcastMoment: (authorId, event) => {
        broadcasts.push({ authorId, event });
      }
    });
    for (let index = 0; index < 100; index += 1) {
      const id = 'moment-' + index;
      moments.set(id, {
        id,
        authorId: 'author-' + (index % 5),
        content: 'moment body ' + index,
        createdAt: '2026-12-05T09:00:00.000Z'
      });
      await service.enqueue(moments.get(id));
    }
    assert.strictEqual(await service.outbox.waitForIdle(10_000), true);
    assert.strictEqual(broadcasts.length, 100);
    const duplicate = await service.enqueue(moments.get('moment-7'));
    assert.strictEqual(duplicate.duplicate, true);
    assert.strictEqual(broadcasts.length, 100);

    const snapshot = service.snapshot();
    assert.strictEqual(snapshot.outbox.queued, 0);
    assert.strictEqual(snapshot.outbox.deadLetters, 0);
    assert.ok(snapshot.storage.databaseBytes > 0);
    await service.stop();
    console.log('moment-outbox-service: passed');
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
