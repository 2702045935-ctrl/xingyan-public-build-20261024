'use strict';

const assert = require('assert');
const { buildBillionTopologyPlan } = require('../lib/billion-topology-plan');

const million = buildBillionTopologyPlan({
  targetDau: 1_000_000,
  peakConcurrentRatio: 0.1,
  onlinePerCell: 20_000,
  connectionsPerGateway: 60_000,
  headroomRatio: 1.5,
  shardCount: 64,
  replicaCount: 3
});
assert.strictEqual(million.ok, true, JSON.stringify(million.failures));
assert.strictEqual(million.capacity.peakOnline, 100_000);
assert.strictEqual(million.capacity.requiredOnline, 150_000);
assert.strictEqual(million.cells.length, 9);
assert.strictEqual(million.gateways.length, 3);

const hundredMillion = buildBillionTopologyPlan({
  targetDau: 100_000_000,
  peakConcurrentRatio: 0.12,
  onlinePerCell: 20_000,
  connectionsPerGateway: 60_000,
  headroomRatio: 1.5,
  shardCount: 128,
  replicaCount: 3
});
assert.strictEqual(hundredMillion.ok, true, JSON.stringify(hundredMillion.failures));
assert.strictEqual(hundredMillion.capacity.peakOnline, 12_000_000);
assert.strictEqual(hundredMillion.capacity.requiredOnline, 18_000_000);
assert.strictEqual(hundredMillion.cells.length, 900);
assert.strictEqual(hundredMillion.gateways.length, 300);
assert.strictEqual(hundredMillion.regions.length, 3);
assert.ok(hundredMillion.capacity.oneRegionLossCapacity >= 12_000_000);
for (let shard = 0; shard < 128; shard += 1) {
  const holders = hundredMillion.cells.filter((cell) =>
    cell.replicaShards.includes(shard));
  assert.strictEqual(holders.length, 3);
  assert.strictEqual(new Set(holders.map((cell) => cell.region)).size, 3);
}

const rejected = buildBillionTopologyPlan({
  targetDau: 100_000_000,
  regions: ['only'],
  replicaCount: 3
});
assert.strictEqual(rejected.ok, false);
assert.ok(rejected.failures.some((row) =>
  row.code === 'replicas-exceed-failure-domains'));

console.log('billion-topology-plan: passed');
