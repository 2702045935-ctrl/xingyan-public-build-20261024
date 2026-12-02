'use strict';

const { buildBillionTopologyPlan } = require('../lib/billion-topology-plan');

function arg(name, fallback) {
  const prefix = '--' + name + '=';
  const row = process.argv.slice(2).find((value) => value.startsWith(prefix));
  return row ? row.slice(prefix.length) : fallback;
}

const plan = buildBillionTopologyPlan({
  targetDau: Number(arg('dau', '100000000')),
  peakConcurrentRatio: Number(arg('peak-ratio', '0.12')),
  onlinePerCell: Number(arg('online-per-cell', '20000')),
  connectionsPerGateway: Number(arg('connections-per-gateway', '60000')),
  headroomRatio: Number(arg('headroom', '1.5')),
  shardCount: Number(arg('shards', '128')),
  replicaCount: Number(arg('replicas', '3'))
});
process.stdout.write(JSON.stringify(plan, null, 2) + '\n');
if (!plan.ok) process.exitCode = 2;
