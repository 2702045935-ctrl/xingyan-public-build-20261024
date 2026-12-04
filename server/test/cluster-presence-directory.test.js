'use strict';

const assert = require('assert');
const {
  ClusterPresenceDirectory
} = require('../lib/cluster-presence-directory');

let clock = 1_000_000;
const current = new Map();
const directory = new ClusterPresenceDirectory({
  keyForTarget: (target) => target.cellId + ':' + target.shardId,
  isCurrentTarget: (target) =>
    current.get(target.cellId + ':' + target.shardId)
      === target.instanceId + ':' + target.epoch,
  requireInstanceMatch: true,
  staleAfterMs: 5000,
  now: () => clock
});

function target(cellId, shardId, instanceId, port, epoch) {
  return {
    cellId,
    shardId,
    instanceId,
    epoch: epoch || 1,
    host: cellId + '.internal',
    relayPort: port
  };
}

const a1 = target('cell-a', 0, 'a-1', 7080, 1);
const b1 = target('cell-b', 0, 'b-1', 7080, 1);
current.set('cell-a:0', a1.instanceId + ':' + a1.epoch);
current.set('cell-b:0', b1.instanceId + ':' + b1.epoch);
directory.reconcile([a1, b1]);

assert.strictEqual(
  directory.applySnapshot(a1, 'a-1', ['u1', 'u2'], 10),
  true
);
assert.strictEqual(
  directory.applySnapshot(b1, 'b-1', ['u2', 'u3'], 10),
  true
);
assert.deepStrictEqual(
  directory.targetsForUser('u2').map((row) => row.cellId),
  ['cell-a', 'cell-b']
);
assert.strictEqual(directory.presenceSet().size, 3);
assert.strictEqual(directory.ready(), true);

assert.strictEqual(
  directory.applyEvent(a1, 'a-1', 'u2', false, 9),
  false,
  'stale revisions must not overwrite a snapshot'
);
assert.strictEqual(
  directory.applyEvent(a1, 'a-1', 'u4', true, 11),
  true
);
assert.strictEqual(directory.targetsForUser('u4')[0].cellId, 'cell-a');

const a2 = target('cell-a', 0, 'a-2', 7080, 2);
current.set('cell-a:0', a2.instanceId + ':' + a2.epoch);
const changes = directory.reconcile([a2, b1]);
assert.deepStrictEqual(changes.resetKeys, ['cell-a:0']);
assert.deepStrictEqual(directory.targetsForUser('u1'), []);
assert.deepStrictEqual(directory.targetsForUser('u2')[0].cellId, 'cell-b');
assert.strictEqual(
  directory.applyEvent(a1, 'a-1', 'stale', true, 12),
  false,
  'an old instance must not publish after replacement'
);
assert.strictEqual(
  directory.applyEvent(a2, 'a-2', 'u5', true, 1),
  true
);

const a2Restarted = target('cell-a', 0, 'a-2', 7080, 3);
current.set('cell-a:0', a2Restarted.instanceId + ':' + a2Restarted.epoch);
const epochReset = directory.reconcile([a2Restarted, b1]);
assert.deepStrictEqual(epochReset.resetKeys, ['cell-a:0']);
assert.deepStrictEqual(directory.targetsForUser('u5'), []);
assert.strictEqual(
  directory.applyEvent(a2, 'a-2', 'u6', true, 3),
  false,
  'an older epoch with the same instance id must be rejected'
);
assert.strictEqual(
  directory.applyEvent(a2Restarted, 'a-2', 'u6', true, 4, 2),
  false,
  'an old source epoch must not reuse the current target object'
);
assert.strictEqual(
  directory.applySnapshot(a2Restarted, 'a-2', ['u5'], 1, 3),
  true
);

clock += 5001;
assert.strictEqual(directory.ready(), false);
assert.strictEqual(
  directory.applySnapshot(a2Restarted, 'a-2', ['u5'], 2, 3),
  true
);
assert.strictEqual(
  directory.applySnapshot(b1, 'b-1', ['u2', 'u3'], 11, 1),
  true
);
assert.strictEqual(directory.ready(), true);

current.delete('cell-b:0');
const removed = directory.reconcile([a2Restarted]);
assert.deepStrictEqual(removed.removedKeys, ['cell-b:0']);
assert.deepStrictEqual(
  directory.targetsForUser('u2').map((row) => row.cellId),
  []
);
assert.strictEqual(
  directory.applySnapshot(b1, 'b-1', ['u2'], 12, 1),
  false
);

for (let index = 0; index < 100; index += 1) {
  const replacement = target(
    'cell-a',
    0,
    'a-' + (index + 4),
    7080,
    index + 4
  );
  current.set(
    'cell-a:0',
    replacement.instanceId + ':' + replacement.epoch
  );
  directory.reconcile([replacement]);
  assert.strictEqual(directory.presenceSet().size, 0);
  directory.applySnapshot(
    replacement,
    replacement.instanceId,
    ['u-' + index],
    1,
    replacement.epoch
  );
  assert.strictEqual(directory.presenceSet().size, 1);
}

console.log('cluster-presence-directory: passed');
