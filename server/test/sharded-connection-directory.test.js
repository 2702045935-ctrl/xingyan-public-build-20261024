'use strict';

const assert = require('assert');
const {
  ShardedConnectionDirectory
} = require('../lib/sharded-connection-directory');

let clock = 1_700_000_000_000;
const directory = new ShardedConnectionDirectory({
  shardCount: 128,
  ttlMs: 10_000,
  maxConnections: 200_000,
  now: () => clock
});

const records = [];
for (let index = 0; index < 100_000; index += 1) {
  records.push(directory.register({
    userId: 'u_' + index,
    gatewayId: 'gateway-' + (index % 1500),
    deviceId: 'device-' + index
  }));
}

const stats = directory.stats();
assert.strictEqual(stats.connections, 100_000);
assert.strictEqual(stats.users, 100_000);
assert.strictEqual(stats.gateways, 1500);
assert.strictEqual(stats.shardCount, 128);
assert.ok(stats.shardConnectionMax > 500);
assert.ok(stats.shardConnectionMax < 1200);

const sample = records[42];
assert.deepStrictEqual(directory.gatewaysForUser(sample.userId), [sample.gatewayId]);
const heartbeat = directory.heartbeat(sample.connectionId, sample.epoch);
assert.ok(heartbeat);
assert.strictEqual(
  directory.unregister(sample.connectionId, sample.epoch),
  false
);
assert.strictEqual(
  directory.unregister(sample.connectionId, heartbeat.epoch),
  true
);

clock += 10_001;
assert.strictEqual(directory.stats().connections, 0);
console.log('sharded-connection-directory: passed');
