'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { MessageReliabilityStore } = require('../lib/message-reliability');
const { ShardAuthorityStore } = require('../lib/shard-authority-store');
const { ShardAuthorityRuntime } = require('../lib/shard-authority-runtime');

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-chat-search-'));
const databaseFile = path.join(root, 'search.sqlite3');
const chatId = 'chat_search';
let store = null;

function ids(result) {
  return result.messages.map((message) => message.id);
}

try {
  store = new MessageReliabilityStore({ databaseFile });
  const rows = [
    {
      id: 'weather-1',
      senderId: 'alice',
      kind: 'text',
      content: '今天天气真好',
      createdAt: '2026-12-01T08:00:00.000Z'
    },
    {
      id: 'weather-2',
      senderId: 'bob',
      kind: 'text',
      content: '天气不错，hello world',
      createdAt: '2026-12-02T09:00:00.000Z'
    },
    {
      id: 'file-1',
      senderId: 'alice',
      kind: 'file',
      content: JSON.stringify({ name: '季度报告.pdf', bytes: 1024 }),
      createdAt: '2026-12-03T10:00:00.000Z'
    },
    {
      id: 'link-1',
      senderId: 'bob',
      kind: 'link',
      content: JSON.stringify({
        title: '星言平台发布',
        desc: '完整搜索与消息漫游',
        url: 'https://example.com/news/1'
      }),
      createdAt: '2026-12-04T11:00:00.000Z'
    },
    {
      id: 'hello-1',
      senderId: 'alice',
      kind: 'text',
      content: 'HELLO from the history archive',
      createdAt: '2026-12-05T12:00:00.000Z'
    }
  ];
  rows.forEach((row) => {
    store.reserveMessage(Object.assign({ chatId }, row));
  });

  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '天', limit: 20
  })), ['weather-2', 'weather-1']);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '天气', limit: 20
  })), ['weather-2', 'weather-1']);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '天气真', limit: 20
  })), ['weather-1']);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: 'hello', limit: 20
  })), ['hello-1', 'weather-2']);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: 'example.com', limit: 20
  })), ['link-1']);

  const fileResult = store.searchMessages(chatId, {
    query: '报告', kind: 'file', limit: 20
  });
  assert.deepStrictEqual(ids(fileResult), ['file-1']);
  assert.strictEqual(fileResult.total, 1);

  const aliceWeather = store.searchMessages(chatId, {
    query: '天气', memberId: 'alice',
    fromMs: Date.parse('2026-12-01T00:00:00.000Z'),
    toMs: Date.parse('2026-12-02T00:00:00.000Z'),
    limit: 20
  });
  assert.deepStrictEqual(ids(aliceWeather), ['weather-1']);
  assert.strictEqual(aliceWeather.total, 1);

  const firstPage = store.searchMessages(chatId, {
    query: 'e', limit: 2
  });
  const secondPage = store.searchMessages(chatId, {
    query: 'e', before: firstPage.nextBefore, limit: 2
  });
  const pagedIds = ids(firstPage).concat(ids(secondPage));
  assert.strictEqual(new Set(pagedIds).size, pagedIds.length);
  assert.strictEqual(firstPage.total, store.searchMessages(chatId, {
    query: 'e', limit: 100
  }).total);

  const recalled = Object.assign(
    {},
    store.messagesAfter(chatId, 0, 10).find((message) => message.id === 'weather-1'),
    { recalled: true }
  );
  store.syncMessages(chatId, [recalled]);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '天气真', limit: 20
  })), []);

  store.reserveMessage({
    chatId,
    id: 'incremental-1',
    senderId: 'bob',
    kind: 'text',
    content: '增量索引立即命中',
    createdAt: '2026-12-06T13:00:00.000Z'
  });
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '立即命中', limit: 20
  })), ['incremental-1']);

  store.db.prepare('DELETE FROM chat_search_docs WHERE chat_id = ?').run(chatId);
  store.db.prepare('DELETE FROM reliability_metadata WHERE key = ?')
    .run('chat-search-backfill-v1:' + chatId);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '完整搜索', limit: 20
  })), ['link-1']);

  assert.strictEqual(store.deleteMessages(chatId, ['file-1']), 1);
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '报告', limit: 20
  })), []);

  store.close();
  store = new MessageReliabilityStore({ databaseFile });
  assert.deepStrictEqual(ids(store.searchMessages(chatId, {
    query: '立即命中', limit: 20
  })), ['incremental-1']);

  const authorityStore = new ShardAuthorityStore({
    shardId: 1,
    topologyId: 'chat-search-test',
    databaseFile: path.join(root, 'authority.sqlite3'),
    writerEpoch: 1
  });
  const authorityRuntime = new ShardAuthorityRuntime({
    store: authorityStore,
    readEnabled: true,
    writeEnabled: true,
    isDirectChat: (id) => id === 'authority-chat'
  });
  const appended = authorityStore.appendMessage({
    chatId: 'authority-chat',
    senderId: 'alice',
    id: 'authority-message-1',
    kind: 'text',
    content: '权威存储完整索引',
    createdAt: '2026-12-07T14:00:00.000Z'
  });
  assert.strictEqual(appended.status, 'applied');
  assert.deepStrictEqual(
    ids(authorityRuntime.searchMessages('authority-chat', {
      query: '完整索引', limit: 20
    })),
    ['authority-message-1']
  );
  authorityStore.close();

  console.log('chat-search-index: passed');
} finally {
  try { if (store) store.close(); } catch (_) { }
  fs.rmSync(root, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 });
}
