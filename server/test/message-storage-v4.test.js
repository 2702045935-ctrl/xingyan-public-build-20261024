'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { MessageReliabilityStore } = require('../lib/message-reliability');

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-message-v4-'));
const databaseFile = path.join(root, 'messages.sqlite3');
const chatId = 'c_v4_archive';
const total = 6000;
let store = null;

try {
  store = new MessageReliabilityStore({ databaseFile });
  const messages = Array.from({ length: total }, (_, index) => {
    const seq = index + 1;
    return {
      id: `m_v4_${String(seq).padStart(6, '0')}`,
      chatId,
      senderId: seq % 2 ? 'u_v4_alice' : 'u_v4_bob',
      clientId: `client-v4-${seq}`,
      seq,
      kind: 'text',
      content: `V4 compact history ${seq}`,
      createdAt: new Date(1760000000000 + seq * 1000).toISOString(),
      recalled: false
    };
  });
  assert.deepStrictEqual(
    store.importMessages(chatId, messages),
    { imported: total, existing: 0, conflicts: 0, total }
  );
  store.db.prepare(`
    UPDATE reliable_messages SET event_seq = seq WHERE chat_id = ?
  `).run(chatId);

  const archived = store.compactHotMessages({
    keepPerChat: 1000,
    chunkSize: 512,
    maxSegments: 10
  });
  assert.ok(archived.segments > 0, 'V4 must create archived segments');
  assert.ok(archived.messages > 0, 'V4 must archive old messages');
  const hot = store.db.prepare(
    'SELECT COUNT(*) AS count FROM reliable_messages WHERE chat_id = ?'
  ).get(chatId);
  assert.ok(Number(hot.count) < total);
  assert.strictEqual(store.messageCount(chatId), total);
  assert.strictEqual(store.firstSequence(chatId), 1);

  const page = store.messagesBefore(chatId, 10000, 500, 0);
  assert.strictEqual(page.length, 500);
  assert.strictEqual(page[0].seq, total - 499);
  assert.strictEqual(page[499].seq, total);
  const earliest = store.messagesAfter(chatId, 0, 500, 0);
  assert.strictEqual(earliest.length, 500);
  assert.strictEqual(earliest[0].seq, 1);
  assert.ok(earliest[0].content.includes('V4 compact history'));
  const archivedTarget = store.messageById(chatId, 'm_v4_000200');
  assert.ok(archivedTarget && archivedTarget.seq === 200,
    'recall lookup must find messages outside the hot cache');
  store.syncMessages(chatId, [
    Object.assign({}, archivedTarget, { recalled: true })
  ]);
  const recalledArchived = store.messageById(chatId, 'm_v4_000200');
  assert.strictEqual(recalledArchived && recalledArchived.recalled, true,
    'recall state must persist through the archived overlay');

  const changed = page.length
    ? Object.assign({}, store.messagesAfter(chatId, 99, 1, 0)[0], { recalled: true })
    : null;
  assert.ok(changed);
  store.syncMessages(chatId, [changed]);
  assert.strictEqual(store.messagesAfter(chatId, 99, 1, 0)[0].recalled, true);
  assert.strictEqual(store.deleteMessages(chatId, ['m_v4_000200']), 1);
  assert.strictEqual(
    store.messagesAfter(chatId, 199, 1, 0).every((message) => message.seq !== 200),
    true
  );

  const events = store.eventsAfter(0, 1000);
  assert.strictEqual(events.length, 1000);
  assert.strictEqual(events[0].type, 'message.created');
  assert.strictEqual(events[0].sequence, 1);
  assert.strictEqual(store.deleteChatMessages(chatId), total - 1);
  assert.strictEqual(store.messageCount(chatId), 0);
} finally {
  try { if (store) store.close(); } catch (_) {}
  try {
    fs.rmSync(root, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 });
  } catch (_) {}
}

console.log('message-storage-v4: passed');
