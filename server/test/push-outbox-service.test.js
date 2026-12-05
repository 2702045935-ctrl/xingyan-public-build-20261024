'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { PushOutboxService } = require('../lib/push-outbox-service');

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-push-outbox-'));
  const keepAlive = setInterval(() => {}, 1000);
  try {
    const delivered = [];
    let failures = 1;
    const service = new PushOutboxService({
      dataDir: root,
      secret: 'test-push-secret',
      checkpointDelayMs: 0,
      maxConcurrency: 8,
      maxAttempts: 3,
      retryBaseMs: 5,
      pushToUser: async (userId, opts) => {
        if (failures > 0) {
          failures -= 1;
          throw new Error('transient apns failure');
        }
        delivered.push({ userId, opts });
      }
    });
    await service.enqueue('user-a', {
      kind: 'message',
      title: '绝密标题',
      body: '绝密正文',
      chatId: 'chat-a'
    }, 'push-event-1');
    assert.strictEqual(await service.outbox.waitForIdle(5000), true);
    assert.strictEqual(delivered.length, 1);
    assert.strictEqual(delivered[0].opts.title, '绝密标题');
    assert.strictEqual(delivered[0].opts.body, '绝密正文');
    assert.strictEqual(delivered[0].opts.collapse, 'push-event-1');

    const duplicate = await service.enqueue('user-a', {
      kind: 'message',
      title: '绝密标题',
      body: '绝密正文'
    }, 'push-event-1');
    assert.strictEqual(duplicate.duplicate, true);
    assert.strictEqual(delivered.length, 1);
    await service.outbox.flush();
    for (const suffix of ['', '-wal', '-shm']) {
      const file = path.join(root, 'perpetual-push.sqlite3' + suffix);
      if (!fs.existsSync(file)) continue;
      const bytes = fs.readFileSync(file);
      assert.strictEqual(bytes.includes(Buffer.from('绝密标题')), false);
      assert.strictEqual(bytes.includes(Buffer.from('绝密正文')), false);
    }

    for (let index = 0; index < 1000; index += 1) {
      await service.enqueue('burst-' + index, {
        kind: 'message',
        title: '消息 ' + index,
        body: '正文 ' + index,
        collapse: 'chat-burst'
      }, 'push-burst-' + index);
    }
    assert.strictEqual(await service.outbox.waitForIdle(30_000), true);
    assert.strictEqual(delivered.length, 1001);
    const snapshot = service.snapshot();
    assert.strictEqual(snapshot.outbox.queued, 0);
    assert.strictEqual(snapshot.outbox.deadLetters, 0);
    assert.strictEqual(snapshot.encryptedPayloads, true);
    await service.stop();
    console.log('push-outbox-service: passed');
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
