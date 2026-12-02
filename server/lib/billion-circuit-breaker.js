'use strict';

const RANK = { normal: 0, guarded: 1, open: 2 };
const DOWNGRADE = { open: 'guarded', guarded: 'normal' };

const DEFAULT_THRESHOLDS = Object.freeze({
  cellMemory: 0.88,
  cellLagP99Ms: 600,
  cellP99Ms: 900,
  cellConnectionUtilization: 0.85,
  cellQueueLagMs: 1000,
  cellErrorRate: 0.02,
  pressuredCellRatio: 0.05,
  openCellRatio: 0.20,
  gatewayRejectRate: 0.03,
  gatewayHandshakeP99Ms: 1200,
  shardReplicaLagMs: 3000,
  shardAppendP99Ms: 1200,
  shardLeaderUnavailableRatio: 0.01,
  dependencyP99Ms: 1500,
  dependencyErrorRate: 0.03,
  globalP99Ms: 900,
  openGlobalP99Ms: 1800
});

const TIMING = Object.freeze({
  enterGuardedSamples: 3,
  enterOpenSamples: 2,
  recoverSamples: 8,
  minimumOpenMs: 15_000
});

const ALWAYS_ALLOWED_PREFIXES = [
  '/api/health',
  '/api/version',
  '/api/payment',
  '/api/ledger'
];

const OPEN_BLOCKED_PREFIXES = [
  '/api/moments',
  '/api/search',
  '/api/upload',
  '/api/media',
  '/api/ai',
  '/api/games',
  '/api/music',
  '/api/mall'
];

function number(value) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : 0;
}

function ratio(rows, predicate) {
  return rows.length ? rows.filter(predicate).length / rows.length : 0;
}

function percentile(values, fraction) {
  if (!values.length) return 0;
  const sorted = values.slice().sort((a, b) => a - b);
  const index = Math.min(
    sorted.length - 1,
    Math.max(0, Math.ceil(sorted.length * fraction) - 1)
  );
  return sorted[index];
}

function aggregateMetrics(metricsInput, thresholdsInput) {
  const thresholds = Object.assign({}, DEFAULT_THRESHOLDS, thresholdsInput || {});
  const metrics = metricsInput && typeof metricsInput === 'object'
    ? metricsInput
    : {};
  const cells = Array.isArray(metrics.cells) ? metrics.cells : [];
  const gateways = Array.isArray(metrics.gateways) ? metrics.gateways : [];
  const shards = Array.isArray(metrics.shards) ? metrics.shards : [];
  const dependencies = Array.isArray(metrics.dependencies)
    ? metrics.dependencies
    : [];

  const cellRows = cells.map((cell) => {
    const signals = [];
    if (cell.ok === false) signals.push('unhealthy');
    if (number(cell.memoryUsedRatio) >= thresholds.cellMemory) {
      signals.push('memory');
    }
    if (number(cell.eventLoopLagP99Ms) >= thresholds.cellLagP99Ms) {
      signals.push('event-loop');
    }
    if (number(cell.p99Ms) >= thresholds.cellP99Ms) signals.push('p99');
    if (number(cell.connectionUtilization)
        >= thresholds.cellConnectionUtilization) {
      signals.push('connections');
    }
    if (number(cell.queueLagMs) >= thresholds.cellQueueLagMs) {
      signals.push('queue');
    }
    if (number(cell.errorRate) >= thresholds.cellErrorRate) {
      signals.push('errors');
    }
    return {
      id: String(cell.id || ''),
      region: String(cell.region || ''),
      signals,
      pressured: signals.length >= 2,
      open: cell.ok === false || signals.length >= 4
    };
  });
  const gatewayRows = gateways.map((gateway) => {
    const limit = Math.max(1, number(gateway.connectionLimit));
    return {
      id: String(gateway.id || ''),
      region: String(gateway.region || ''),
      rejectRate: number(gateway.rejectRate),
      connectionUtilization: number(gateway.activeConnections) / limit,
      handshakeP99Ms: number(gateway.handshakeP99Ms),
      pressured: number(gateway.rejectRate) >= thresholds.gatewayRejectRate
        || number(gateway.handshakeP99Ms) >= thresholds.gatewayHandshakeP99Ms
    };
  });
  const shardRows = shards.map((shard) => ({
    id: String(shard.id || ''),
    region: String(shard.region || ''),
    replicaMaxLagMs: number(shard.replicaMaxLagMs),
    appendP99Ms: number(shard.appendP99Ms),
    leaderAvailable: shard.leaderAvailable !== false,
    pressured: number(shard.replicaMaxLagMs) >= thresholds.shardReplicaLagMs
      || number(shard.appendP99Ms) >= thresholds.shardAppendP99Ms
  }));
  const dependencyRows = dependencies.map((dependency) => ({
    id: String(dependency.id || ''),
    region: String(dependency.region || ''),
    available: dependency.available !== false,
    p99Ms: number(dependency.p99Ms),
    errorRate: number(dependency.errorRate),
    pressured: dependency.available === false
      || number(dependency.p99Ms) >= thresholds.dependencyP99Ms
      || number(dependency.errorRate) >= thresholds.dependencyErrorRate
  }));
  const p99s = cells.map((cell) => number(cell.p99Ms));
  const globalP99Ms = percentile(p99s, 0.99);
  return {
    thresholds,
    cells: cellRows,
    gateways: gatewayRows,
    shards: shardRows,
    dependencies: dependencyRows,
    aggregate: {
      cellCount: cellRows.length,
      pressuredCellRatio: ratio(cellRows, (row) => row.pressured),
      openCellRatio: ratio(cellRows, (row) => row.open),
      pressuredGatewayRatio: ratio(gatewayRows, (row) => row.pressured),
      pressuredShardRatio: ratio(shardRows, (row) => row.pressured),
      leaderUnavailableRatio: ratio(shardRows, (row) => !row.leaderAvailable),
      pressuredDependencyRatio: ratio(dependencyRows, (row) => row.pressured),
      globalP99Ms
    }
  };
}

function desiredState(aggregate, thresholds) {
  const reasons = [];
  let desired = 'normal';
  const raise = (state, reason) => {
    if (RANK[state] > RANK[desired]) desired = state;
    reasons.push(reason);
  };
  if (aggregate.gatewayRejectRate >= thresholds.gatewayRejectRate) {
    raise('guarded', 'gateway-reject-rate');
  }
  if (aggregate.pressuredCellRatio >= thresholds.pressuredCellRatio) {
    raise('guarded', 'cell-pressure');
  }
  if (aggregate.pressuredDependencyRatio >= thresholds.dependencyErrorRate) {
    raise('guarded', 'dependency-pressure');
  }
  if (aggregate.pressuredShardRatio >= thresholds.dependencyErrorRate) {
    raise('guarded', 'shard-pressure');
  }
  if (aggregate.globalP99Ms >= thresholds.globalP99Ms) {
    raise('guarded', 'global-p99');
  }
  if (aggregate.openCellRatio >= thresholds.openCellRatio) {
    raise('open', 'open-cell-ratio');
  }
  if (aggregate.globalP99Ms >= thresholds.openGlobalP99Ms) {
    raise('open', 'open-p99');
  }
  if (aggregate.leaderUnavailableRatio
      >= thresholds.shardLeaderUnavailableRatio) {
    raise('open', 'shard-leader-unavailable');
  }
  if (aggregate.pressuredGatewayRatio >= 0.2) {
    raise('open', 'gateway-wide-pressure');
  }
  return { desired, reasons: Array.from(new Set(reasons)) };
}

class BillionCircuitBreaker {
  constructor(options = {}) {
    this.thresholds = Object.assign({}, DEFAULT_THRESHOLDS, options.thresholds || {});
    this.timing = Object.assign({}, TIMING, options.timing || {});
    this.state = 'normal';
    this.changedAt = 0;
    this.candidate = '';
    this.candidateSamples = 0;
    this.recoverySamples = 0;
    this.last = null;
  }

  evaluate(metrics, nowMs = Date.now()) {
    const snapshot = aggregateMetrics(metrics, this.thresholds);
    const gatewayRejectRate = snapshot.gateways.reduce(
      (sum, row) => sum + row.rejectRate,
      0
    ) / Math.max(1, snapshot.gateways.length);
    snapshot.aggregate.gatewayRejectRate = gatewayRejectRate;
    const desired = desiredState(snapshot.aggregate, this.thresholds);
    const desiredRank = RANK[desired.desired];
    const currentRank = RANK[this.state];
    if (desiredRank > currentRank) {
      this.recoverySamples = 0;
      if (this.candidate === desired.desired) {
        this.candidateSamples += 1;
      } else {
        this.candidate = desired.desired;
        this.candidateSamples = 1;
      }
      const required = desired.desired === 'open'
        ? this.timing.enterOpenSamples
        : this.timing.enterGuardedSamples;
      if (this.candidateSamples >= required) {
        this.state = desired.desired;
        this.changedAt = nowMs;
      }
    } else if (desiredRank < currentRank) {
      this.candidate = '';
      this.candidateSamples = 0;
      if (this.state === 'open'
          && nowMs - this.changedAt < this.timing.minimumOpenMs) {
        this.recoverySamples = 0;
      } else {
        this.recoverySamples += 1;
        if (this.recoverySamples >= this.timing.recoverSamples) {
          this.state = DOWNGRADE[this.state];
          this.changedAt = nowMs;
          this.recoverySamples = 0;
        }
      }
    } else {
      this.candidate = '';
      this.candidateSamples = 0;
      this.recoverySamples = 0;
    }
    const decision = this.decision(desired.reasons, snapshot);
    this.last = decision;
    return decision;
  }

  decision(reasons = [], snapshot = null) {
    const open = this.state === 'open';
    const guarded = this.state === 'guarded';
    return {
      state: this.state,
      reasons,
      changedAt: this.changedAt,
      snapshot: snapshot || this.last?.snapshot || null,
      actions: {
        allowNewConnections: !open,
        connectionAdmissionRate: open ? 0 : guarded ? 0.5 : 1,
        messageAdmissionRate: open ? 0.25 : guarded ? 0.7 : 1,
        allowMoments: !guarded && !open,
        allowUploads: !guarded && !open,
        allowSearch: !guarded && !open,
        allowAI: !guarded && !open,
        allowGames: !guarded && !open,
        allowMusic: !guarded && !open,
        allowMall: !guarded && !open
      }
    };
  }

  httpDecision(method, pathname) {
    const path = String(pathname || '');
    if (ALWAYS_ALLOWED_PREFIXES.some((prefix) =>
      path === prefix || path.startsWith(prefix + '/'))) {
      return { allow: true, admissionRate: 1, reason: 'protected-domain' };
    }
    if (this.state === 'normal') {
      return { allow: true, admissionRate: 1, reason: 'normal' };
    }
    if (OPEN_BLOCKED_PREFIXES.some((prefix) =>
      path === prefix || path.startsWith(prefix + '/'))) {
      return { allow: false, admissionRate: 0, reason: 'high-cost-shed' };
    }
    if (path.includes('/messages') && method === 'POST') {
      return {
        allow: true,
        admissionRate: this.state === 'open' ? 0.25 : 0.7,
        reason: 'message-admission'
      };
    }
    if (this.state === 'open') {
      return {
        allow: method === 'GET' || path === '/api/session',
        admissionRate: method === 'GET' ? 1 : 0,
        reason: 'open-read-priority'
      };
    }
    return { allow: true, admissionRate: 0.7, reason: 'guarded-core' };
  }

  snapshot() {
    return {
      state: this.state,
      changedAt: this.changedAt,
      thresholds: Object.assign({}, this.thresholds),
      timing: Object.assign({}, this.timing),
      last: this.last
    };
  }
}

module.exports = {
  BillionCircuitBreaker,
  DEFAULT_THRESHOLDS,
  aggregateMetrics
};
