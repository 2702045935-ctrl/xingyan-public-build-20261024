'use strict';

const assert = require('assert');
const {
  ClusterPresenceDirectory
} = require('../lib/cluster-presence-directory');

const cells = Array.from({ length: 4 }, (_, index) => ({
  cellId: 'cell-' + index,
  shardId: 0,
  instanceId: 'instance-' + index,
  host: '127.0.0.1',
  relayPort: 7080 + index * 100
}));
const current = new Map(cells.map((row) => [
  row.cellId + ':' + row.shardId,
  row.instanceId
]));
const directory = new ClusterPresenceDirectory({
  keyForTarget: (target) => target.cellId + ':' + target.shardId,
  isCurrentTarget: (target) =>
    current.get(target.cellId + ':' + target.shardId) === target.instanceId,
  requireInstanceMatch: true,
  staleAfterMs: 10000
});
directory.reconcile(cells);

const usersPerCell = 2000;
const usersByCell = cells.map((_, cellIndex) =>
  Array.from({ length: usersPerCell }, (_, userIndex) =>
    'u_' + cellIndex + '_' + userIndex));

const startedAt = performance.now();
let applied = 0;
cells.forEach((target, cellIndex) => {
  applied += directory.applySnapshot(
    target,
    target.instanceId,
    usersByCell[cellIndex],
    1
  ) ? 1 : 0;
});
assert.strictEqual(applied, 4);
assert.strictEqual(directory.presenceSet().size, 8000);
assert.strictEqual(directory.ready(), true);

for (let round = 2; round <= 12; round += 1) {
  cells.forEach((target, cellIndex) => {
    usersByCell[cellIndex].forEach((userId, userIndex) => {
      assert.strictEqual(
        directory.applyEvent(
          target,
          target.instanceId,
          userId,
          userIndex % 4 !== 0,
          round
        ),
        true
      );
    });
  });
}
assert.strictEqual(directory.presenceSet().size, 6000);

const lookupStartedAt = performance.now();
let routed = 0;
for (let iteration = 0; iteration < 20; iteration += 1) {
  cells.forEach((target, cellIndex) => {
    usersByCell[cellIndex].forEach((userId, userIndex) => {
      const rows = directory.targetsForUser(userId);
      if (userIndex % 4 !== 0) {
        assert.strictEqual(rows.length, 1);
        assert.strictEqual(rows[0].cellId, target.cellId);
        routed += 1;
      } else {
        assert.strictEqual(rows.length, 0);
      }
    });
  });
}
assert.strictEqual(routed, 120000);

for (let cycle = 0; cycle < 100; cycle += 1) {
  const index = cycle % cells.length;
  const previous = cells[index];
  const replacement = Object.assign({}, previous, {
    instanceId: previous.instanceId + '-r' + cycle,
    relayPort: previous.relayPort + 1
  });
  cells[index] = replacement;
  current.set(previous.cellId + ':' + previous.shardId, replacement.instanceId);
  const changes = directory.reconcile(cells);
  assert.ok(changes.resetKeys.includes(previous.cellId + ':0'));
  assert.strictEqual(
    directory.applyEvent(
      previous,
      previous.instanceId,
      'stale_user',
      true,
      cycle + 100
    ),
    false
  );
  assert.strictEqual(
    directory.applySnapshot(
      replacement,
      replacement.instanceId,
      ['fresh_' + cycle],
      cycle + 1
    ),
    true
  );
}
assert.strictEqual(directory.presenceSet().size, cells.length);
const elapsedMs = performance.now() - startedAt;
const lookupMs = performance.now() - lookupStartedAt;
assert.ok(elapsedMs < 10000, 'presence soak exceeded the CPU budget');
assert.ok(lookupMs < 3000, 'presence lookup exceeded the latency budget');

console.log(JSON.stringify({
  cells: cells.length,
  onlineUsers: 8000,
  eventsApplied: 80000,
  routedLookups: 160000,
  routedOnline: routed,
  churnCycles: 100,
  elapsedMs: Math.round(elapsedMs * 100) / 100,
  lookupMs: Math.round(lookupMs * 100) / 100,
  pass: true
}));
