'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { performance } = require('perf_hooks');
const { MessageOutboxService } = require('../lib/message-outbox-service');
const { MomentOutboxService } = require('../lib/moment-outbox-service');
const { PushOutboxService } = require('../lib/push-outbox-service');

function arg(name, fallback) {
  const prefix = '--' + name + '=';
  const row = process.argv.slice(2).find((value) => value.startsWith(prefix));
  return row ? row.slice(prefix.length) : fallback;
}

const durationSeconds = Math.max(10, Number(arg('seconds', '60')));
const messagesPerSecond = Math.max(0, Number(arg('messages-per-second', '100')));
const momentsPerSecond = Math.max(0, Number(arg('moments-per-second', '20')));
const pushesPerSecond = Math.max(0, Number(arg('pushes-per-second', '50')));
const sampleSeconds = Math.max(5, Number(arg('sample-seconds', '30')));
const reportFile = String(arg('report', '') || '');

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-outbox-soak-'));
  const keepAlive = setInterval(() => {}, 1000);
  let messages = 0;
  let moments = 0;
  let pushes = 0;
  let momentBroadcasts = 0;
  let pushDeliveries = 0;
  const samples = [];
  const messageOutbox = new MessageOutboxService({
    dataDir: path.join(root, 'messages'),
    checkpointDelayMs: 2,
    maxConcurrency: 8,
    maxQueue: messagesPerSecond * durationSeconds + 10_000,
    searchSecret: 'outbox-soak-search-secret',
    loadMessage: (chatId, messageId) => {
      const match = String(messageId).match(/^soak-message-(\d+)$/);
      return match ? {
        id: messageId,
        kind: 'text',
        content: 'soak token' + match[1] + ' stable message body'
      } : null;
    }
  });
  const momentOutbox = new MomentOutboxService({
    dataDir: path.join(root, 'moments'),
    checkpointDelayMs: 2,
    maxConcurrency: 16,
    maxQueue: momentsPerSecond * durationSeconds + 10_000,
    loadMoment: (id) => {
      const match = String(id).match(/^soak-moment-(\d+)$/);
      return match ? {
        id,
        authorId: 'soak-author-' + (Number(match[1]) % 10),
        content: 'soak moment',
        createdAt: new Date().toISOString()
      } : null;
    },
    broadcastMoment: () => {
      momentBroadcasts += 1;
    }
  });
  const pushOutbox = new PushOutboxService({
    dataDir: path.join(root, 'push'),
    secret: 'outbox-soak-push-secret',
    checkpointDelayMs: 2,
    maxConcurrency: 32,
    maxQueue: Math.max(10_000, pushesPerSecond * durationSeconds + 10_000),
    pushToUser: async () => {
      pushDeliveries += 1;
    }
  });
  try {
    const startedAt = performance.now();
    const deadline = startedAt + durationSeconds * 1000;
    let nextSampleAt = startedAt + sampleSeconds * 1000;
    const tickMs = 100;
    let tick = 0;
    const perTick = {
      messages: messagesPerSecond / (1000 / tickMs),
      moments: momentsPerSecond / (1000 / tickMs),
      pushes: pushesPerSecond / (1000 / tickMs)
    };
    const fractions = { messages: 0, moments: 0, pushes: 0 };
    const pending = [];
    while (performance.now() < deadline) {
      tick += 1;
      fractions.messages += perTick.messages;
      fractions.moments += perTick.moments;
      fractions.pushes += perTick.pushes;
      while (fractions.messages >= 1) {
        fractions.messages -= 1;
        const index = messages++;
        pending.push(messageOutbox.enqueue({
          id: 'soak-message-' + index,
          chatId: 'soak-chat-' + (index % 100),
          senderId: 'soak-sender',
          kind: 'text',
          createdAt: new Date().toISOString()
        }, { type: 'direct' }, { id: 'soak-sender' }));
      }
      while (fractions.moments >= 1) {
        fractions.moments -= 1;
        const index = moments++;
        pending.push(momentOutbox.enqueue({
          id: 'soak-moment-' + index,
          authorId: 'soak-author-' + (index % 10),
          createdAt: new Date().toISOString()
        }));
      }
      while (fractions.pushes >= 1) {
        fractions.pushes -= 1;
        const index = pushes++;
        pending.push(pushOutbox.enqueue('soak-user-' + (index % 100), {
          kind: 'message',
          title: 'soak ' + index,
          body: 'soak body ' + index,
          collapse: 'soak-chat'
        }, 'soak-push-' + index));
      }
      if (pending.length >= 500) {
        await Promise.all(pending.splice(0));
      }
      if (performance.now() >= nextSampleAt) {
        const snapshot = {
          atMs: Math.round(performance.now() - startedAt),
          messages,
          moments,
          pushes,
          messageOutbox: messageOutbox.snapshot(),
          momentOutbox: momentOutbox.snapshot(),
          pushOutbox: pushOutbox.snapshot()
        };
        samples.push(snapshot);
        console.log('SOAK_SAMPLE ' + JSON.stringify({
          atMs: snapshot.atMs,
          messages,
          moments,
          pushes,
          messageQueue: snapshot.messageOutbox.outbox.queued,
          momentQueue: snapshot.momentOutbox.outbox.queued,
          pushQueue: snapshot.pushOutbox.outbox.queued
        }));
        nextSampleAt += sampleSeconds * 1000;
      }
      await sleep(tickMs);
    }
    await Promise.all(pending.splice(0));
    const drained = await Promise.all([
      messageOutbox.outbox.waitForIdle(120_000),
      momentOutbox.outbox.waitForIdle(120_000),
      pushOutbox.outbox.waitForIdle(120_000)
    ]);
    const finalMessage = messageOutbox.snapshot();
    const finalMoment = momentOutbox.snapshot();
    const finalPush = pushOutbox.snapshot();
    const elapsedMs = performance.now() - startedAt;
    const result = {
      durationSeconds,
      messages,
      messageOutboxCompleted: finalMessage.outbox.stats.completed,
      searchIndexedMessages: finalMessage.search.indexedMessages,
      moments,
      momentOutboxCompleted: finalMoment.outbox.stats.completed,
      momentBroadcasts,
      pushes,
      pushOutboxCompleted: finalPush.outbox.stats.completed,
      pushDeliveries,
      drained: drained.every(Boolean),
      queued: finalMessage.outbox.queued
        + finalMoment.outbox.queued
        + finalPush.outbox.queued,
      deadLetters: finalMessage.outbox.deadLetters
        + finalMoment.outbox.deadLetters
        + finalPush.outbox.deadLetters,
      elapsedMs: Math.round(elapsedMs * 10) / 10,
      samples
    };
    result.pass = result.drained
      && result.messageOutboxCompleted >= messages
      && result.searchIndexedMessages >= messages
      && result.momentOutboxCompleted >= moments
      && result.momentBroadcasts >= moments
      && result.pushOutboxCompleted >= pushes
      && result.pushDeliveries >= pushes
      && result.queued === 0
      && result.deadLetters === 0;
    const text = JSON.stringify(result, null, 2);
    if (reportFile) {
      const target = path.resolve(reportFile);
      fs.mkdirSync(path.dirname(target), { recursive: true });
      fs.writeFileSync(target, text + '\n', 'utf8');
    }
    console.log(text);
    if (!result.pass) process.exitCode = 2;
  } finally {
    await Promise.all([
      messageOutbox.stop({ drain: false }).catch(() => {}),
      momentOutbox.stop({ drain: false }).catch(() => {}),
      pushOutbox.stop({ drain: false }).catch(() => {})
    ]);
    clearInterval(keepAlive);
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 10 });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
