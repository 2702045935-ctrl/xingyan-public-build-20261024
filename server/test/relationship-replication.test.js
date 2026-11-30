'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { RelationshipStateStore } = require('../lib/relationship-state');

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-relationship-repl-'));
  const sourceDir = path.join(root, 'source');
  const replicaDir = path.join(root, 'replica');
  const source = new RelationshipStateStore({ dataDir: sourceDir });
  const replica = new RelationshipStateStore({ dataDir: replicaDir });
  try {
    source.seedFriendship('u_a', 'u_b', false);
    replica.seedFriendship('u_a', 'u_b', false);
    const deleted = source.setFriendState('u_a', 'u_b', 'deleted',
      'replication-delete');
    const blocked = source.setBlockState('u_a', 'u_b', 'blocked',
      'replication-block');

    const batch = source.outboxBatch(100);
    assert.ok(batch.length >= 2);
    batch.forEach((row) => {
      const result = replica.applyReplicaEdge(row.edge);
      assert.equal(result.applied, true);
    });

    const applied = replica.get('u_a', 'u_b');
    assert.equal(applied.friendState, 'deleted');
    assert.equal(applied.friendVersion, deleted.friendVersion);
    assert.equal(applied.blockState, 'blocked');
    assert.equal(applied.blockVersion, blocked.blockVersion);

    const stale = replica.applyReplicaEdge({
      ownerId: 'u_a',
      peerId: 'u_b',
      friendState: 'friend',
      friendVersion: deleted.friendVersion - 1,
      blockState: 'normal',
      blockVersion: blocked.blockVersion - 1,
      updatedAt: new Date().toISOString()
    });
    assert.equal(stale.applied, false);
    assert.equal(replica.get('u_a', 'u_b').friendState, 'deleted');

    const sequences = batch.map((row) => row.sequence);
    assert.equal(source.markOutboxDelivered(sequences), sequences.length);
    assert.equal(source.outboxBatch(100).length, 0);

    console.log(JSON.stringify({
      replicatedEvents: batch.length,
      oldVersionRejected: true,
      outboxDrained: true,
      friendVersion: applied.friendVersion,
      blockVersion: applied.blockVersion
    }));
    console.log('relationship-replication: passed');
  } finally {
    source.close();
    replica.close();
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
