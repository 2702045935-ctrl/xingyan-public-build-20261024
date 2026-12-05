'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { EventEmitter } = require('events');

const VERSION = 1;

function positiveInteger(value, fallback) {
  const number = Number(value);
  return Number.isInteger(number) && number > 0 ? number : fallback;
}

function nonNegativeNumber(value, fallback) {
  const number = Number(value);
  return Number.isFinite(number) && number >= 0 ? number : fallback;
}

function stableJson(value) {
  if (Array.isArray(value)) {
    return '[' + value.map(stableJson).join(',') + ']';
  }
  if (value && typeof value === 'object') {
    return '{' + Object.keys(value).sort().map((key) =>
      JSON.stringify(key) + ':' + stableJson(value[key])).join(',') + '}';
  }
  return JSON.stringify(value);
}

class QueueFullError extends Error {
  constructor(limit) {
    super(`perpetual runtime queue is full (${limit})`);
    this.name = 'QueueFullError';
    this.code = 'QUEUE_FULL';
    this.limit = limit;
  }
}

class PerpetualRuntime extends EventEmitter {
  constructor(options = {}) {
    super();
    this.stateFile = options.stateFile
      ? path.resolve(String(options.stateFile))
      : '';
    this.maxQueue = positiveInteger(options.maxQueue, 10_000);
    this.maxConcurrency = positiveInteger(options.maxConcurrency, 32);
    this.maxAttempts = positiveInteger(options.maxAttempts, 4);
    this.retryBaseMs = Math.max(
      1,
      nonNegativeNumber(options.retryBaseMs, 100)
    );
    this.retryMaxMs = Math.max(
      this.retryBaseMs,
      nonNegativeNumber(options.retryMaxMs, 30_000)
    );
    this.maxRssMb = Math.max(
      1,
      nonNegativeNumber(options.maxRssMb, 1024)
    );
    this.coolingMs = Math.max(
      10,
      nonNegativeNumber(options.coolingMs, 250)
    );
    this.checkpointDelayMs = Math.max(
      0,
      nonNegativeNumber(options.checkpointDelayMs, 2)
    );
    this.maxDeadLetters = positiveInteger(options.maxDeadLetters, 1000);
    this.durableBeforeDispatch = options.durableBeforeDispatch !== false;
    this.rssProvider = typeof options.rssProvider === 'function'
      ? options.rssProvider
      : () => Math.round(process.memoryUsage().rss / 1024 / 1024);
    this.onIdle = typeof options.onIdle === 'function'
      ? options.onIdle
      : null;

    this.handlers = new Map();
    this.jobs = new Map();
    this.deadLetters = [];
    this.sequence = 0;
    this.version = VERSION;
    this.state = 'idle';
    this.stats = {
      accepted: 0,
      completed: 0,
      failedAttempts: 0,
      retried: 0,
      deadLettered: 0,
      coolingEntries: 0,
      idleReclaims: 0,
      checkpoints: 0,
      recoveredJobs: 0
    };

    this._stopped = false;
    this._started = false;
    this._active = 0;
    this._pumping = false;
    this._wakeTimer = null;
    this._wakeAt = Infinity;
    this._persistScheduled = false;
    this._persistPromise = null;
    this._persistWaiters = [];
    this._dirty = false;
    this._idleHandled = false;
    this._reclaiming = false;
    this._load();
    if (options.autoStart === false) {
      this.state = 'paused';
    } else {
      this.start();
    }
  }

  handle(type, handler) {
    if (!type || typeof handler !== 'function') {
      throw new TypeError('handler type and function are required');
    }
    this.handlers.set(String(type), handler);
    return this;
  }

  start() {
    if (this._started && !this._stopped) return this;
    this._stopped = false;
    this._started = true;
    this.state = this._active ? 'running' : 'idle';
    this._schedulePump(0);
    return this;
  }

  async submit(task, options = {}) {
    if (this._stopped) throw new Error('perpetual runtime is stopped');
    if (!task || typeof task !== 'object') {
      throw new TypeError('task object is required');
    }
    const type = String(task.type || '').trim();
    if (!type) throw new TypeError('task.type is required');
    const id = String(task.id || (
      type + '-' + Date.now() + '-' + crypto.randomBytes(6).toString('hex')
    ));
    if (this.jobs.has(id)) {
      throw Object.assign(new Error(`duplicate task id: ${id}`), {
        code: 'DUPLICATE_TASK',
        taskId: id
      });
    }
    if (this.jobs.size >= this.maxQueue) {
      throw new QueueFullError(this.maxQueue);
    }
    let payload = task.payload;
    if (payload === undefined) payload = null;
    stableJson(payload);
    const now = Date.now();
    const job = {
      id,
      type,
      payload,
      attempts: 0,
      status: 'pending',
      createdAt: now,
      updatedAt: now,
      nextAttemptAt: now,
      lastError: ''
    };
    this.jobs.set(id, job);
    this.stats.accepted += 1;
    const persisted = this._requestPersist(options.durable !== false);
    this._schedulePump(0);
    return persisted.then(() => this.taskSnapshot(id));
  }

  cancel(id) {
    const key = String(id || '');
    const job = this.jobs.get(key);
    if (!job || job.status === 'running') return false;
    this.jobs.delete(key);
    this._requestPersist(false);
    this._schedulePump(0);
    return true;
  }

  taskSnapshot(id) {
    const job = this.jobs.get(String(id || ''));
    return job ? JSON.parse(JSON.stringify(job)) : null;
  }

  snapshot() {
    const now = Date.now();
    const pending = Array.from(this.jobs.values()).filter(
      (job) => job.status === 'pending' || job.status === 'retry'
    );
    return {
      version: this.version,
      state: this.state,
      stopped: this._stopped,
      started: this._started,
      active: this._active,
      queued: pending.length,
      retrying: pending.filter((job) => job.status === 'retry').length,
      nextAttemptAt: pending.length
        ? Math.min(...pending.map((job) => Number(job.nextAttemptAt) || now))
        : 0,
      deadLetters: this.deadLetters.length,
      maxQueue: this.maxQueue,
      maxConcurrency: this.maxConcurrency,
      rssMb: Math.max(0, Number(this.rssProvider()) || 0),
      maxRssMb: this.maxRssMb,
      stats: Object.assign({}, this.stats)
    };
  }

  async flush() {
    if (!this._dirty && !this._persistPromise) return;
    await this._persistNow();
  }

  async waitForIdle(timeoutMs = 30_000) {
    if (this._active === 0 && this.jobs.size === 0) return true;
    return new Promise((resolve) => {
      let timer = null;
      const onIdle = () => {
        if (timer) clearTimeout(timer);
        resolve(true);
      };
      this.once('idle', onIdle);
      if (timeoutMs > 0) {
        timer = setTimeout(() => {
          this.removeListener('idle', onIdle);
          resolve(false);
        }, timeoutMs);
        if (timer.unref) timer.unref();
      }
    });
  }

  async stop(options = {}) {
    if (options.drain) {
      const drained = await this.waitForIdle(
        positiveInteger(options.timeoutMs, 30_000)
      );
      if (!drained) throw new Error('perpetual runtime drain timeout');
    }
    this._stopped = true;
    this._started = false;
    this._state('stopped');
    this._clearWake();
    if (this._persistScheduled) {
      this._persistScheduled = false;
    }
    await this.flush();
    return this.snapshot();
  }

  _load() {
    if (!this.stateFile || !fs.existsSync(this.stateFile)) return;
    const parsed = JSON.parse(fs.readFileSync(this.stateFile, 'utf8'));
    if (!parsed || parsed.version !== VERSION) {
      throw new Error('unsupported perpetual runtime state version');
    }
    this.sequence = Math.max(0, Number(parsed.sequence) || 0);
    this.deadLetters = Array.isArray(parsed.deadLetters)
      ? parsed.deadLetters.slice(-this.maxDeadLetters)
      : [];
    const rows = Array.isArray(parsed.jobs) ? parsed.jobs : [];
    for (const row of rows) {
      if (!row || !row.id || !row.type) continue;
      const now = Date.now();
      const job = {
        id: String(row.id),
        type: String(row.type),
        payload: row.payload === undefined ? null : row.payload,
        attempts: Math.max(0, Number(row.attempts) || 0),
        status: 'pending',
        createdAt: Number(row.createdAt) || now,
        updatedAt: now,
        nextAttemptAt: now,
        lastError: String(row.lastError || '')
      };
      this.jobs.set(job.id, job);
      this.stats.recoveredJobs += 1;
    }
  }

  _state(nextState) {
    if (this.state === nextState) return;
    const previous = this.state;
    this.state = nextState;
    this.emit('state', { previous, state: nextState });
    if (nextState === 'idle') this.emit('idle', this.snapshot());
  }

  _requestPersist(waitForCommit) {
    if (!this.stateFile) return Promise.resolve();
    const promise = waitForCommit
      ? new Promise((resolve, reject) => {
        this._persistWaiters.push({ resolve, reject });
      })
      : null;
    this._dirty = true;
    if (!this._persistScheduled) {
      this._persistScheduled = true;
      const timer = setTimeout(() => {
        this._persistScheduled = false;
        this._persistNow().catch((error) => this.emit('error', error));
      }, this.checkpointDelayMs);
      if (timer.unref) timer.unref();
    }
    return promise || Promise.resolve();
  }

  async _persistNow() {
    if (this._persistPromise) {
      await this._persistPromise;
      if (this._dirty) return this._persistNow();
      return;
    }
    if (!this.stateFile || !this._dirty) return;
    const waiters = this._persistWaiters.splice(0);
    this._persistPromise = (async () => {
      fs.mkdirSync(path.dirname(this.stateFile), { recursive: true });
      const temporary = this.stateFile + '.' + process.pid + '.tmp';
      const body = JSON.stringify({
        version: VERSION,
        sequence: this.sequence,
        savedAt: new Date().toISOString(),
        jobs: Array.from(this.jobs.values()),
        deadLetters: this.deadLetters
      });
      const handle = fs.openSync(temporary, 'w');
      try {
        fs.writeFileSync(handle, body, 'utf8');
        fs.fsyncSync(handle);
      } finally {
        fs.closeSync(handle);
      }
      fs.renameSync(temporary, this.stateFile);
      this._dirty = false;
      this.stats.checkpoints += 1;
      for (const waiter of waiters) waiter.resolve();
    })().catch((error) => {
      for (const waiter of waiters) waiter.reject(error);
      throw error;
    }).finally(() => {
      this._persistPromise = null;
    });
    await this._persistPromise;
    if (this._dirty) return this._persistNow();
  }

  _schedulePump(delayMs) {
    if (this._stopped || !this._started) return;
    const delay = Math.max(0, Number(delayMs) || 0);
    const at = Date.now() + delay;
    if (this._wakeTimer && this._wakeAt <= at) return;
    this._clearWake();
    this._wakeAt = at;
    this._wakeTimer = setTimeout(() => {
      this._wakeTimer = null;
      this._wakeAt = Infinity;
      this._pump().catch((error) => this.emit('error', error));
    }, delay);
    if (this._wakeTimer.unref) this._wakeTimer.unref();
  }

  _clearWake() {
    if (this._wakeTimer) clearTimeout(this._wakeTimer);
    this._wakeTimer = null;
    this._wakeAt = Infinity;
  }

  async _pump() {
    if (this._stopped || !this._started || this._pumping) return;
    this._pumping = true;
    try {
      if (this.durableBeforeDispatch && this._dirty) {
        await this._persistNow();
      }
      if (this._active >= this.maxConcurrency) return;
      if (this.rssProvider() >= this.maxRssMb) {
        if (this.state !== 'cooling') {
          this.stats.coolingEntries += 1;
          this._state('cooling');
          this.emit('resource-pressure', this.snapshot());
        }
        this._schedulePump(this.coolingMs);
        return;
      }

      const now = Date.now();
      const jobs = Array.from(this.jobs.values())
        .filter((job) =>
          job.status === 'pending' || job.status === 'retry')
        .sort((left, right) =>
          (Number(left.nextAttemptAt) || 0) - (Number(right.nextAttemptAt) || 0));
      if (!jobs.length) {
        this._markIdleIfPossible();
        return;
      }
      let started = 0;
      for (const job of jobs) {
        if (this._active >= this.maxConcurrency) break;
        const dueAt = Number(job.nextAttemptAt) || now;
        if (dueAt > now) break;
        this._active += 1;
        started += 1;
        this._state('running');
        this._runJob(job);
      }
      if (!started) {
        const nextAt = Math.min(...jobs.map((job) =>
          Number(job.nextAttemptAt) || now));
        this._schedulePump(Math.max(0, nextAt - now));
      }
    } finally {
      this._pumping = false;
    }
  }

  async _runJob(job) {
    const current = this.jobs.get(job.id);
    if (!current || current !== job || job.status === 'running') {
      this._active = Math.max(0, this._active - 1);
      return;
    }
    job.status = 'running';
    job.updatedAt = Date.now();
    this.emit('task-start', this.taskSnapshot(job.id));
    try {
      const handler = this.handlers.get(job.type);
      if (!handler) throw new Error(`missing handler: ${job.type}`);
      await handler(job.payload, {
        id: job.id,
        type: job.type,
        attempt: job.attempts + 1,
        runtime: this
      });
      this.jobs.delete(job.id);
      this.stats.completed += 1;
      this.emit('task-complete', { id: job.id, type: job.type });
    } catch (error) {
      job.attempts += 1;
      job.lastError = String(error && error.message || error).slice(0, 500);
      job.updatedAt = Date.now();
      this.stats.failedAttempts += 1;
      if (job.attempts >= this.maxAttempts) {
        this.jobs.delete(job.id);
        this.deadLetters.push({
          id: job.id,
          type: job.type,
          payload: job.payload,
          attempts: job.attempts,
          lastError: job.lastError,
          deadAt: new Date().toISOString()
        });
        this.deadLetters = this.deadLetters.slice(-this.maxDeadLetters);
        this.stats.deadLettered += 1;
        this.emit('dead-letter', this.deadLetters[this.deadLetters.length - 1]);
      } else {
        const backoff = Math.min(
          this.retryMaxMs,
          this.retryBaseMs * 2 ** Math.max(0, job.attempts - 1)
        );
        job.status = 'retry';
        job.nextAttemptAt = Date.now() + backoff;
        this.stats.retried += 1;
        this.emit('task-retry', {
          id: job.id,
          type: job.type,
          attempts: job.attempts,
          nextAttemptAt: job.nextAttemptAt,
          error: job.lastError
        });
      }
    } finally {
      this._active = Math.max(0, this._active - 1);
      this._requestPersist(false);
      this._schedulePump(0);
    }
  }

  _markIdleIfPossible() {
    if (this._active || this.jobs.size || this._reclaiming) return;
    this._state('idle');
    if (this._idleHandled || !this.onIdle) return;
    this._idleHandled = true;
    this._reclaiming = true;
    Promise.resolve().then(() => this.onIdle({
      runtime: this,
      snapshot: this.snapshot()
    })).then(() => {
      this.stats.idleReclaims += 1;
    }).catch((error) => {
      this.emit('error', error);
    }).finally(() => {
      this._reclaiming = false;
    });
  }
}

module.exports = {
  PerpetualRuntime,
  QueueFullError
};
