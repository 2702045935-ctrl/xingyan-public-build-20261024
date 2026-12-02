'use strict';

const assert = require('assert');
const { RuntimePressureGate } = require('../lib/runtime-pressure');

function metrics(values = {}) {
  return Object.assign({
    lagP99Ms: 20,
    lagMaxMs: 40,
    lagMeanMs: 10,
    elu: 0.2,
    rssMb: 128,
    heapUsedMb: 32,
    systemFreeMb: 4096,
    systemTotalMb: 8192,
    load1: 1,
    loadPerCore: 0.1
  }, values);
}

const gate = new RuntimePressureGate({
  enabled: true,
  autoStart: false,
  warmupMs: 0,
  enterGuardedSamples: 2,
  enterOpenSamples: 1,
  recoverSamples: 2,
  guardedElu: 0.8,
  guardedLagP99Ms: 80,
  openLagP99Ms: 200,
  guardedRssMb: 1024,
  openRssMb: 2048,
  guardedLoadPerCore: 1.5,
  openLoadPerCore: 3,
  logger: () => {}
});

const start = Date.now();
gate.startedAt = start - 1000;
gate.evaluate(metrics(), start);
assert.strictEqual(gate.state, 'normal');

gate.evaluate(metrics({ elu: 0.85 }), start + 1000);
assert.strictEqual(gate.state, 'normal', 'one sample must not flap to guarded');
gate.evaluate(metrics({ elu: 0.85 }), start + 2000);
assert.strictEqual(gate.state, 'guarded');
assert.ok(gate.snapshot().reasons.includes('event-loop-utilization'));

assert.strictEqual(gate.httpDecision('POST', '/api/moments').allow, false);
assert.strictEqual(gate.httpDecision('GET', '/api/moments').allow, true);
assert.strictEqual(gate.httpDecision('POST', '/api/search').allow, false);
assert.strictEqual(gate.httpDecision('POST', '/api/chats/c1/messages').allow, true);
assert.strictEqual(gate.httpDecision('POST', '/api/payment/intent').allow, true);
assert.strictEqual(gate.httpDecision('GET', '/api/health').allow, true);
assert.strictEqual(gate.wsDecision().allow, true);
assert.strictEqual(gate.broadcastBatch(4096), 1024);
assert.strictEqual(gate.messageLimit(3000), 1500);

gate.evaluate(metrics({ elu: 0.98 }), start + 3000);
assert.strictEqual(gate.state, 'guarded',
  'event-loop utilization without latency degradation must not open the circuit');
gate.evaluate(metrics({ elu: 0.98, lagP99Ms: 220 }), start + 4000);
assert.strictEqual(gate.state, 'open');
assert.strictEqual(gate.httpDecision('POST', '/api/chats/c1/messages').allow, false);
assert.strictEqual(gate.httpDecision('POST', '/api/transfer').allow, true);
assert.strictEqual(gate.httpDecision('POST', '/api/transfers/t1/claim').allow, true);
assert.strictEqual(gate.httpDecision('POST', '/api/redpacket').allow, true);
assert.strictEqual(gate.httpDecision('POST', '/api/wallet/withdraw').allow, true);
assert.strictEqual(gate.httpDecision('GET', '/api/ledger').allow, true);
assert.strictEqual(gate.httpDecision('GET', '/api/moments').allow, true);
assert.strictEqual(gate.httpDecision('GET', '/api/health').allow, true);
assert.strictEqual(gate.broadcastBatch(4096), 256);
assert.strictEqual(gate.messageLimit(3000), 300);

gate.evaluate(metrics(), start + 5000);
assert.strictEqual(gate.state, 'open', 'open state must respect recovery hysteresis');
gate.evaluate(metrics(), start + 6000);
assert.strictEqual(gate.state, 'guarded', 'open must step down to guarded first');
gate.evaluate(metrics(), start + 7000);
assert.strictEqual(gate.state, 'guarded');
gate.evaluate(metrics(), start + 8000);
assert.strictEqual(gate.state, 'normal');

const disabled = new RuntimePressureGate({
  enabled: false,
  autoStart: false,
  warmupMs: 0
});
disabled.evaluate(metrics({ elu: 1, rssMb: 999999 }), Date.now());
assert.strictEqual(disabled.state, 'normal');
assert.strictEqual(disabled.httpDecision('POST', '/api/moments').allow, true);

console.log('runtime-pressure: passed');
