'use strict';

const os = require('os');
const { monitorEventLoopDelay, performance } = require('perf_hooks');

const STATE_ORDER = { normal: 0, guarded: 1, open: 2 };
const GUARDED_API_PREFIXES = [
  '/api/session',
  '/api/login',
  '/api/logout',
  '/api/captcha',
  '/api/account',
  '/api/me',
  '/api/chats',
  '/api/friends',
  '/api/payment',
  '/api/transfer',
  '/api/redpacket',
  '/api/wallet',
  '/api/pay',
  '/api/branding',
  '/api/ui',
  '/api/endpoints'
];
const ALWAYS_ALLOWED_API = new Set([
  '/api/health',
  '/api/version',
  '/api/capacity/moments'
]);
const PAYMENT_PRIORITY_API = [
  '/api/payment',
  '/api/pay',
  '/api/transfer',
  '/api/transfers',
  '/api/redpacket',
  '/api/redpackets',
  '/api/wallet',
  '/api/ledger'
];
const BOUNDED_READ_API = new Set([
  '/api/moments'
]);

function optionNumber(options, key, envName, fallback, minimum = -Infinity) {
  const raw = options[key] !== undefined ? options[key] : process.env[envName];
  const value = Number(raw);
  return Number.isFinite(value) && value >= minimum ? value : fallback;
}

function optionBoolean(options, key, envName, fallback) {
  if (options[key] !== undefined) return options[key] === true;
  if (process.env[envName] === undefined) return fallback;
  return ['1', 'true', 'yes', 'on'].includes(
    String(process.env[envName]).toLowerCase()
  );
}

function mb(bytes) {
  return Math.round((Number(bytes) || 0) / 1024 / 1024);
}

function finiteMs(value) {
  const n = Number(value);
  return Number.isFinite(n) && n >= 0 ? Math.round(n * 100) / 100 : 0;
}

class RuntimePressureGate {
  constructor(options = {}) {
    this.options = options;
    this.enabled = optionBoolean(options, 'enabled', 'RESOURCE_BREAKER_ENABLED', true);
    this.autoStart = options.autoStart !== false;
    this.sampleMs = Math.max(100,
      optionNumber(options, 'sampleMs', 'RESOURCE_BREAKER_SAMPLE_MS', 1000, 100));
    this.warmupMs = Math.max(0,
      optionNumber(options, 'warmupMs', 'RESOURCE_BREAKER_WARMUP_MS', 5000, 0));
    this.enterGuardedSamples = Math.max(1,
      optionNumber(options, 'enterGuardedSamples',
        'RESOURCE_BREAKER_ENTER_GUARDED_SAMPLES', 3, 1));
    this.enterOpenSamples = Math.max(1,
      optionNumber(options, 'enterOpenSamples',
        'RESOURCE_BREAKER_ENTER_OPEN_SAMPLES', 2, 1));
    this.recoverSamples = Math.max(1,
      optionNumber(options, 'recoverSamples',
        'RESOURCE_BREAKER_RECOVER_SAMPLES', 12, 1));

    const totalMemoryMb = Math.max(1, mb(os.totalmem()));
    const defaultGuardedRss = Math.min(3072, Math.max(768, totalMemoryMb * 0.55));
    const defaultOpenRss = Math.min(4608, Math.max(1024, totalMemoryMb * 0.75));
    this.thresholds = {
      guardedElu: optionNumber(options, 'guardedElu',
        'RESOURCE_BREAKER_GUARD_ELU', 0.95, 0),
      guardedLagP99Ms: optionNumber(options, 'guardedLagP99Ms',
        'RESOURCE_BREAKER_GUARD_LAG_P99_MS', 250, 0),
      openLagP99Ms: optionNumber(options, 'openLagP99Ms',
        'RESOURCE_BREAKER_OPEN_LAG_P99_MS', 750, 0),
      guardedRssMb: optionNumber(options, 'guardedRssMb',
        'RESOURCE_BREAKER_GUARD_RSS_MB', defaultGuardedRss, 1),
      openRssMb: optionNumber(options, 'openRssMb',
        'RESOURCE_BREAKER_OPEN_RSS_MB', defaultOpenRss, 1),
      guardedLoadPerCore: optionNumber(options, 'guardedLoadPerCore',
        'RESOURCE_BREAKER_GUARD_LOAD_PER_CORE', 2, 0),
      openLoadPerCore: optionNumber(options, 'openLoadPerCore',
        'RESOURCE_BREAKER_OPEN_LOAD_PER_CORE', 4, 0)
    };

    this.state = 'normal';
    this.desiredState = 'normal';
    this.reasons = [];
    this.candidateState = '';
    this.candidateSamples = 0;
    this.recoverySamples = 0;
    this.changedAt = new Date().toISOString();
    this.startedAt = Date.now();
    this.lastSampleAt = 0;
    this.lastMetrics = this.emptyMetrics();
    this._lastElu = this.currentElu();
    this._lastSampleWall = Date.now();
    this._histogram = null;
    this._timer = null;
    this._logger = typeof options.logger === 'function'
      ? options.logger
      : (message) => console.log(message);
    if (this.enabled && this.autoStart) this.start();
  }

  emptyMetrics() {
    return {
      lagP99Ms: 0,
      lagMaxMs: 0,
      lagMeanMs: 0,
      elu: 0,
      rssMb: 0,
      heapUsedMb: 0,
      systemFreeMb: 0,
      systemTotalMb: 0,
      load1: 0,
      loadPerCore: 0
    };
  }

  currentElu() {
    try {
      return performance.eventLoopUtilization();
    } catch (_) {
      return null;
    }
  }

  start() {
    if (!this.enabled || this._timer) return this;
    try {
      this._histogram = monitorEventLoopDelay({ resolution: 20 });
      this._histogram.enable();
    } catch (_) {
      this._histogram = null;
    }
    this._lastElu = this.currentElu();
    this._lastSampleWall = Date.now();
    this._timer = setInterval(() => {
      try {
        this.sample();
      } catch (error) {
        this.reasons = ['sample-error'];
        this.lastMetrics = Object.assign(this.lastMetrics, {
          sampleError: String(error && error.message || error).slice(0, 120)
        });
      }
    }, this.sampleMs);
    if (this._timer.unref) this._timer.unref();
    return this;
  }

  stop() {
    if (this._timer) clearInterval(this._timer);
    this._timer = null;
    if (this._histogram) {
      try {
        this._histogram.disable();
      } catch (_) {}
    }
    this._histogram = null;
    return this;
  }

  sample(nowMs = Date.now()) {
    if (!this.enabled) {
      this.setState('normal', []);
      return this.snapshot();
    }
    const expectedWall = this._lastSampleWall + this.sampleMs;
    const wallLagMs = Math.max(0, nowMs - expectedWall);
    this._lastSampleWall = nowMs;

    let lagP99Ms = wallLagMs;
    let lagMaxMs = wallLagMs;
    let lagMeanMs = wallLagMs;
    if (this._histogram) {
      lagP99Ms = Math.max(lagP99Ms, finiteMs(this._histogram.percentile(99) / 1e6));
      lagMaxMs = Math.max(lagMaxMs, finiteMs(this._histogram.max / 1e6));
      lagMeanMs = Math.max(lagMeanMs, finiteMs(this._histogram.mean / 1e6));
      this._histogram.reset();
    }

    const current = this.currentElu();
    let elu = 0;
    if (current && this._lastElu) {
      try {
        elu = performance.eventLoopUtilization(current, this._lastElu).utilization;
      } catch (_) {
        elu = current.utilization || 0;
      }
    } else if (current) {
      elu = current.utilization || 0;
    }
    if (current) this._lastElu = current;

    const mem = process.memoryUsage();
    const load1 = Math.max(0, Number(os.loadavg()[0]) || 0);
    const cpuCount = Math.max(1, os.cpus().length || 1);
    const metrics = {
      lagP99Ms: finiteMs(lagP99Ms),
      lagMaxMs: finiteMs(lagMaxMs),
      lagMeanMs: finiteMs(lagMeanMs),
      elu: Math.round(Math.max(0, Math.min(1, elu)) * 10000) / 10000,
      rssMb: mb(mem.rss),
      heapUsedMb: mb(mem.heapUsed),
      systemFreeMb: mb(os.freemem()),
      systemTotalMb: mb(os.totalmem()),
      load1: Math.round(load1 * 100) / 100,
      loadPerCore: Math.round((load1 / cpuCount) * 100) / 100
    };
    this.evaluate(metrics, nowMs);
    return this.snapshot();
  }

  evaluate(metrics, nowMs = Date.now()) {
    this.lastSampleAt = nowMs;
    this.lastMetrics = Object.assign(this.emptyMetrics(), metrics || {});
    if (!this.enabled) {
      this.setState('normal', []);
      return this.snapshot();
    }
    if (nowMs - this.startedAt < this.warmupMs) {
      this.desiredState = 'normal';
      this.reasons = ['warmup'];
      this.candidateState = '';
      this.candidateSamples = 0;
      this.recoverySamples = 0;
      return this.snapshot();
    }

    const m = this.lastMetrics;
    const t = this.thresholds;
    const openReasons = [];
    const guardedReasons = [];
    if (m.elu >= t.guardedElu) guardedReasons.push('event-loop-utilization');
    if (m.lagP99Ms >= t.openLagP99Ms) openReasons.push('event-loop-lag-p99');
    else if (m.lagP99Ms >= t.guardedLagP99Ms) guardedReasons.push('event-loop-lag-p99');
    if (m.rssMb >= t.openRssMb) openReasons.push('process-rss');
    else if (m.rssMb >= t.guardedRssMb) guardedReasons.push('process-rss');
    if (m.loadPerCore >= t.openLoadPerCore) openReasons.push('load-per-core');
    else if (m.loadPerCore >= t.guardedLoadPerCore) guardedReasons.push('load-per-core');

    const desired = openReasons.length ? 'open'
      : (guardedReasons.length ? 'guarded' : 'normal');
    this.desiredState = desired;
    this.reasons = openReasons.length ? openReasons : guardedReasons;

    const currentRank = STATE_ORDER[this.state];
    const desiredRank = STATE_ORDER[desired];
    if (desiredRank > currentRank) {
      this.recoverySamples = 0;
      if (this.candidateState === desired) {
        this.candidateSamples += 1;
      } else {
        this.candidateState = desired;
        this.candidateSamples = 1;
      }
      const required = desired === 'open'
        ? this.enterOpenSamples
        : this.enterGuardedSamples;
      if (this.candidateSamples >= required) this.setState(desired, this.reasons);
      return this.snapshot();
    }
    if (desiredRank < currentRank) {
      this.candidateState = '';
      this.candidateSamples = 0;
      this.recoverySamples += 1;
      if (this.recoverySamples >= this.recoverSamples) {
        this.recoverySamples = 0;
        this.setState(this.state === 'open' ? 'guarded' : 'normal', this.reasons);
      }
      return this.snapshot();
    }

    this.candidateState = '';
    this.candidateSamples = 0;
    this.recoverySamples = 0;
    return this.snapshot();
  }

  setState(nextState, reasons) {
    const previous = this.state;
    this.state = STATE_ORDER[nextState] === undefined ? 'normal' : nextState;
    this.reasons = Array.isArray(reasons) ? reasons.slice() : [];
    this.candidateState = '';
    this.candidateSamples = 0;
    this.recoverySamples = 0;
    if (previous === this.state) return;
    this.changedAt = new Date().toISOString();
    const why = this.reasons.length ? ` (${this.reasons.join(',')})` : '';
    const m = this.lastMetrics;
    this._logger(`[资源熔断] ${previous} -> ${this.state}${why}`
      + ` elu=${m.elu} lagP99=${m.lagP99Ms}ms rss=${m.rssMb}MB load/core=${m.loadPerCore}`);
  }

  httpDecision(method, pathname) {
    const pathName = String(pathname || '');
    if (!this.enabled || this.state === 'normal') return { allow: true };
    if (PAYMENT_PRIORITY_API.some((prefix) =>
      pathName === prefix || pathName.startsWith(prefix + '/'))) {
      return {
        allow: true,
        state: this.state,
        reason: 'payment-priority'
      };
    }
    if (ALWAYS_ALLOWED_API.has(pathName)) return { allow: true };
    if (method === 'GET' && BOUNDED_READ_API.has(pathName)) return { allow: true };
    if (!pathName.startsWith('/api')) return { allow: true };
    if (this.state === 'open') {
      return {
        allow: false,
        state: this.state,
        status: 503,
        retryAfterSeconds: 2,
        error: '服务正在自动恢复，请稍后重试'
      };
    }
    const essential = GUARDED_API_PREFIXES.some((prefix) =>
      pathName === prefix || pathName.startsWith(prefix + '/')
    );
    if (essential) return { allow: true };
    return {
      allow: false,
      state: this.state,
      status: 503,
      retryAfterSeconds: 1,
      error: '服务繁忙，已暂时暂停高开销功能，请稍后重试'
    };
  }

  wsDecision() {
    if (!this.enabled || this.state !== 'open') return { allow: true };
    return {
      allow: false,
      state: this.state,
      status: 503,
      retryAfterSeconds: 3,
      error: '服务正在自动降载，请稍后重连'
    };
  }

  broadcastBatch(configured) {
    const value = Math.max(1, Number(configured) || 1);
    if (this.state === 'open') return Math.min(value, 256);
    if (this.state === 'guarded') return Math.min(value, 1024);
    return value;
  }

  messageLimit(configured) {
    const value = Math.max(1, Number(configured) || 1);
    if (this.state === 'open') return Math.min(value, 300);
    if (this.state === 'guarded') return Math.min(value, 1500);
    return value;
  }

  snapshot() {
    return {
      enabled: this.enabled,
      state: this.state,
      desiredState: this.desiredState,
      reasons: this.reasons.slice(),
      changedAt: this.changedAt,
      lastSampleAt: this.lastSampleAt
        ? new Date(this.lastSampleAt).toISOString()
        : '',
      sampleMs: this.sampleMs,
      warmupMs: this.warmupMs,
      thresholds: Object.assign({}, this.thresholds),
      metrics: Object.assign({}, this.lastMetrics)
    };
  }
}

module.exports = { RuntimePressureGate };
