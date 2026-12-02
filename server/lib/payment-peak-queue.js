'use strict';

function positive(value, fallback) {
  const parsed = Number(value);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : fallback;
}

function bucket(now, tokens, lastRefill, ratePerSecond, burst) {
  const elapsed = Math.max(0, now - lastRefill);
  return Math.min(burst, tokens + elapsed * ratePerSecond / 1000);
}

class PaymentPeakQueue {
  constructor(options = {}) {
    this.maxInFlight = Math.floor(positive(
      options.maxInFlight ?? process.env.PAYMENT_QUEUE_MAX_IN_FLIGHT,
      128
    ));
    this.maxWaiters = Math.floor(positive(
      options.maxWaiters ?? process.env.PAYMENT_QUEUE_MAX_WAITERS,
      5000
    ));
    this.maxWaitMs = Math.floor(positive(
      options.maxWaitMs ?? process.env.PAYMENT_QUEUE_MAX_WAIT_MS,
      1500
    ));
    this.globalRate = positive(
      options.globalRate ?? process.env.PAYMENT_QUEUE_GLOBAL_RATE,
      900
    );
    this.globalBurst = positive(
      options.globalBurst ?? process.env.PAYMENT_QUEUE_GLOBAL_BURST,
      1800
    );
    this.userRate = positive(
      options.userRate ?? process.env.PAYMENT_QUEUE_USER_RATE,
      8
    );
    this.userBurst = positive(
      options.userBurst ?? process.env.PAYMENT_QUEUE_USER_BURST,
      16
    );
    this.active = 0;
    this.sequence = 0;
    this.waiters = [];
    this.users = new Map();
    this.refillTimer = null;
    this.globalTokens = this.globalBurst;
    this.globalRefilledAt = Date.now();
  }

  acquire(key, options = {}) {
    const now = Date.now();
    const normalizedKey = String(key || 'anonymous');
    const priority = Number(options.priority) || 0;
    this.refill(now);
    if (this.canAdmit(normalizedKey)) {
      return Promise.resolve(this.admit(now, 0, normalizedKey));
    }
    if (this.waiters.length >= this.maxWaiters) {
      return Promise.resolve(this.reject('payment-queue-full', 1));
    }
    const maxWaitMs = Math.max(
      0,
      Math.min(this.maxWaitMs, Number(options.maxWaitMs) || this.maxWaitMs)
    );
    return new Promise((resolve) => {
      const waiter = {
        key: normalizedKey,
        priority,
        sequence: ++this.sequence,
        enqueuedAt: now,
        resolve,
        timer: null
      };
      waiter.timer = setTimeout(() => {
        const index = this.waiters.indexOf(waiter);
        if (index < 0) return;
        this.waiters.splice(index, 1);
        resolve(this.reject('payment-queue-timeout',
          Math.max(1, Math.ceil(this.retryDelayMs() / 1000))));
        this.pump();
      }, maxWaitMs);
      this.waiters.push(waiter);
      this.waiters.sort((a, b) =>
        b.priority - a.priority || a.sequence - b.sequence);
      this.pump();
    });
  }

  release() {
    this.active = Math.max(0, this.active - 1);
    this.pump();
  }

  snapshot() {
    const now = Date.now();
    this.refill(now);
    return {
      active: this.active,
      queued: this.waiters.length,
      maxInFlight: this.maxInFlight,
      maxWaiters: this.maxWaiters,
      maxWaitMs: this.maxWaitMs,
      globalTokens: Math.floor(this.globalTokens),
      globalBurst: this.globalBurst,
      globalRatePerSecond: this.globalRate,
      userRatePerSecond: this.userRate,
      userBurst: this.userBurst
    };
  }

  refill(now) {
    this.globalTokens = bucket(
      now,
      this.globalTokens,
      this.globalRefilledAt,
      this.globalRate,
      this.globalBurst
    );
    this.globalRefilledAt = now;
    for (const [key, state] of this.users) {
      state.tokens = bucket(
        now,
        state.tokens,
        state.refilledAt,
        this.userRate,
        this.userBurst
      );
      state.refilledAt = now;
      if (state.tokens >= this.userBurst
          && now - state.lastSeenAt > 10 * 60 * 1000) {
        this.users.delete(key);
      }
    }
  }

  canAdmit(key) {
    const user = this.userState(key, Date.now());
    return this.active < this.maxInFlight
      && this.globalTokens >= 1
      && user.tokens >= 1;
  }

  userState(key, now) {
    let state = this.users.get(key);
    if (!state) {
      state = {
        tokens: this.userBurst,
        refilledAt: now,
        lastSeenAt: now
      };
      this.users.set(key, state);
    }
    state.lastSeenAt = now;
    return state;
  }

  admit(now, waitedMs, key) {
    const user = this.userState(key, now);
    user.tokens = Math.max(0, user.tokens - 1);
    this.globalTokens = Math.max(0, this.globalTokens - 1);
    this.active += 1;
    let released = false;
    return {
      allowed: true,
      queuedMs: waitedMs,
      release: () => {
        if (released) return;
        released = true;
        this.release();
      }
    };
  }

  reject(reason, retryAfterSeconds) {
    return {
      allowed: false,
      reason,
      retryAfterSeconds,
      release: () => {}
    };
  }

  pump() {
    if (this.refillTimer) {
      clearTimeout(this.refillTimer);
      this.refillTimer = null;
    }
    const now = Date.now();
    this.refill(now);
    while (this.active < this.maxInFlight && this.waiters.length) {
      const index = this.waiters.findIndex((waiter) =>
        this.globalTokens >= 1
        && this.userState(waiter.key, now).tokens >= 1);
      if (index < 0) break;
      const waiter = this.waiters.splice(index, 1)[0];
      clearTimeout(waiter.timer);
      const user = this.userState(waiter.key, now);
      user.tokens = Math.max(0, user.tokens - 1);
      this.globalTokens = Math.max(0, this.globalTokens - 1);
      this.active += 1;
      let released = false;
      waiter.resolve({
        allowed: true,
        queuedMs: Math.max(0, now - waiter.enqueuedAt),
        release: () => {
          if (released) return;
          released = true;
          this.release();
        }
      });
    }
    if (this.waiters.length) {
      this.refillTimer = setTimeout(() => this.pump(),
        Math.max(5, this.retryDelayMs()));
      this.refillTimer.unref?.();
    }
  }

  retryDelayMs() {
    const userDelay = 1000 / this.userRate;
    const globalDelay = 1000 / this.globalRate;
    return Math.max(5, Math.ceil(Math.max(userDelay, globalDelay)));
  }
}

function paymentPriority(pathname) {
  const path = String(pathname || '');
  if (/\/provider\/webhook|\/claim$|\/refund$|\/settle/.test(path)) return 100;
  if (/\/transfer|\/redpacket|\/wallet\/(?:withdraw|recharge)/.test(path)) return 50;
  return 10;
}

const PAYMENT_QUEUE_PREFIXES = Object.freeze([
  '/api/payment',
  '/api/pay',
  '/api/transfer',
  '/api/transfers',
  '/api/redpacket',
  '/api/redpackets',
  '/api/wallet',
  '/api/ledger'
]);

function paymentQueueApplies(method, pathname) {
  if (!['POST', 'PUT', 'PATCH', 'DELETE'].includes(String(method).toUpperCase())) {
    return false;
  }
  const path = String(pathname || '');
  return PAYMENT_QUEUE_PREFIXES.some((prefix) =>
    path === prefix || path.startsWith(prefix + '/'));
}

module.exports = {
  PaymentPeakQueue,
  paymentPriority,
  paymentQueueApplies,
  PAYMENT_QUEUE_PREFIXES
};
