#!/usr/bin/env node
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { performance } = require('perf_hooks');
const {
  MessageReliabilityStore,
  encodeMessageSegmentEntries
} = require('../lib/message-reliability');

function arg(name, fallback) {
  const prefix = `--${name}=`;
  const value = process.argv.slice(2).find((item) => item.startsWith(prefix));
  return value ? value.slice(prefix.length) : fallback;
}

const total = Math.max(512, Math.floor(Number(arg('messages', '400000000')) || 0));
const block = Math.max(64, Math.min(2048, Number(arg('block-size', '512')) || 512));
const chatId = String(arg('chat-id', 'c_v4_scale_400m'));
const keepData = ['1', 'true', 'yes', 'on'].includes(
  String(arg('keep-data', '0')).toLowerCase()
);
const reportArg = String(arg('report', '') || '').trim();
const reportFile = reportArg ? path.resolve(reportArg) : '';
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-v4-scale-'));
const databaseFile = path.join(root, 'message-reliability.sqlite3');
const store = new MessageReliabilityStore({ databaseFile });
const insert = store.db.prepare(`
  INSERT INTO archived_message_segments
    (chat_id, first_seq, last_seq, message_count, first_event_seq,
     last_event_seq, codec, original_bytes, blob, created_at)
  VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
`);
const startedAt = Date.now();
let chunks = 0;
let compressedBytes = 0;
let originalBytes = 0;

try {
  for (let startSeq = 1; startSeq <= total; startSeq += block) {
    const endSeq = Math.min(total, startSeq + block - 1);
    const entries = [];
    for (let seq = startSeq; seq <= endSeq; seq += 1) {
      entries.push({
        eventSeq: seq,
        message: {
          id: `m_v4_400m_${String(seq).padStart(12, '0')}`,
          chatId,
          senderId: seq % 2 ? 'u_v4_scale_alice' : 'u_v4_scale_bob',
          clientId: `client-v4-${seq}`,
          seq,
          kind: 'text',
          content: `V4 四亿消息容量测试 ${seq}，图片文字混排与长历史分页验证内容。`,
          createdAt: new Date(1760000000000 + seq * 1000).toISOString(),
          recalled: false
        }
      });
    }
    const encoded = encodeMessageSegmentEntries(entries);
    insert.run(
      chatId,
      startSeq,
      endSeq,
      entries.length,
      startSeq,
      endSeq,
      encoded.codec,
      encoded.originalBytes,
      encoded.blob,
      new Date().toISOString()
    );
    chunks += 1;
    compressedBytes += encoded.blob.length;
    originalBytes += encoded.originalBytes;
    if (chunks % 1000 === 0 || endSeq === total) {
      console.log(`[v4] ${endSeq.toLocaleString()}/${total.toLocaleString()} messages, `
        + `${chunks.toLocaleString()} segments, `
        + `${(compressedBytes / 1024 / 1024).toFixed(1)} MiB compressed`);
    }
  }

  store.db.prepare(`
    INSERT INTO chat_sequence(chat_id, last_seq, updated_at)
    VALUES (?, ?, ?)
    ON CONFLICT(chat_id) DO UPDATE SET
      last_seq = excluded.last_seq,
      updated_at = excluded.updated_at
  `).run(chatId, total, new Date().toISOString());
  store.db.prepare(`
    INSERT INTO event_clock(singleton, value)
    VALUES (1, ?)
    ON CONFLICT(singleton) DO UPDATE SET value = MAX(event_clock.value, excluded.value)
  `).run(total);
  store.db.exec('PRAGMA wal_checkpoint(TRUNCATE)');
  store.db.exec('VACUUM');

  const boundary = Math.max(1001, Math.floor(total * 0.618));
  const queryStartedAt = performance.now();
  const before = store.messagesBefore(chatId, boundary, 500, 0);
  const beforeMs = performance.now() - queryStartedAt;
  const afterStartedAt = performance.now();
  const after = store.messagesAfter(chatId, boundary - 500, 500, 0);
  const afterMs = performance.now() - afterStartedAt;
  const eventStartedAt = performance.now();
  const events = store.eventsAfter(boundary - 500, 500);
  const eventMs = performance.now() - eventStartedAt;
  const randomPages = [];
  let randomSeed = 0x6d2b79f5;
  for (let index = 0; index < 16; index += 1) {
    randomSeed = (Math.imul(randomSeed, 1664525) + 1013904223) >>> 0;
    const sample = 1001 + (randomSeed % Math.max(1, total - 2002));
    const sampleStartedAt = performance.now();
    const rowsBefore = store.messagesBefore(chatId, sample, 500, 0);
    const rowsAfter = store.messagesAfter(chatId, sample - 500, 500, 0);
    randomPages.push({
      boundary: sample,
      before: rowsBefore.length,
      beforeLast: rowsBefore[rowsBefore.length - 1] && rowsBefore[rowsBefore.length - 1].seq,
      after: rowsAfter.length,
      afterFirst: rowsAfter[0] && rowsAfter[0].seq,
      elapsedMs: performance.now() - sampleStartedAt
    });
  }
  const report = {
    mode: 'v4-prebuilt-segments',
    chatId,
    requestedMessages: total,
    storedMessages: store.messageCount(chatId),
    firstSequence: store.firstSequence(chatId),
    lastSequence: store.lastSequence(chatId),
    segments: chunks,
    blockSize: block,
    originalPayloadBytes: originalBytes,
    compressedSegmentBytes: compressedBytes,
    databaseBytes: fs.statSync(databaseFile).size,
    seedDurationMs: Date.now() - startedAt,
    randomPage: {
      boundary,
      beforeCount: before.length,
      beforeFirstSeq: before[0] && before[0].seq,
      beforeLastSeq: before[before.length - 1] && before[before.length - 1].seq,
      beforeMs,
      afterCount: after.length,
      afterFirstSeq: after[0] && after[0].seq,
      afterLastSeq: after[after.length - 1] && after[after.length - 1].seq,
      afterMs,
      eventCount: events.length,
      eventMs,
      randomPages
    },
    pass: store.messageCount(chatId) === total
      && store.firstSequence(chatId) === 1
      && store.lastSequence(chatId) === total
      && before.length === 500
      && after.length === 500
      && events.length === 500
      && randomPages.every((page) => page.before === 500
        && page.after === 500
        && page.beforeLast === page.boundary - 1
        && page.afterFirst === page.boundary - 499)
      && before[before.length - 1].seq === boundary - 1
      && after[0].seq === boundary - 499
  };
  console.log(JSON.stringify(report, null, 2));
  if (reportFile) {
    fs.mkdirSync(path.dirname(reportFile), { recursive: true });
    fs.writeFileSync(reportFile, JSON.stringify(report, null, 2) + '\n', 'utf8');
  }
  if (!report.pass) process.exitCode = 2;
} finally {
  store.close();
  if (!keepData) {
    try { fs.rmSync(root, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 }); }
    catch (_) {}
  } else {
    console.log(`[v4] kept data ${root}`);
  }
}
