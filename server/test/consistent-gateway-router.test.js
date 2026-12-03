'use strict';

const assert = require('assert');
const {
  ConsistentGatewayRouter
} = require('../lib/consistent-gateway-router');

const gateways = Array.from({ length: 300 }, (_, index) => ({
  id: 'gateway-' + String(index + 1).padStart(5, '0'),
  region: ['cn-east', 'cn-south', 'cn-north'][index % 3],
  zone: ['az-a', 'az-b', 'az-c'][Math.floor(index / 3) % 3]
}));
const users = Array.from({ length: 50_000 }, (_, index) => 'u_' + index);
const router = new ConsistentGatewayRouter({
  nodes: gateways,
  virtualNodes: 160
});

for (const user of users.slice(0, 1000)) {
  const first = router.pick(user, 1)[0];
  assert.ok(first);
  assert.strictEqual(first, router.pick(user, 1)[0]);
}

const distribution = router.distribution(users);
const counts = Array.from(distribution.values());
assert.ok(counts.length > 285);
assert.ok(Math.min(...counts) > 50);
assert.ok(Math.max(...counts) < 500);

const stable = router.pick('u_42', 1)[0];
router.add({
  id: 'gateway-new',
  region: 'cn-east',
  zone: 'az-d'
});
const movement = router.movement(
  new ConsistentGatewayRouter({ nodes: gateways, virtualNodes: 160 }),
  users
);
assert.ok(movement < 0.01, 'adding one of 301 gateways moved too many users');
assert.ok(router.pick('u_42', 1)[0]);
assert.ok(stable);
assert.strictEqual(new Set(router.pick('u_42', 3)).size, 3);

console.log('consistent-gateway-router: passed');
