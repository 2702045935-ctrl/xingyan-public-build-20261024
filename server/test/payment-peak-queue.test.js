'use strict';

const assert = require('assert');
const {
  PaymentPeakQueue,
  paymentPriority
} = require('../lib/payment-peak-queue');

async function main() {
  const queue = new PaymentPeakQueue({
    maxInFlight: 1,
    maxWaiters: 4,
    maxWaitMs: 80,
    globalRate: 1000,
    globalBurst: 100,
    userRate: 100,
    userBurst: 100
  });
  const first = await queue.acquire('alice', { priority: paymentPriority('/api/transfer') });
  assert.strictEqual(first.allowed, true);
  assert.strictEqual(queue.snapshot().active, 1);

  const order = [];
  const low = queue.acquire('bob', { priority: 10 }).then((lease) => {
    order.push('low');
    lease.release();
  });
  const high = queue.acquire('carol', { priority: 100 }).then((lease) => {
    order.push('high');
    lease.release();
  });
  await new Promise((resolve) => setTimeout(resolve, 10));
  first.release();
  await Promise.all([low, high]);
  assert.deepStrictEqual(order, ['high', 'low']);

  const held = await queue.acquire('bob');
  const timedOut = await queue.acquire('dave', {
    priority: 10,
    maxWaitMs: 15
  });
  assert.strictEqual(timedOut.allowed, false);
  assert.strictEqual(timedOut.reason, 'payment-queue-timeout');
  held.release();

  const fullHolder = await queue.acquire('full-holder');
  const waiting = Array.from({ length: 4 }, (_, index) =>
    queue.acquire('full-' + index, { maxWaitMs: 500 }));
  await new Promise((resolve) => setTimeout(resolve, 5));
  const full = await queue.acquire('overflow');
  assert.strictEqual(full.allowed, false);
  assert.strictEqual(full.reason, 'payment-queue-full');
  fullHolder.release();
  const admitted = await Promise.all(waiting);
  admitted.forEach((lease) => lease.release());

  assert.strictEqual(paymentPriority('/api/payment/provider/webhook'), 100);
  assert.strictEqual(paymentPriority('/api/transfers/t1/claim'), 100);
  assert.strictEqual(paymentPriority('/api/wallet/withdraw'), 50);
  assert.strictEqual(paymentPriority('/api/mall/order'), 10);
  console.log('payment-peak-queue: passed');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
