'use strict';

class CallSessionDirectory {
  constructor(options) {
    const opts = options || {};
    this.ttlMs = Math.max(5000, Number(opts.ttlMs) || 45000);
    this.now = typeof opts.now === 'function' ? opts.now : Date.now;
    this.byUser = new Map();
  }

  prune() {
    const nowValue = this.now();
    this.byUser.forEach((sessions, userId) => {
      sessions.forEach((row, connectionId) => {
        if (row.expiresAt <= nowValue) sessions.delete(connectionId);
      });
      if (!sessions.size) this.byUser.delete(userId);
    });
  }

  update(input) {
    const row = input || {};
    const userId = String(row.userId || '');
    const connectionId = String(row.connectionId || '');
    const action = String(row.action || '');
    if (!userId || !connectionId) return false;
    this.prune();
    if (action === 'unregister') {
      const sessions = this.byUser.get(userId);
      if (!sessions) return false;
      sessions.delete(connectionId);
      if (!sessions.size) this.byUser.delete(userId);
      return true;
    }
    if (action !== 'register' && action !== 'heartbeat') return false;
    if (!this.byUser.has(userId)) this.byUser.set(userId, new Map());
    this.byUser.get(userId).set(connectionId, {
      userId,
      connectionId,
      deviceId: String(row.deviceId || ''),
      port: Number(row.port) || 0,
      expiresAt: this.now() + this.ttlMs
    });
    return true;
  }

  sessions(userId) {
    this.prune();
    return Array.from((this.byUser.get(String(userId || '')) || new Map()).values());
  }

  ports(userId) {
    return Array.from(new Set(this.sessions(userId)
      .map((row) => Number(row.port))
      .filter((port) => port > 0)));
  }

  stats() {
    this.prune();
    let sessions = 0;
    this.byUser.forEach((rows) => { sessions += rows.size; });
    return { users: this.byUser.size, sessions, ttlMs: this.ttlMs };
  }
}

module.exports = { CallSessionDirectory };
