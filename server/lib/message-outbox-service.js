'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');
const { PerpetualOutbox } = require('./perpetual-outbox');

function normalizedText(value) {
  return String(value || '')
    .normalize('NFKC')
    .toLowerCase()
    .replace(/[\u0000-\u001f\u007f]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, 4000);
}

function searchTerms(value) {
  const text = normalizedText(value);
  const terms = new Set();
  for (const match of text.matchAll(/[a-z0-9_]{2,}/g)) {
    terms.add(match[0].slice(0, 80));
  }
  for (const match of text.matchAll(/[\u3400-\u9fff]+/g)) {
    const run = match[0];
    if (run.length === 1) terms.add(run);
    for (let index = 0; index + 1 < run.length; index += 1) {
      terms.add(run.slice(index, index + 2));
    }
  }
  return Array.from(terms).slice(0, 4096);
}

class MessageOutboxService {
  constructor(options = {}) {
    const dataDir = options.dataDir
      ? path.resolve(String(options.dataDir))
      : '';
    if (!dataDir) throw new TypeError('message outbox requires dataDir');
    fs.mkdirSync(dataDir, { recursive: true });
    this.effectsFile = path.join(
      dataDir,
      options.effectsFile || 'message-outbox-effects.sqlite3'
    );
    this.effects = new DatabaseSync(this.effectsFile);
    this.effects.exec('PRAGMA busy_timeout = 10000;');
    this.effects.exec('PRAGMA journal_mode = WAL;');
    this.effects.exec('PRAGMA synchronous = FULL;');
    this.effects.exec(`
      CREATE TABLE IF NOT EXISTS applied_events (
        event_id TEXT PRIMARY KEY,
        message_id TEXT NOT NULL,
        applied_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS message_totals (
        day TEXT NOT NULL,
        kind TEXT NOT NULL,
        count INTEGER NOT NULL,
        PRIMARY KEY(day, kind)
      );
      CREATE TABLE IF NOT EXISTS message_totals_all (
        kind TEXT PRIMARY KEY,
        count INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS message_search (
        message_id TEXT PRIMARY KEY,
        chat_id TEXT NOT NULL,
        sender_id TEXT NOT NULL,
        kind TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        indexed_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS message_search_tokens (
        message_id TEXT NOT NULL,
        token_hash TEXT NOT NULL,
        PRIMARY KEY(message_id, token_hash)
      );
      CREATE INDEX IF NOT EXISTS message_search_token_lookup
        ON message_search_tokens(token_hash, message_id);
      CREATE INDEX IF NOT EXISTS message_search_chat_time
        ON message_search(chat_id, created_at);
    `);
    this.applyEvent = this.effects.prepare(`
      INSERT OR IGNORE INTO applied_events(event_id, message_id, applied_at)
      VALUES (?, ?, ?)
    `);
    this.incrementDay = this.effects.prepare(`
      INSERT INTO message_totals(day, kind, count) VALUES (?, ?, 1)
      ON CONFLICT(day, kind) DO UPDATE SET count = count + 1
    `);
    this.incrementKind = this.effects.prepare(`
      INSERT INTO message_totals_all(kind, count) VALUES (?, 1)
      ON CONFLICT(kind) DO UPDATE SET count = count + 1
    `);
    this.insertSearchMessage = this.effects.prepare(`
      INSERT OR IGNORE INTO message_search(
        message_id, chat_id, sender_id, kind, created_at, indexed_at
      ) VALUES (?, ?, ?, ?, ?, ?)
    `);
    this.insertSearchToken = this.effects.prepare(`
      INSERT OR IGNORE INTO message_search_tokens(message_id, token_hash)
      VALUES (?, ?)
    `);
    this.searchSecret = String(options.searchSecret || '');
    this.loadMessage = typeof options.loadMessage === 'function'
      ? options.loadMessage
      : null;
    this.outbox = new PerpetualOutbox({
      databaseFile: path.join(dataDir, 'message-outbox.sqlite3'),
      maxQueue: options.maxQueue || 100_000,
      maxConcurrency: options.maxConcurrency || 8,
      maxAttempts: options.maxAttempts || 6,
      retryBaseMs: options.retryBaseMs || 250,
      retryMaxMs: options.retryMaxMs || 30_000,
      checkpointDelayMs: options.checkpointDelayMs ?? 2,
      maxCompletedTasks: options.maxCompletedTasks || 500_000,
      onError: typeof options.onError === 'function' ? options.onError : () => {}
    });
    this.outbox.register('message-metrics', async (event) => {
      this._applyMetrics(event);
    });
  }

  _applyMetrics(event) {
    const createdAt = String(event.createdAt || new Date().toISOString());
    const day = createdAt.slice(0, 10);
    const kind = String(event.kind || 'text').slice(0, 30);
    this.effects.exec('BEGIN IMMEDIATE;');
    try {
      const result = this.applyEvent.run(
        String(event.eventId),
        String(event.messageId),
        Date.now()
      );
      if (Number(result.changes) > 0) {
        this.incrementDay.run(day, kind);
        this.incrementKind.run(kind);
        this._indexSearch(event, kind);
      }
      this.effects.exec('COMMIT;');
    } catch (error) {
      try { this.effects.exec('ROLLBACK;'); } catch (_) {}
      throw error;
    }
  }

  _indexSearch(event, kind) {
    let message = null;
    if (this.loadMessage) {
      try {
        message = this.loadMessage(event.chatId, event.messageId);
      } catch (_) {
        message = null;
      }
    }
    const createdAt = Date.parse(event.createdAt) || Date.now();
    this.insertSearchMessage.run(
      String(event.messageId),
      String(event.chatId || ''),
      String(event.senderId || ''),
      String(kind || 'text'),
      createdAt,
      Date.now()
    );
    if (!this.searchSecret || !message) return;
    const indexable = new Set([
      'text', 'note', 'link', 'announce', 'sysnotice'
    ]).has(String(message.kind || kind));
    if (!indexable) return;
    for (const term of searchTerms(message.content)) {
      const hash = crypto.createHmac('sha256', this.searchSecret)
        .update('message-search|' + term)
        .digest('hex');
      this.insertSearchToken.run(String(event.messageId), hash);
    }
  }

  search(query, options = {}) {
    if (!this.searchSecret) return [];
    const terms = searchTerms(query);
    if (!terms.length) return [];
    const hashes = terms.map((term) => crypto.createHmac(
      'sha256',
      this.searchSecret
    ).update('message-search|' + term).digest('hex'));
    const placeholders = hashes.map(() => '?').join(',');
    const chatId = String(options.chatId || '');
    const limit = Math.max(1, Math.min(200, Number(options.limit) || 50));
    const rows = this.effects.prepare(`
      SELECT t.message_id, COUNT(DISTINCT t.token_hash) AS matched
      FROM message_search_tokens t
      JOIN message_search m ON m.message_id = t.message_id
      WHERE t.token_hash IN (${placeholders})
        AND (? = '' OR m.chat_id = ?)
      GROUP BY t.message_id
      HAVING matched = ?
      ORDER BY m.created_at DESC, t.message_id DESC
      LIMIT ?
    `).all(...hashes, chatId, chatId, hashes.length, limit);
    return rows.map((row) => String(row.message_id));
  }

  enqueue(message, chat, sender) {
    if (!message || !message.id) {
      return Promise.resolve({ duplicate: false, skipped: true });
    }
    return this.outbox.publish('message-metrics', message.id, {
      eventId: message.id,
      messageId: message.id,
      chatId: String(message.chatId || ''),
      chatType: String(chat && chat.type || ''),
      senderId: String(message.senderId || sender && sender.id || ''),
      kind: String(message.kind || 'text'),
      createdAt: String(message.createdAt || new Date().toISOString())
    }, { durable: true });
  }

  snapshot() {
    const totals = this.effects.prepare(`
      SELECT day, kind, count FROM message_totals
      ORDER BY day DESC, kind
      LIMIT 20
    `).all();
    return {
      enabled: true,
      outbox: this.outbox.snapshot(),
      storage: this.outbox.runtime.storageStats(),
      search: {
        indexedMessages: Number(this.effects.prepare(
          'SELECT COUNT(*) AS count FROM message_search'
        ).get().count) || 0,
        indexedTokens: Number(this.effects.prepare(
          'SELECT COUNT(*) AS count FROM message_search_tokens'
        ).get().count) || 0,
        encryptedTokensOnly: true
      },
      recentTotals: totals.map((row) => ({
        day: String(row.day),
        kind: String(row.kind),
        count: Number(row.count || 0)
      }))
    };
  }

  async stop(options = {}) {
    const snapshot = await this.outbox.stop(options);
    try { this.effects.close(); } catch (_) {}
    return snapshot;
  }
}

module.exports = {
  MessageOutboxService
};
