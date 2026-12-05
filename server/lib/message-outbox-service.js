'use strict';

const fs = require('fs');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');
const { PerpetualOutbox } = require('./perpetual-outbox');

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
      }
      this.effects.exec('COMMIT;');
    } catch (error) {
      try { this.effects.exec('ROLLBACK;'); } catch (_) {}
      throw error;
    }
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
