'use strict';

const crypto = require('crypto');

function positivePort(value, name) {
  const port = Number(value);
  if (!Number.isInteger(port) || port <= 0 || port > 65535) {
    throw new Error(name + ' must be a valid TCP port');
  }
  return port;
}

function nonNegativeInteger(value, name) {
  const number = Number(value);
  if (!Number.isSafeInteger(number) || number < 0) {
    throw new Error(name + ' must be a non-negative integer');
  }
  return number;
}

function normalizeOwnedShards(value) {
  if (value == null || value === '') return [];
  const rows = Array.isArray(value)
    ? value
    : String(value).split(',');
  return Array.from(new Set(rows.map(Number)))
    .filter((shard) => Number.isInteger(shard) && shard >= 0)
    .sort((left, right) => left - right);
}

function normalizeMember(value) {
  const row = value && typeof value === 'object' ? value : {};
  const cellId = String(row.cellId || '').trim();
  if (!cellId) throw new Error('cluster member cellId is required');
  const shardId = nonNegativeInteger(row.shardId, 'cluster member shardId');
  const instanceId = String(row.instanceId || '').trim();
  if (!instanceId) throw new Error('cluster member instanceId is required');
  const host = String(row.host || '127.0.0.1').trim();
  if (!host) throw new Error('cluster member host is required');
  const relayPort = positivePort(row.relayPort, 'cluster member relayPort');
  const runtimeBasePort = positivePort(
    row.runtimeBasePort == null ? relayPort : row.runtimeBasePort,
    'cluster member runtimeBasePort'
  );
  const epoch = nonNegativeInteger(
    row.epoch == null ? 0 : row.epoch,
    'cluster member epoch'
  );
  const role = String(row.role || 'relay').trim() || 'relay';
  const capacity = Math.max(0, Number(row.capacity) || 0);
  const registeredAt = Math.max(0, Number(row.registeredAt) || 0);
  const leaseExpiresAt = Math.max(0, Number(row.leaseExpiresAt) || 0);
  return {
    cellId,
    shardId,
    instanceId,
    host,
    relayPort,
    runtimeBasePort,
    epoch,
    role,
    capacity,
    ownedShards: normalizeOwnedShards(row.ownedShards),
    registeredAt,
    leaseExpiresAt
  };
}

function slotKey(member) {
  const row = normalizeMember(member);
  return row.cellId + ':' + row.shardId;
}

function targetKey(member) {
  const row = normalizeMember(member);
  return row.cellId + ':' + row.shardId + ':' + row.instanceId;
}

function encodePath(value) {
  return String(value || '').split('/').filter(Boolean)
    .map((part) => encodeURIComponent(part)).join('/');
}

function parseStoredMember(raw) {
  try {
    return normalizeMember(JSON.parse(String(raw || '')));
  } catch (_) {
    return null;
  }
}

class MemoryCellRegistry {
  constructor(options = {}) {
    this.now = typeof options.now === 'function' ? options.now : Date.now;
    this.rows = new Map();
    this.epochs = new Map();
  }

  sweep() {
    const now = this.now();
    for (const [key, row] of this.rows) {
      if (row.leaseExpiresAt <= now) this.rows.delete(key);
    }
  }

  nextEpoch(slot) {
    const next = Number(this.epochs.get(slot) || 0) + 1;
    this.epochs.set(slot, next);
    return next;
  }

  async register(input, ttlMs) {
    this.sweep();
    const key = slotKey(input);
    if (this.rows.has(key)) {
      throw new Error('cluster member slot is held by '
        + this.rows.get(key).instanceId);
    }
    const now = this.now();
    const member = normalizeMember(Object.assign({}, input, {
      epoch: this.nextEpoch(key),
      registeredAt: now,
      leaseExpiresAt: now + Math.max(1000, Number(ttlMs) || 15000)
    }));
    this.rows.set(key, member);
    return Object.assign({}, member);
  }

  async heartbeat(input, ttlMs) {
    this.sweep();
    const current = this.rows.get(slotKey(input));
    if (!current
        || current.instanceId !== String(input && input.instanceId || '')
        || current.epoch !== Number(input && input.epoch)) {
      throw new Error('cluster member lease is not current');
    }
    const next = Object.assign({}, current, {
      leaseExpiresAt: this.now() + Math.max(1000, Number(ttlMs) || 15000)
    });
    this.rows.set(slotKey(next), next);
    return Object.assign({}, next);
  }

  async unregister(input) {
    this.sweep();
    const key = slotKey(input);
    const current = this.rows.get(key);
    if (!current) return false;
    if (current.instanceId !== String(input && input.instanceId || '')
        || current.epoch !== Number(input && input.epoch)) {
      return false;
    }
    this.rows.delete(key);
    return true;
  }

  async list() {
    this.sweep();
    return Array.from(this.rows.values())
      .map((row) => Object.assign({}, row))
      .sort(compareMembers);
  }
}

function compareMembers(left, right) {
  return left.cellId.localeCompare(right.cellId)
    || left.shardId - right.shardId
    || left.instanceId.localeCompare(right.instanceId);
}

class EtcdCellRegistry {
  constructor(options = {}) {
    this.baseUrl = String(options.baseUrl || 'http://127.0.0.1:2379')
      .replace(/\/+$/, '');
    this.prefix = '/' + encodePath(
      options.prefix || '/xingyan/cells/members'
    );
    this.fetchImpl = options.fetchImpl || fetch;
    this.requestImpl = options.requestImpl || null;
  }

  memberKey(member) {
    const row = normalizeMember(member);
    return this.prefix + '/'
      + encodeURIComponent(row.cellId) + '/'
      + encodeURIComponent(String(row.shardId));
  }

  epochKey(member) {
    const row = normalizeMember(member);
    return this.prefix + '/epochs/'
      + encodeURIComponent(row.cellId) + '/'
      + encodeURIComponent(String(row.shardId));
  }

  async request(method, path, query, body) {
    const url = new URL(this.baseUrl + path);
    if (query) {
      for (const [key, value] of Object.entries(query)) {
        if (value != null) url.searchParams.set(key, String(value));
      }
    }
    if (this.requestImpl) {
      return this.requestImpl(method, url.toString(), body || '');
    }
    const response = await this.fetchImpl(url.toString(), {
      method,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        Accept: 'application/json'
      },
      body: body || undefined,
      signal: AbortSignal.timeout(2500)
    });
    const text = await response.text();
    let parsed = null;
    try { parsed = text ? JSON.parse(text) : null; } catch (_) { parsed = null; }
    return { status: response.status, body: parsed };
  }

  async read(member) {
    const result = await this.request('GET', this.memberKey(member));
    if (result.status === 404) return null;
    if (result.status !== 200 || !result.body || !result.body.node) {
      throw new Error('etcd cell registry read failed: ' + result.status);
    }
    const node = result.body.node;
    const parsed = parseStoredMember(node.value);
    if (!parsed) throw new Error('etcd cell registry value is invalid');
    return {
      raw: String(node.value || ''),
      member: parsed,
      ttlSeconds: Math.max(0, Number(node.ttl) || 0)
    };
  }

  async readEpoch(member) {
    const result = await this.request('GET', this.epochKey(member));
    if (result.status === 404) return 0;
    if (result.status !== 200 || !result.body || !result.body.node) {
      throw new Error('etcd cell registry epoch read failed: ' + result.status);
    }
    const epoch = Number(result.body.node.value);
    if (!Number.isSafeInteger(epoch) || epoch < 0) {
      throw new Error('etcd cell registry epoch is invalid');
    }
    return epoch;
  }

  async bumpEpoch(member) {
    for (let attempt = 0; attempt < 8; attempt += 1) {
      const current = await this.readEpoch(member);
      const next = current + 1;
      const result = await this.request(
        'PUT',
        this.epochKey(member),
        current > 0 ? { prevValue: String(current) } : { prevExist: 'false' },
        'value=' + encodeURIComponent(String(next))
      );
      if (result.status === 200 || result.status === 201) return next;
      if (result.status !== 409 && result.status !== 412) {
        throw new Error('etcd cell registry epoch bump failed: ' + result.status);
      }
    }
    throw new Error('etcd cell registry epoch contention');
  }

  async register(input, ttlMs) {
    const current = await this.read(input);
    if (current && current.ttlSeconds > 0) {
      throw new Error('cluster member slot is held by '
        + current.member.instanceId);
    }
    const now = Date.now();
    const epoch = await this.bumpEpoch(input);
    const member = normalizeMember(Object.assign({}, input, {
      epoch,
      registeredAt: now,
      leaseExpiresAt: now + Math.max(1000, Number(ttlMs) || 15000)
    }));
    const ttl = Math.max(2, Math.ceil(Math.max(1000, Number(ttlMs) || 15000) / 1000));
    const result = await this.request(
      'PUT',
      this.memberKey(member),
      current
        ? { prevValue: current.raw, ttl }
        : { prevExist: 'false', ttl },
      'value=' + encodeURIComponent(JSON.stringify(member))
    );
    if (result.status !== 200 && result.status !== 201) {
      if (result.status === 409 || result.status === 412) {
        throw new Error('cluster member slot changed during registration');
      }
      throw new Error('etcd cell registry register failed: ' + result.status);
    }
    return member;
  }

  async heartbeat(input, ttlMs) {
    const current = await this.read(input);
    if (!current
        || current.ttlSeconds <= 0
        || current.member.instanceId !== String(input && input.instanceId || '')
        || current.member.epoch !== Number(input && input.epoch)) {
      throw new Error('cluster member lease is not current');
    }
    const now = Date.now();
    const next = Object.assign({}, current.member, {
      leaseExpiresAt: now + Math.max(1000, Number(ttlMs) || 15000)
    });
    const ttl = Math.max(2, Math.ceil(Math.max(1000, Number(ttlMs) || 15000) / 1000));
    const result = await this.request(
      'PUT',
      this.memberKey(next),
      { prevValue: current.raw, ttl },
      'value=' + encodeURIComponent(JSON.stringify(next))
    );
    if (result.status !== 200) {
      throw new Error('etcd cell registry heartbeat failed: ' + result.status);
    }
    return next;
  }

  async unregister(input) {
    const current = await this.read(input);
    if (!current
        || current.member.instanceId !== String(input && input.instanceId || '')
        || current.member.epoch !== Number(input && input.epoch)) {
      return false;
    }
    const result = await this.request(
      'DELETE',
      this.memberKey(input),
      { prevValue: current.raw }
    );
    if (result.status === 200 || result.status === 404) return true;
    if (result.status === 412) return false;
    throw new Error('etcd cell registry unregister failed: ' + result.status);
  }

  flattenNodes(node, out) {
    if (!node || typeof node !== 'object') return out;
    if (Array.isArray(node.nodes)) {
      node.nodes.forEach((child) => this.flattenNodes(child, out));
      return out;
    }
    if (node.key && this.isMemberKey(node.key) && node.value) {
      const parsed = parseStoredMember(node.value);
      if (parsed) out.push(parsed);
    }
    return out;
  }

  isMemberKey(key) {
    const text = decodeURIComponent(String(key || ''));
    return text.startsWith(this.prefix + '/')
      && text.split('/').indexOf('epochs') < 0;
  }

  async list() {
    const result = await this.request(
      'GET',
      this.prefix,
      { recursive: 'true' }
    );
    if (result.status === 404) return [];
    if (result.status !== 200 || !result.body || !result.body.node) {
      throw new Error('etcd cell registry list failed: ' + result.status);
    }
    return this.flattenNodes(result.body.node, []).sort(compareMembers);
  }
}

class ClusterCellDirectory {
  constructor(options = {}) {
    this.provider = options.provider;
    if (!this.provider
        || typeof this.provider.register !== 'function'
        || typeof this.provider.heartbeat !== 'function'
        || typeof this.provider.unregister !== 'function'
        || typeof this.provider.list !== 'function') {
      throw new Error('cluster registry provider contract is invalid');
    }
    this.local = normalizeMember(options.local);
    if (this.local.epoch !== 0) {
      throw new Error('local cluster member epoch must start at zero');
    }
    this.ttlMs = Math.max(3000, Number(options.ttlMs) || 15000);
    this.refreshMs = Math.max(500, Number(options.refreshMs) || 2000);
    this.heartbeatMs = Math.max(
      500,
      Number(options.heartbeatMs) || Math.floor(this.ttlMs / 3)
    );
    if (this.heartbeatMs >= this.ttlMs) {
      throw new Error('cluster heartbeat interval must be shorter than the lease');
    }
    this.onMembership = typeof options.onMembership === 'function'
      ? options.onMembership
      : () => {};
    this.onError = typeof options.onError === 'function'
      ? options.onError
      : () => {};
    this.members = new Map();
    this.active = false;
    this.registered = false;
    this.lastError = '';
    this.lastRefreshAt = 0;
    this.refreshTimer = null;
    this.heartbeatTimer = null;
    this.refreshInFlight = null;
    this.heartbeatInFlight = null;
  }

  async start() {
    if (this.active) return this.status();
    this.active = true;
    try {
      const registered = await this.provider.register(this.local, this.ttlMs);
      this.local = normalizeMember(registered);
      this.registered = true;
    } catch (error) {
      this.registered = false;
      this.recordError(error);
    }
    if (this.registered) {
      try {
        await this.refresh();
      } catch (error) {
        this.recordError(error);
      }
    }
    this.heartbeatTimer = setInterval(() => {
      this.heartbeatOnce().catch((error) => this.recordError(error));
    }, this.heartbeatMs);
    this.refreshTimer = setInterval(() => {
      this.refresh().catch((error) => this.recordError(error));
    }, this.refreshMs);
    if (this.heartbeatTimer.unref) this.heartbeatTimer.unref();
    if (this.refreshTimer.unref) this.refreshTimer.unref();
    return this.status();
  }

  recordError(error) {
    this.lastError = String(error && error.message || error);
    try { this.onError(error); } catch (_) { /* best effort */ }
  }

  async heartbeatOnce() {
    if (!this.active) return this.status();
    if (this.heartbeatInFlight) return this.heartbeatInFlight;
    this.heartbeatInFlight = (async () => {
      try {
        this.local = normalizeMember(
          await this.provider.heartbeat(this.local, this.ttlMs)
        );
        this.registered = true;
        this.lastError = '';
      } catch (error) {
        this.registered = false;
        this.recordError(error);
        if (!this.active) throw error;
        try {
          this.local = normalizeMember(
            await this.provider.register(this.local, this.ttlMs)
          );
          this.registered = true;
        } catch (registerError) {
          this.registered = false;
          this.recordError(registerError);
          throw registerError;
        }
        try {
          await this.refresh();
        } catch (refreshError) {
          this.recordError(refreshError);
        }
      }
    })().finally(() => {
      this.heartbeatInFlight = null;
    });
    return this.heartbeatInFlight;
  }

  async refresh() {
    if (this.refreshInFlight) return this.refreshInFlight;
    this.refreshInFlight = (async () => {
      const rows = await this.provider.list();
      const next = new Map();
      const currentBySlot = new Map(
        Array.from(this.members.values()).map((row) => [slotKey(row), row])
      );
      rows.map(normalizeMember).forEach((row) => {
        const slot = slotKey(row);
        const current = currentBySlot.get(slot) || next.get(slot);
        if (current && row.epoch < current.epoch) return;
        if (current
            && row.epoch === current.epoch
            && row.instanceId !== current.instanceId) return;
        next.set(slot, row);
      });
      if (this.active && this.registered && this.local.epoch > 0) {
        const slot = slotKey(this.local);
        const current = next.get(slot);
        if (!current || this.local.epoch > current.epoch) {
          next.set(slot, this.local);
        }
      }
      const before = this.membershipSignature(this.members);
      this.members = new Map(
        Array.from(next.values()).map((row) => [targetKey(row), row])
      );
      this.lastRefreshAt = Date.now();
      const after = this.membershipSignature(this.members);
      if (before !== after) {
        try {
          this.onMembership(this.targets(), { before, after });
        } catch (error) {
          this.recordError(error);
        }
      }
      return this.status();
    })().finally(() => {
      this.refreshInFlight = null;
    });
    return this.refreshInFlight;
  }

  membershipSignature(members) {
    return Array.from(members.values())
      .sort(compareMembers)
      .map((row) => [row.cellId, row.shardId, row.instanceId, row.host,
        row.relayPort, row.epoch].join(':'))
      .join('|');
  }

  targets() {
    return Array.from(this.members.values())
      .map((row) => Object.assign({}, row))
      .sort(compareMembers);
  }

  ports() {
    return Array.from(new Set(this.targets().map((row) => row.relayPort)))
      .sort((left, right) => left - right);
  }

  targetForPort(port) {
    const wanted = Number(port);
    return this.targets().find((row) => row.relayPort === wanted) || null;
  }

  targetForInstance(instanceId) {
    const wanted = String(instanceId || '');
    return this.targets().find((row) => row.instanceId === wanted) || null;
  }

  ownerTargetForShard(shardId) {
    const wanted = Number(shardId);
    return this.targets().find((row) =>
      row.ownedShards.includes(wanted)) || null;
  }

  async stop() {
    if (this.heartbeatTimer) clearInterval(this.heartbeatTimer);
    if (this.refreshTimer) clearInterval(this.refreshTimer);
    this.heartbeatTimer = null;
    this.refreshTimer = null;
    this.active = false;
    this.registered = false;
    try {
      await this.provider.unregister(this.local);
    } catch (error) {
      this.recordError(error);
    }
    this.members.clear();
    return this.status();
  }

  status() {
    return {
      ok: this.active && this.registered && !!this.local.epoch,
      active: this.active,
      registered: this.registered,
      instanceId: this.local.instanceId,
      cellId: this.local.cellId,
      shardId: this.local.shardId,
      epoch: this.local.epoch,
      memberCount: this.members.size,
      ports: this.ports(),
      lastRefreshAt: this.lastRefreshAt,
      lastError: this.lastError
    };
  }
}

module.exports = {
  ClusterCellDirectory,
  EtcdCellRegistry,
  MemoryCellRegistry,
  normalizeMember,
  slotKey,
  targetKey
};
