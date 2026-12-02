'use strict';

const crypto = require('crypto');

const DEFAULT_REGIONS = ['cn-east', 'cn-south', 'cn-north'];
const DEFAULT_ZONES = ['az-a', 'az-b', 'az-c'];

function integer(value, fallback, minimum = 1) {
  const number = Number(value);
  return Number.isInteger(number) && number >= minimum ? number : fallback;
}

function ratio(value, fallback) {
  const number = Number(value);
  return Number.isFinite(number) && number > 0 && number <= 1
    ? number
    : fallback;
}

function digest(value) {
  return crypto.createHash('sha256')
    .update(JSON.stringify(value))
    .digest('hex');
}

function pickCellsForShard(cells, shard, replicas) {
  const selected = [];
  const usedRegions = new Set();
  const usedZones = new Set();
  for (let offset = 0; offset < cells.length
      && selected.length < replicas; offset += 1) {
    const cell = cells[(shard + offset) % cells.length];
    const zoneKey = cell.region + ':' + cell.zone;
    if (usedRegions.has(cell.region) || usedZones.has(zoneKey)) continue;
    selected.push(cell);
    usedRegions.add(cell.region);
    usedZones.add(zoneKey);
  }
  for (let offset = 0; offset < cells.length
      && selected.length < replicas; offset += 1) {
    const cell = cells[(shard + offset) % cells.length];
    if (selected.some((row) => row.id === cell.id)) continue;
    selected.push(cell);
  }
  return selected;
}

function buildBillionTopologyPlan(input) {
  const source = input && typeof input === 'object' ? input : {};
  const targetDau = integer(source.targetDau, 100_000_000, 1);
  const peakRatio = ratio(source.peakConcurrentRatio, 0.12);
  const onlinePerCell = integer(source.onlinePerCell, 20_000, 1_000);
  const connectionsPerGateway = integer(
    source.connectionsPerGateway,
    60_000,
    1_000
  );
  const headroom = Math.max(
    1,
    Number(source.headroomRatio) || 1.5
  );
  const shardCount = integer(source.shardCount, 128, 8);
  const replicaCount = integer(source.replicaCount, 3, 2);
  const regions = Array.isArray(source.regions) && source.regions.length
    ? source.regions.map(String)
    : DEFAULT_REGIONS.slice();
  const zones = Array.isArray(source.zonesPerRegion) && source.zonesPerRegion.length
    ? source.zonesPerRegion.map(String)
    : DEFAULT_ZONES.slice();
  const failures = [];
  const warnings = [];

  if (replicaCount > Math.min(regions.length, zones.length)) {
    failures.push({
      code: 'replicas-exceed-failure-domains',
      detail: 'replicaCount must not exceed independent regions/zones'
    });
  }
  if (shardCount % regions.length !== 0) {
    warnings.push({
      code: 'shards-not-evenly-regioned',
      detail: 'shard allocation will be imbalanced across regions'
    });
  }
  if (headroom < 1.5) {
    warnings.push({
      code: 'low-headroom',
      detail: 'production planning below 1.5x peak headroom is discouraged'
    });
  }

  const peakOnline = Math.ceil(targetDau * peakRatio);
  const requiredOnline = Math.ceil(peakOnline * headroom);
  const baseCellCount = Math.ceil(requiredOnline / onlinePerCell);
  const cellCount = Math.ceil(baseCellCount / regions.length) * regions.length;
  const gatewayCount = Math.ceil(requiredOnline / connectionsPerGateway);
  const cells = Array.from({ length: cellCount }, (_, index) => {
    const regionIndex = index % regions.length;
    const zoneIndex = Math.floor(index / regions.length) % zones.length;
    const region = regions[regionIndex];
    const zone = zones[zoneIndex];
    return {
      id: 'cell-' + String(index + 1).padStart(5, '0'),
      region,
      zone,
      failureDomain: region + '/' + zone + '/rack-' + (index % 8 + 1),
      targetOnline: onlinePerCell,
      ownerShards: [],
      replicaShards: []
    };
  });
  const gateways = Array.from({ length: gatewayCount }, (_, index) => ({
    id: 'gateway-' + String(index + 1).padStart(5, '0'),
    region: regions[index % regions.length],
    zone: zones[Math.floor(index / regions.length) % zones.length],
    connectionLimit: connectionsPerGateway,
    stateless: true
  }));
  for (let shard = 0; shard < shardCount; shard += 1) {
    const replicas = pickCellsForShard(cells, shard, replicaCount);
    replicas.forEach((cell, replicaIndex) => {
      cell.replicaShards.push(shard);
      if (replicaIndex === 0) cell.ownerShards.push(shard);
    });
  }

  const regionSummary = regions.map((region) => {
    const regionCells = cells.filter((cell) => cell.region === region);
    const regionGateways = gateways.filter((gateway) => gateway.region === region);
    return {
      region,
      zones: zones.slice(),
      cells: regionCells.length,
      gateways: regionGateways.length,
      onlineCapacity: regionCells.length * onlinePerCell,
      ownerShards: new Set(regionCells.flatMap((cell) => cell.ownerShards)).size
    };
  });
  const regionMinimum = Math.min(...regionSummary.map((row) => row.onlineCapacity));
  const regionMaximum = Math.max(...regionSummary.map((row) => row.onlineCapacity));
  const oneRegionLossCapacity = regionMinimum * (regions.length - 1);
  if (oneRegionLossCapacity < peakOnline) {
    failures.push({
      code: 'single-region-loss-undercapacity',
      detail: 'remaining regions cannot absorb peak concurrency'
    });
  }
  const replicasValid = Array.from({ length: shardCount }, (_, shard) => {
    const holders = cells.filter((cell) => cell.replicaShards.includes(shard));
    return holders.length === replicaCount
      && new Set(holders.map((cell) => cell.region)).size === replicaCount;
  }).every(Boolean);
  if (!replicasValid) {
    failures.push({
      code: 'shard-replica-topology',
      detail: 'every shard requires replicas in independent regions'
    });
  }

  const plan = {
    version: 1,
    targetDau,
    assumptions: {
      peakConcurrentRatio: peakRatio,
      onlinePerCell,
      connectionsPerGateway,
      headroomRatio: headroom,
      shardCount,
      replicaCount
    },
    capacity: {
      peakOnline,
      requiredOnline,
      provisionedOnline: cellCount * onlinePerCell,
      connectionCapacity: gatewayCount * connectionsPerGateway,
      regionCapacitySpread: regionMaximum - regionMinimum,
      oneRegionLossCapacity
    },
    regions: regionSummary,
    gateways,
    cells,
    sharedServices: [
      'user-directory',
      'chat-owner-directory',
      'presence-directory',
      'message-sequencer',
      'message-log',
      'social-graph',
      'moment-fanout',
      'media-object-storage',
      'media-cdn',
      'payment-ledger'
    ],
    isolation: {
      payment: 'separate-strong-consistency-domain',
      media: 'direct-to-object-storage',
      moments: 'hybrid-fanout',
      presence: 'cell-local',
      messageOrdering: 'per-chat-sequence',
      crossRegionSynchronousCalls: 'forbidden'
    },
    ok: failures.length === 0,
    failures,
    warnings
  };
  plan.fingerprint = digest({
    targetDau: plan.targetDau,
    assumptions: plan.assumptions,
    capacity: plan.capacity,
    regions: plan.regions,
    cells: plan.cells,
    gateways: plan.gateways
  });
  return plan;
}

module.exports = {
  buildBillionTopologyPlan
};
