'use strict';

const { PerpetualRuntime } = require('./perpetual-runtime');

class PerpetualOutbox {
  constructor(options = {}) {
    if (!options.databaseFile) {
      throw new TypeError('perpetual outbox requires databaseFile');
    }
    this.runtime = options.runtime || new PerpetualRuntime(options);
    this.runtime.on('error', (error) => this.onRuntimeError(error));
    this.onRuntimeError = typeof options.onError === 'function'
      ? options.onError
      : () => {};
    this.stats = {
      published: 0,
      duplicate: 0
    };
  }

  register(topic, handler) {
    const name = String(topic || '').trim();
    if (!name || typeof handler !== 'function') {
      throw new TypeError('topic and handler are required');
    }
    this.runtime.handle('outbox:' + name, async (event, context) => {
      await handler(event.payload, {
        topic: name,
        eventId: event.eventId,
        attempt: context.attempt,
        runtime: this.runtime
      });
    });
    return this;
  }

  async publish(topic, eventId, payload, options = {}) {
    const name = String(topic || '').trim();
    const id = String(eventId || '').trim();
    if (!name || !id) throw new TypeError('topic and eventId are required');
    try {
      const task = await this.runtime.submit({
        id: 'outbox:' + name + ':' + id,
        type: 'outbox:' + name,
        payload: { topic: name, eventId: id, payload }
      }, options);
      if (task && task.duplicate) {
        this.stats.duplicate += 1;
        return { eventId: id, topic: name, duplicate: true, task };
      }
      this.stats.published += 1;
      return { eventId: id, topic: name, duplicate: false, task };
    } catch (error) {
      if (error && error.code === 'DUPLICATE_TASK') {
        this.stats.duplicate += 1;
        return { eventId: id, topic: name, duplicate: true };
      }
      throw error;
    }
  }

  start() {
    this.runtime.start();
    return this;
  }

  async flush() {
    await this.runtime.flush();
  }

  waitForIdle(timeoutMs) {
    return this.runtime.waitForIdle(timeoutMs);
  }

  async stop(options) {
    return this.runtime.stop(options);
  }

  snapshot() {
    return Object.assign({
      outboxStats: Object.assign({}, this.stats)
    }, this.runtime.snapshot());
  }
}

module.exports = {
  PerpetualOutbox
};
