'use strict';

const assert = require('assert');
const {
  BillionCircuitBreaker,
  aggregateMetrics
} = require('../lib/billion-circuit-breaker');

function metrics(options = {}) {
  const pressured = options.pressured || 0;
  const total = options.total || 100;
  return {
    cells: Array.from({ length: total }, (_, index) => ({
      id: 'cell-' + index,
      region: ['east', 'south', 'north'][index % 3],
      ok: true,
      memoryUsedRatio: index < pressured ? 0.92 : 0.55,
      eventLoopLagP99Ms: index < pressured ? 900 : 30,
      p99Ms: index < pressured ? 1300 : 80,
      connectionUtilization: index < pressured ? 0.90 : 0.55,
      queueLagMs: index < pressured ? 1800 : 20,
      errorRate: 0
    })),
    gateways: Array.from({ length: Math.ceil(total / 10) }, (_, index) => ({
      id: 'gateway-' + index,
      region: ['east', 'south', 'north'][index % 3],
      activeConnections: 20_000,
      connectionLimit: 60_000,
      rejectRate: index < (options.gatewayPressure || 0) ? 0.08 : 0,
      handshakeP99Ms: 50
    })),
    shards: Array.from({ length: 32 }, (_, index) => ({
      id: 'shard-' + index,
      region: ['east', 'south', 'north'][index % 3],
      replicaMaxLagMs: index < (options.laggingShards || 0) ? 4000 : 20,
      appendP99Ms: index < (options.laggingShards || 0) ? 1500 : 40,
      leaderAvailable: index < (options.missingLeaders || 0) ? false : true
    })),
    dependencies: options.dependencies || []
  };
}

const breaker = new BillionCircuitBreaker({
  timing: {
    enterGuardedSamples: 2,
    enterOpenSamples: 2,
    recoverSamples: 3,
    minimumOpenMs: 60_000
  }
});

let decision = breaker.evaluate(metrics(), 0);
assert.strictEqual(decision.state, 'normal');
assert.strictEqual(decision.actions.allowMoments, true);

decision = breaker.evaluate(metrics({ pressured: 12 }), 1000);
assert.strictEqual(decision.state, 'normal');
decision = breaker.evaluate(metrics({ pressured: 12 }), 2000);
assert.strictEqual(decision.state, 'guarded');
assert.strictEqual(decision.actions.allowMoments, false);
assert.strictEqual(decision.actions.allowUploads, false);
assert.strictEqual(breaker.httpDecision('POST', '/api/chats/c/messages').allow, true);
assert.strictEqual(breaker.httpDecision('POST', '/api/chats/c/messages').admissionRate, 0.7);
assert.strictEqual(breaker.httpDecision('GET', '/api/payment/status').allow, true);

decision = breaker.evaluate(metrics({ pressured: 30 }), 3000);
assert.strictEqual(decision.state, 'guarded');
decision = breaker.evaluate(metrics({ pressured: 30 }), 4000);
assert.strictEqual(decision.state, 'open');
assert.strictEqual(decision.actions.allowNewConnections, false);
assert.strictEqual(decision.actions.messageAdmissionRate, 0.25);
assert.strictEqual(breaker.httpDecision('POST', '/api/moments').allow, false);
assert.strictEqual(breaker.httpDecision('POST', '/api/chats/c/messages').admissionRate, 0.25);
assert.strictEqual(breaker.httpDecision('POST', '/api/payment/intent').allow, true);

for (let index = 0; index < 3; index += 1) {
  decision = breaker.evaluate(metrics(), 5000 + index * 1000);
  assert.strictEqual(decision.state, 'open');
}
for (let index = 0; index < 3; index += 1) {
  decision = breaker.evaluate(metrics(), 70_000 + index * 1000);
}
assert.strictEqual(decision.state, 'guarded');
for (let index = 0; index < 3; index += 1) {
  decision = breaker.evaluate(metrics(), 75_000 + index * 1000);
}
assert.strictEqual(decision.state, 'normal');

const leaderBreaker = new BillionCircuitBreaker({
  timing: {
    enterGuardedSamples: 1,
    enterOpenSamples: 1,
    recoverSamples: 1,
    minimumOpenMs: 0
  }
});
decision = leaderBreaker.evaluate(metrics({ missingLeaders: 1 }), 0);
assert.strictEqual(decision.state, 'open');
assert.ok(decision.reasons.includes('shard-leader-unavailable'));

const aggregate = aggregateMetrics(metrics({ pressured: 20 }), {});
assert.ok(aggregate.aggregate.pressuredCellRatio > 0.19);
assert.ok(aggregate.aggregate.openCellRatio > 0);

console.log('billion-circuit-breaker: passed');
