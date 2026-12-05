'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');
const { MessageOutboxService } = require('../lib/message-outbox-service');

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-message-outbox-'));
  const keepAlive = setInterval(() => {}, 1000);
  try {
    const messages = new Map();
    const service = new MessageOutboxService({
      dataDir: root,
      checkpointDelayMs: 0,
      maxConcurrency: 4,
      maxAttempts: 3,
      searchSecret: 'test-search-secret',
      loadMessage: (chatId, messageId) => {
        assert.strictEqual(chatId, 'chat-a');
        return messages.get(messageId) || null;
      }
    });
    const createdAt = '2026-12-05T08:00:00.000Z';
    for (let index = 0; index < 100; index += 1) {
      const content = 'Hello stable token' + index;
      messages.set('message-outbox-' + index, {
        id: 'message-outbox-' + index,
        kind: index % 2 ? 'image' : 'text',
        content
      });
      await service.enqueue({
        id: 'message-outbox-' + index,
        chatId: 'chat-a',
        senderId: 'sender-a',
        kind: index % 2 ? 'image' : 'text',
        createdAt
      }, { type: 'direct' }, { id: 'sender-a' });
    }
    assert.strictEqual(await service.outbox.waitForIdle(5000), true);
    await service.outbox.flush();
    assert.deepStrictEqual(service.search('token8'), ['message-outbox-8']);
    assert.deepStrictEqual(service.search('token8', { chatId: 'missing' }), []);

    const effects = new DatabaseSync(service.effectsFile, { readOnly: true });
    try {
      assert.strictEqual(Number(effects.prepare(
        'SELECT COUNT(*) AS count FROM applied_events'
      ).get().count), 100);
      assert.strictEqual(Number(effects.prepare(`
        SELECT SUM(count) AS count FROM message_totals
        WHERE day = '2026-12-05'
      `).get().count), 100);
      assert.strictEqual(Number(effects.prepare(`
        SELECT count FROM message_totals_all WHERE kind = 'text'
      `).get().count), 50);
      assert.strictEqual(Number(effects.prepare(`
        SELECT count FROM message_totals_all WHERE kind = 'image'
      `).get().count), 50);
    } finally {
      effects.close();
    }
    for (const suffix of ['', '-wal', '-shm']) {
      const file = service.effectsFile + suffix;
      if (!fs.existsSync(file)) continue;
      assert.strictEqual(
        fs.readFileSync(file).includes(Buffer.from('Hello stable')),
        false,
        'raw message content must not be stored in the search index'
      );
    }

    const duplicate = await service.enqueue({
      id: 'message-outbox-7',
      chatId: 'chat-a',
      senderId: 'sender-a',
      kind: 'text',
      createdAt
    }, { type: 'direct' }, { id: 'sender-a' });
    assert.strictEqual(duplicate.duplicate, true);
    assert.strictEqual(await service.outbox.waitForIdle(2000), true);
    const verification = new DatabaseSync(service.effectsFile, { readOnly: true });
    try {
      assert.strictEqual(Number(verification.prepare(
        'SELECT COUNT(*) AS count FROM applied_events'
      ).get().count), 100);
    } finally {
      verification.close();
    }
    await service.stop();
    console.log('message-outbox-service: passed');
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
