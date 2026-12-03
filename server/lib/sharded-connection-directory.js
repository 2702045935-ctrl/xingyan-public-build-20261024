'use strict';

const crypto = require('crypto');
const { LocalConnectionDirectory } = require('./connection-directory');

function shardHash(value) {
  const digest = crypto.createHash('sha256').update(String(value)).digest();
  return digest.readUInt32BE(0);
}

class ShardedConnectionDirectory {
  constructor(options = {}) {
    this.shardCount = Math.max(
      1,
      Math.min(4096, Number(options.shardCount) || 128)
    );
    this.ttlMs = Math.max(1000, Number(options.ttlMs) || 45000);
    this.maxConnections = Math.max(
      1,
      Number(options.maxConnections) || 1_000_000
    );
    const perShard = Math.max(
      1,
      Math.ceil(this.maxConnections / this.shardCount)
    );
    const factory = typeof options.shardFactory === 'function'
      ? options.shardFactory
      : (index) => new LocalConnectionDirectory({
          ttlMs: this.ttlMs,
          maxConnections: perShard,
          now: options.now
        });
    this.shards = Array.from({ length: this.shardCount }, (_, index) =>
      factory(index));
    this.connectionShards = new Map();
    if (this.shards.some((shard) => !shard
        || typeof shard.register !== 'function'
        || typeof shard.heartbeat !== 'function'
        || typeof shard.unregister !== 'function')) {
      throw new Error('connection directory shard contract is invalid');
    }
  }

  shardIndex(key) {
    return shardHash(key) % this.shardCount;
  }

  shardFor(key) {
    return this.shards[this.shardIndex(key)];
  }

  register(record) {
    const index = this.shardIndex(record && record.userId);
    const input = Object.assign({}, record || {});
    if (!input.connectionId) {
      input.connectionId = 'c' + index + '_'
        + crypto.randomBytes(16).toString('hex');
    }
    const saved = this.shards[index].register(input);
    this.connectionShards.set(saved.connectionId, index);
    return saved;
  }

  heartbeat(connectionId, expectedEpoch) {
    const record = this.get(connectionId);
    if (!record) return null;
    return this.shardFor(record.userId).heartbeat(connectionId, expectedEpoch);
  }

  unregister(connectionId, expectedEpoch) {
    const record = this.get(connectionId);
    if (!record) return false;
    const removed = this.shardFor(record.userId).unregister(
      connectionId,
      expectedEpoch
    );
    if (removed) this.connectionShards.delete(connectionId);
    return removed;
  }

  get(connectionId) {
    const index = this.connectionShards.get(String(connectionId || ''));
    if (index != null) {
      const record = this.shards[index].get(connectionId);
      if (record) return record;
      this.connectionShards.delete(String(connectionId || ''));
      return null;
    }
    for (let shardIndex = 0; shardIndex < this.shards.length; shardIndex += 1) {
      const record = this.shards[shardIndex].get(connectionId);
      if (!record) continue;
      this.connectionShards.set(record.connectionId, shardIndex);
      return record;
    }
    return null;
  }

  byUserId(userId) {
    return this.shardFor(userId).byUserId(userId);
  }

  gatewaysForUser(userId) {
    return this.shardFor(userId).gatewaysForUser(userId);
  }

  gatewayConnections(gatewayId) {
    return this.shards.flatMap((shard) => shard.gatewayConnections(gatewayId));
  }

  sweepExpired() {
    return this.shards.reduce((sum, shard) => sum + shard.sweepExpired(), 0);
  }

  isCurrent(connectionId, expectedEpoch) {
    const record = this.get(connectionId);
    if (!record) return false;
    return this.shardFor(record.userId).isCurrent(
      connectionId,
      expectedEpoch
    );
  }

  stats() {
    const rows = this.shards.map((shard) => shard.stats());
    return {
      connections: rows.reduce((sum, row) => sum + row.connections, 0),
      users: rows.reduce((sum, row) => sum + row.users, 0),
      gateways: new Set(this.shards.flatMap((shard) =>
        typeof shard.gatewayIds === 'function' ? shard.gatewayIds() : [])).size,
      ttlMs: this.ttlMs,
      maxConnections: this.maxConnections,
      shardCount: this.shardCount,
      shardConnectionMax: Math.max(0, ...rows.map((row) => row.connections))
    };
  }
}

module.exports = {
  ShardedConnectionDirectory,
  shardHash
};
