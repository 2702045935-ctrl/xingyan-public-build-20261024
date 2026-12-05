'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { PerpetualOutbox } = require('./perpetual-outbox');

class PushOutboxService {
  constructor(options = {}) {
    const dataDir = options.dataDir
      ? path.resolve(String(options.dataDir))
      : '';
    if (!dataDir) throw new TypeError('push outbox requires dataDir');
    if (typeof options.pushToUser !== 'function') {
      throw new TypeError('push outbox requires pushToUser');
    }
    if (!options.secret) throw new TypeError('push outbox requires secret');
    fs.mkdirSync(dataDir, { recursive: true });
    this.pushToUser = options.pushToUser;
    this.key = crypto.createHash('sha256')
      .update(String(options.secret) + '|push-outbox-v1')
      .digest();
    this.outbox = new PerpetualOutbox({
      databaseFile: path.join(dataDir, 'perpetual-push.sqlite3'),
      maxQueue: options.maxQueue || 100_000,
      maxConcurrency: options.maxConcurrency || 32,
      maxAttempts: options.maxAttempts || 6,
      retryBaseMs: options.retryBaseMs || 500,
      retryMaxMs: options.retryMaxMs || 30_000,
      checkpointDelayMs: options.checkpointDelayMs ?? 2,
      maxCompletedTasks: options.maxCompletedTasks || 500_000,
      onError: typeof options.onError === 'function' ? options.onError : () => {}
    });
    this.outbox.register('push', async (event) => {
      const payload = this.decrypt(event.payload);
      const opts = Object.assign({}, payload.opts || {});
      if (!opts.collapse) opts.collapse = String(event.eventId).slice(0, 64);
      await this.pushToUser(payload.userId, opts);
    });
  }

  encrypt(value) {
    const iv = crypto.randomBytes(12);
    const cipher = crypto.createCipheriv('aes-256-gcm', this.key, iv);
    const plaintext = Buffer.from(JSON.stringify(value), 'utf8');
    const ciphertext = Buffer.concat([
      cipher.update(plaintext),
      cipher.final()
    ]);
    return [
      iv.toString('base64url'),
      cipher.getAuthTag().toString('base64url'),
      ciphertext.toString('base64url')
    ].join('.');
  }

  decrypt(value) {
    const parts = String(value || '').split('.');
    if (parts.length !== 3) throw new Error('invalid encrypted push payload');
    const decipher = crypto.createDecipheriv(
      'aes-256-gcm',
      this.key,
      Buffer.from(parts[0], 'base64url')
    );
    decipher.setAuthTag(Buffer.from(parts[1], 'base64url'));
    const plaintext = Buffer.concat([
      decipher.update(Buffer.from(parts[2], 'base64url')),
      decipher.final()
    ]);
    return JSON.parse(plaintext.toString('utf8'));
  }

  enqueue(userId, opts, eventId = '') {
    if (!userId) return Promise.resolve({ skipped: true, duplicate: false });
    const id = String(eventId || '').trim()
      || 'push-' + Date.now() + '-' + crypto.randomBytes(8).toString('hex');
    const encrypted = this.encrypt({
      userId: String(userId),
      opts: opts || {}
    });
    return this.outbox.publish('push', id, {
      eventId: id,
      userId: String(userId),
      payload: encrypted
    }, { durable: true });
  }

  snapshot() {
    return {
      enabled: true,
      encryptedPayloads: true,
      outbox: this.outbox.snapshot(),
      storage: this.outbox.runtime.storageStats()
    };
  }

  async stop(options = {}) {
    return this.outbox.stop(options);
  }
}

module.exports = {
  PushOutboxService
};
