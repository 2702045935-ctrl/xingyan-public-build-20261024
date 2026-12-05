'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { PerpetualOutbox } = require('../lib/perpetual-outbox');

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-outbox-test-'));
  const databaseFile = path.join(root, 'outbox.sqlite3');
  const keepAlive = setInterval(() => {}, 1000);
  try {
    const applied = [];
    const outbox = new PerpetualOutbox({
      databaseFile,
      maxConcurrency: 4,
      maxAttempts: 2,
      retryBaseMs: 5,
      checkpointDelayMs: 0
    });
    outbox.register('push', async (payload, context) => {
      applied.push(context.eventId + ':' + payload.sequence);
    });
    for (let index = 0; index < 50; index += 1) {
      await outbox.publish('push', 'message-' + index, { sequence: index });
    }
    assert.strictEqual(await outbox.waitForIdle(5000), true);
    assert.strictEqual(applied.length, 50);

    const duplicate = await outbox.publish(
      'push',
      'message-7',
      { sequence: 7 }
    );
    assert.strictEqual(duplicate.duplicate, true);
    assert.strictEqual(applied.length, 50);
    await outbox.stop();

    const restartedApplied = [];
    const restarted = new PerpetualOutbox({
      databaseFile,
      maxConcurrency: 2,
      maxAttempts: 2,
      checkpointDelayMs: 0
    });
    restarted.register('push', async (payload, context) => {
      restartedApplied.push(context.eventId);
    });
    const afterRestart = await restarted.publish(
      'push',
      'message-49',
      { sequence: 49 }
    );
    assert.strictEqual(afterRestart.duplicate, true);
    await restarted.publish('push', 'message-50', { sequence: 50 });
    assert.strictEqual(await restarted.waitForIdle(5000), true);
    assert.deepStrictEqual(restartedApplied, ['message-50']);
    await restarted.stop();

    const poison = new PerpetualOutbox({
      databaseFile: path.join(root, 'poison.sqlite3'),
      maxConcurrency: 1,
      maxAttempts: 2,
      retryBaseMs: 5,
      checkpointDelayMs: 0
    });
    poison.register('poison', async () => {
      throw new Error('handler failed');
    });
    await poison.publish('poison', 'failed-event', { value: 1 });
    assert.strictEqual(await poison.waitForIdle(5000), true);
    assert.strictEqual(poison.runtime.deadLetters.length, 1);
    assert.strictEqual(poison.runtime.deadLetters[0].id,
      'outbox:poison:failed-event');
    await poison.stop();
    console.log('perpetual-outbox: passed');
  } finally {
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
