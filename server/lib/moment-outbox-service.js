'use strict';

const fs = require('fs');
const path = require('path');
const { PerpetualOutbox } = require('./perpetual-outbox');

class MomentOutboxService {
  constructor(options = {}) {
    const dataDir = options.dataDir
      ? path.resolve(String(options.dataDir))
      : '';
    if (!dataDir) throw new TypeError('moment outbox requires dataDir');
    if (typeof options.loadMoment !== 'function') {
      throw new TypeError('moment outbox requires loadMoment');
    }
    if (typeof options.broadcastMoment !== 'function') {
      throw new TypeError('moment outbox requires broadcastMoment');
    }
    fs.mkdirSync(dataDir, { recursive: true });
    this.loadMoment = options.loadMoment;
    this.broadcastMoment = options.broadcastMoment;
    this.outbox = new PerpetualOutbox({
      databaseFile: path.join(dataDir, 'perpetual-moments.sqlite3'),
      maxQueue: options.maxQueue || 100_000,
      maxConcurrency: options.maxConcurrency || 16,
      maxAttempts: options.maxAttempts || 8,
      retryBaseMs: options.retryBaseMs || 250,
      retryMaxMs: options.retryMaxMs || 30_000,
      checkpointDelayMs: options.checkpointDelayMs ?? 2,
      maxCompletedTasks: options.maxCompletedTasks || 500_000,
      onError: typeof options.onError === 'function' ? options.onError : () => {}
    });
    this.outbox.register('moment-published', async (event) => {
      const moment = this.loadMoment(String(event.momentId));
      if (!moment) return;
      this.broadcastMoment(moment.authorId, {
        type: 'moment',
        action: 'new',
        authorId: moment.authorId,
        moment
      });
    });
  }

  enqueue(moment) {
    if (!moment || !moment.id) {
      return Promise.resolve({ skipped: true, duplicate: false });
    }
    return this.outbox.publish('moment-published', moment.id, {
      eventId: moment.id,
      momentId: moment.id,
      authorId: String(moment.authorId || ''),
      createdAt: String(moment.createdAt || new Date().toISOString())
    }, { durable: true });
  }

  snapshot() {
    return {
      enabled: true,
      outbox: this.outbox.snapshot(),
      storage: this.outbox.runtime.storageStats()
    };
  }

  async stop(options = {}) {
    return this.outbox.stop(options);
  }
}

module.exports = {
  MomentOutboxService
};
