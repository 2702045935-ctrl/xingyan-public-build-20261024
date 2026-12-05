'use strict';

const assert = require('assert');
const {
  buildBillionTopologyPlan,
  buildElasticScaleDecision
} = require('../lib/billion-topology-plan');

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

const fiftyThousand = buildBillionTopologyPlan({
  targetDau: 50_000,
  peakConcurrentRatio: 0.12,
  onlinePerCell: 20_000,
  connectionsPerGateway: 3_200,
  headroomRatio: 1.5,
  shardCount: 9,
  replicaCount: 3
});
assert.strictEqual(
  fiftyThousand.ok,
  true,
  JSON.stringify(fiftyThousand.failures)
);
assert.strictEqual(fiftyThousand.capacity.peakOnline, 6_000);
assert.strictEqual(fiftyThousand.capacity.requiredOnline, 9_000);
assert.strictEqual(fiftyThousand.gateways.length, 3);
assert.strictEqual(fiftyThousand.cells.length, 3);
assert.ok(fiftyThousand.capacity.oneRegionLossGatewayCapacity
  >= fiftyThousand.capacity.peakOnline);
assert.ok(fiftyThousand.capacity.oneRegionLossCapacity
  >= fiftyThousand.capacity.peakOnline);

const fiftyThousandWithoutGatewayFailover = buildBillionTopologyPlan({
  targetDau: 50_000,
  peakConcurrentRatio: 0.12,
  onlinePerCell: 20_000,
  connectionsPerGateway: 60_000,
  headroomRatio: 1.5,
  shardCount: 9,
  replicaCount: 3
});
assert.strictEqual(fiftyThousandWithoutGatewayFailover.ok, false);
assert.ok(fiftyThousandWithoutGatewayFailover.failures.some((row) =>
  row.code === 'single-region-loss-gateway-undercapacity'));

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
assert.strictEqual(
  hundredMillion.capacity.oneRegionLossGatewayCapacity,
  12_000_000
);
for (let shard = 0; shard < 128; shard += 1) {
  const holders = hundredMillion.cells.filter((cell) =>
    cell.replicaShards.includes(shard));
  assert.strictEqual(holders.length, 3);
  assert.strictEqual(new Set(holders.map((cell) => cell.region)).size, 3);
}

const hundredMillionConnections = buildBillionTopologyPlan({
  targetConcurrentConnections: 100_000_000,
  onlinePerCell: 250_000,
  connectionsPerGateway: 100_000,
  headroomRatio: 1.5,
  shardCount: 128,
  replicaCount: 3
});
assert.strictEqual(
  hundredMillionConnections.ok,
  true,
  JSON.stringify(hundredMillionConnections.failures)
);
assert.strictEqual(
  hundredMillionConnections.capacity.peakOnline,
  100_000_000
);
assert.strictEqual(
  hundredMillionConnections.capacity.requiredOnline,
  150_000_000
);
assert.strictEqual(hundredMillionConnections.cells.length, 600);
assert.strictEqual(hundredMillionConnections.gateways.length, 1500);
assert.strictEqual(
  hundredMillionConnections.capacity.oneRegionLossCapacity,
  100_000_000
);
assert.strictEqual(
  hundredMillionConnections.capacity.oneRegionLossGatewayCapacity,
  100_000_000
);

const rejected = buildBillionTopologyPlan({
  targetDau: 100_000_000,
  regions: ['only'],
  replicaCount: 3
});
assert.strictEqual(rejected.ok, false);
assert.ok(rejected.failures.some((row) =>
  row.code === 'replicas-exceed-failure-domains'));

const baseline = buildElasticScaleDecision(hundredMillion, {
  online: 10_000_000
});
assert.strictEqual(baseline.action, 'none');
assert.strictEqual(baseline.targetCells, 900);

const surge = buildElasticScaleDecision(hundredMillion, {
  online: 20_000_000,
  currentCells: 900,
  currentGateways: 300,
  p99Ms: 900,
  memoryUsedRatio: 0.70
});
assert.strictEqual(surge.action, 'scale-out');
assert.ok(surge.targetCells > 900);
assert.strictEqual(surge.targetCells % 3, 0);
assert.ok(surge.addCells > 0);

const latency = buildElasticScaleDecision(hundredMillion, {
  online: 13_000_000,
  currentCells: 900,
  currentGateways: 300,
  p99Ms: 1200,
  memoryUsedRatio: 0.60
});
assert.strictEqual(latency.action, 'scale-out');
assert.strictEqual(latency.reason, 'latency-headroom');

console.log('billion-topology-plan: passed');
