'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { EventEmitter } = require('events');
const { DatabaseSync } = require('node:sqlite');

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
    this.databaseFile = options.databaseFile
      ? path.resolve(String(options.databaseFile))
      : '';
    this.sqliteSynchronous = ['FULL', 'NORMAL', 'OFF'].includes(
      String(options.sqliteSynchronous || 'FULL').toUpperCase()
    )
      ? String(options.sqliteSynchronous || 'FULL').toUpperCase()
      : 'FULL';
    this.sqliteMaxPageCount = positiveInteger(
      options.sqliteMaxPageCount,
      0
    );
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
    this.maxCompletedTasks = positiveInteger(
      options.maxCompletedTasks,
      100_000
    );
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
    this._dirtyJobIds = new Set();
    this._deletedJobIds = new Set();
    this._dirtyDeadLetterIds = new Set();
    this._completedJobIds = new Map();
    this._completedCount = 0;
    this._idleHandled = false;
    this._reclaiming = false;
    this._db = null;
    this._statements = null;
    if (this.databaseFile) this._openSqlite();
    this._load();
    if (options.autoStart === false) {
      this.state = 'paused';
    } else {
      this.start();
    }
  }

  _openSqlite() {
    if (!this.databaseFile || this._db) return;
    fs.mkdirSync(path.dirname(this.databaseFile), { recursive: true });
    const db = new DatabaseSync(this.databaseFile);
    db.exec('PRAGMA busy_timeout = 10000;');
    db.exec('PRAGMA journal_mode = WAL;');
    db.exec(`PRAGMA synchronous = ${this.sqliteSynchronous};`);
    db.exec(`
      CREATE TABLE IF NOT EXISTS runtime_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS runtime_jobs (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        payload TEXT NOT NULL,
        attempts INTEGER NOT NULL,
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        next_attempt_at INTEGER NOT NULL,
        last_error TEXT NOT NULL
      );
      CREATE INDEX IF NOT EXISTS runtime_jobs_due
        ON runtime_jobs(status, next_attempt_at, created_at);
      CREATE TABLE IF NOT EXISTS runtime_dead_letters (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        payload TEXT NOT NULL,
        attempts INTEGER NOT NULL,
        last_error TEXT NOT NULL,
        dead_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS runtime_completed (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        completed_at INTEGER NOT NULL
      );
      CREATE INDEX IF NOT EXISTS runtime_completed_at
        ON runtime_completed(completed_at);
    `);
    this._db = db;
    this._statements = {
      selectJobs: db.prepare(`
        SELECT * FROM runtime_jobs
        ORDER BY next_attempt_at, created_at, id
      `),
      countJobs: db.prepare('SELECT COUNT(*) AS count FROM runtime_jobs'),
      selectDead: db.prepare(`
        SELECT * FROM runtime_dead_letters
        ORDER BY dead_at, id
      `),
      upsertJob: db.prepare(`
        INSERT INTO runtime_jobs(
          id, type, payload, attempts, status, created_at, updated_at,
          next_attempt_at, last_error
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          type = excluded.type,
          payload = excluded.payload,
          attempts = excluded.attempts,
          status = excluded.status,
          created_at = excluded.created_at,
          updated_at = excluded.updated_at,
          next_attempt_at = excluded.next_attempt_at,
          last_error = excluded.last_error
      `),
      deleteJob: db.prepare('DELETE FROM runtime_jobs WHERE id = ?'),
      upsertDead: db.prepare(`
        INSERT INTO runtime_dead_letters(
          id, type, payload, attempts, last_error, dead_at
        ) VALUES (?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          type = excluded.type,
          payload = excluded.payload,
          attempts = excluded.attempts,
          last_error = excluded.last_error,
          dead_at = excluded.dead_at
      `),
      pruneDead: db.prepare(`
        DELETE FROM runtime_dead_letters
        WHERE id NOT IN (
          SELECT id FROM runtime_dead_letters
          ORDER BY dead_at DESC, id DESC
          LIMIT ?
        )
      `),
      selectCompleted: db.prepare(
        'SELECT id, type, completed_at FROM runtime_completed WHERE id = ?'
      ),
      countCompleted: db.prepare(
        'SELECT COUNT(*) AS count FROM runtime_completed'
      ),
      insertCompleted: db.prepare(`
        INSERT INTO runtime_completed(id, type, completed_at)
        VALUES (?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          type = excluded.type,
          completed_at = excluded.completed_at
      `),
      pruneCompleted: db.prepare(`
        DELETE FROM runtime_completed
        WHERE id NOT IN (
          SELECT id FROM runtime_completed
          ORDER BY completed_at DESC, id DESC
          LIMIT ?
        )
      `),
      getVersion: db.prepare(
        "SELECT value FROM runtime_meta WHERE key = 'version'"
      ),
      setVersion: db.prepare(`
        INSERT INTO runtime_meta(key, value) VALUES ('version', ?)
        ON CONFLICT(key) DO UPDATE SET value = excluded.value
      `)
    };
    this._completedCount = Number(
      this._statements.countCompleted.get().count
    ) || 0;
    if (this.sqliteMaxPageCount > 0) {
      db.exec(`PRAGMA max_page_count = ${this.sqliteMaxPageCount};`);
    }
    const version = this._statements.getVersion.get();
    if (version && Number(version.value) !== VERSION) {
      this._closeSqlite();
      throw new Error('unsupported perpetual runtime database version');
    }
    this._statements.setVersion.run(String(VERSION));
  }

  _closeSqlite() {
    if (this._db) {
      try {
        this._db.close();
      } catch (_) {}
    }
    this._db = null;
    this._statements = null;
  }

  _markJobDirty(id, deleted = false) {
    const key = String(id || '');
    if (!key) return;
    if (deleted) {
      this._dirtyJobIds.delete(key);
      this._deletedJobIds.add(key);
    } else {
      this._dirtyDeadLetterIds.delete(key);
      this._deletedJobIds.delete(key);
      this._dirtyJobIds.add(key);
    }
    this._requestPersist(false);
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
    if (this.databaseFile && !this._db) this._openSqlite();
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
    if (this._completedJobIds.has(id)) {
      return {
        id,
        type,
        status: 'completed',
        duplicate: true
      };
    }
    if (this._statements) {
      const completed = this._statements.selectCompleted.get(id);
      if (completed) {
        return {
          id,
          type,
          status: 'completed',
          duplicate: true,
          completedAt: new Date(
            Number(completed.completed_at) || 0
          ).toISOString()
        };
      }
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
    this._deletedJobIds.delete(id);
    this._dirtyJobIds.add(id);
    this.stats.accepted += 1;
    const persisted = this._requestPersist(options.durable !== false);
    this._schedulePump(0);
    return persisted.then(() => this.taskSnapshot(id)).catch((error) => {
      if (this.jobs.get(id) === job) {
        this.jobs.delete(id);
        this._dirtyJobIds.delete(id);
        this._deletedJobIds.delete(id);
      }
      throw error;
    });
  }

  cancel(id) {
    const key = String(id || '');
    const job = this.jobs.get(key);
    if (!job || job.status === 'running') return false;
    this.jobs.delete(key);
    this._markJobDirty(key, true);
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
      storage: this.databaseFile ? 'sqlite-wal' : 'json',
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

  checkpoint() {
    if (!this._db) return false;
    this._db.exec('PRAGMA wal_checkpoint(TRUNCATE);');
    return true;
  }

  storageStats() {
    if (!this._statements) {
      return {
        enabled: false,
        storage: this.stateFile ? 'json' : 'memory'
      };
    }
    const fileBytes = (suffix = '') => {
      try { return fs.statSync(this.databaseFile + suffix).size; }
      catch (_) { return 0; }
    };
    const pageCount = Number(
      this._db.prepare('PRAGMA page_count').get().page_count
    ) || 0;
    const pageSize = Number(
      this._db.prepare('PRAGMA page_size').get().page_size
    ) || 0;
    return {
      enabled: true,
      storage: 'sqlite-wal',
      jobs: Number(this._statements.countJobs.get().count) || 0,
      completed: this._completedCount,
      deadLetters: this.deadLetters.length,
      pageCount,
      pageSize,
      databaseBytes: fileBytes(''),
      walBytes: fileBytes('-wal'),
      sharedMemoryBytes: fileBytes('-shm')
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
    let flushError = null;
    try {
      await this.flush();
      if (this._db) this.checkpoint();
    } catch (error) {
      flushError = error;
    } finally {
      this._closeSqlite();
    }
    if (flushError) throw flushError;
    return this.snapshot();
  }

  _load() {
    if (this.databaseFile) {
      this._loadSqlite();
      return;
    }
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

  _loadSqlite() {
    if (!this._statements) return;
    const rows = this._statements.selectJobs.all();
    for (const row of rows) {
      const now = Date.now();
      const job = {
        id: String(row.id),
        type: String(row.type),
        payload: JSON.parse(String(row.payload || 'null')),
        attempts: Math.max(0, Number(row.attempts) || 0),
        status: 'pending',
        createdAt: Number(row.created_at) || now,
        updatedAt: now,
        nextAttemptAt: now,
        lastError: String(row.last_error || '')
      };
      this.jobs.set(job.id, job);
      this.stats.recoveredJobs += 1;
    }
    this.deadLetters = this._statements.selectDead.all().map((row) => ({
      id: String(row.id),
      type: String(row.type),
      payload: JSON.parse(String(row.payload || 'null')),
      attempts: Math.max(0, Number(row.attempts) || 0),
      lastError: String(row.last_error || ''),
      deadAt: new Date(Number(row.dead_at) || 0).toISOString()
    }));

    if (!rows.length && this.stateFile && fs.existsSync(this.stateFile)) {
      const legacy = JSON.parse(fs.readFileSync(this.stateFile, 'utf8'));
      const legacyJobs = Array.isArray(legacy.jobs) ? legacy.jobs : [];
      for (const row of legacyJobs) {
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
        this._dirtyJobIds.add(job.id);
        this.stats.recoveredJobs += 1;
      }
      if (this.jobs.size) this._requestPersist(false);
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
    if (!this.stateFile && !this.databaseFile) return Promise.resolve();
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
    if ((!this.stateFile && !this.databaseFile) || !this._dirty) return;
    const waiters = this._persistWaiters.splice(0);
    this._persistPromise = (async () => {
      if (this.databaseFile) {
        this._persistSqlite();
      } else {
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
      }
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

  _persistSqlite() {
    if (!this._db) this._openSqlite();
    if (!this._db) throw new Error('perpetual runtime database is not open');
    const dirtyJobs = Array.from(this._dirtyJobIds);
    const deletedJobs = Array.from(this._deletedJobIds);
    const dirtyDeadLetters = Array.from(this._dirtyDeadLetterIds);
    this._db.exec('BEGIN IMMEDIATE;');
    try {
      for (const id of deletedJobs) {
        this._statements.deleteJob.run(id);
      }
      for (const id of dirtyJobs) {
        const job = this.jobs.get(id);
        if (!job) continue;
        this._statements.upsertJob.run(
          job.id,
          job.type,
          JSON.stringify(job.payload),
          job.attempts,
          job.status,
          job.createdAt,
          job.updatedAt,
          job.nextAttemptAt,
          job.lastError || ''
        );
      }
      for (const id of dirtyDeadLetters) {
        const dead = this.deadLetters.find((entry) => entry.id === id);
        if (!dead) continue;
        this._statements.upsertDead.run(
          dead.id,
          dead.type,
          JSON.stringify(dead.payload),
          dead.attempts,
          dead.lastError || '',
          Date.parse(dead.deadAt) || Date.now()
        );
      }
      for (const [id, type] of this._completedJobIds.entries()) {
        this._statements.insertCompleted.run(id, type, Date.now());
      }
      this._statements.pruneDead.run(this.maxDeadLetters);
      if (this._completedJobIds.size) {
        this._completedCount += this._completedJobIds.size;
      }
      if (this._completedCount > this.maxCompletedTasks) {
        this._statements.pruneCompleted.run(this.maxCompletedTasks);
        this._completedCount = this.maxCompletedTasks;
      }
      this._db.exec('COMMIT;');
    } catch (error) {
      try { this._db.exec('ROLLBACK;'); } catch (_) {}
      throw error;
    }
    this._dirtyJobIds.clear();
    this._deletedJobIds.clear();
    this._dirtyDeadLetterIds.clear();
    this._completedJobIds.clear();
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
      if (this._statements) {
        this._completedJobIds.set(job.id, job.type);
      }
      this._markJobDirty(job.id, true);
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
        this._deletedJobIds.add(job.id);
        this._dirtyDeadLetterIds.add(job.id);
        this._requestPersist(false);
        this.stats.deadLettered += 1;
        this.emit('dead-letter', this.deadLetters[this.deadLetters.length - 1]);
      } else {
        const backoff = Math.min(
          this.retryMaxMs,
          this.retryBaseMs * 2 ** Math.max(0, job.attempts - 1)
        );
        job.status = 'retry';
        job.nextAttemptAt = Date.now() + backoff;
        this._markJobDirty(job.id, false);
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
