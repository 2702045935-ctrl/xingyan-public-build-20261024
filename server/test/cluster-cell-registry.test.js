'use strict';

const assert = require('assert');
const {
  ClusterCellDirectory,
  EtcdCellRegistry,
  MemoryCellRegistry
} = require('../lib/cluster-cell-registry');

function member(cellId, shardId, instanceId, relayPort, ownedShards, host) {
  return {
    cellId,
    shardId,
    instanceId,
    host: host || '127.0.0.1',
    relayPort,
    runtimeBasePort: relayPort - shardId * 100,
    ownedShards: ownedShards || [],
    role: 'relay',
    capacity: 100000
  };
}

async function testMemoryLifecycle() {
  let clock = 1_000_000;
  const provider = new MemoryCellRegistry({ now: () => clock });
  const changes = [];
  const a = new ClusterCellDirectory({
    provider,
    local: member('cell-a', 0, 'a-1', 7080, [0]),
    ttlMs: 6000,
    heartbeatMs: 1000,
    refreshMs: 1000,
    onMembership: (rows) => changes.push(rows.map((row) => row.instanceId))
  });
  await a.start();
  assert.strictEqual(a.status().epoch, 1);
  assert.deepStrictEqual(a.status().ports, [7080]);

  const b = new ClusterCellDirectory({
    provider,
    local: member('cell-b', 0, 'b-1', 7180, [0]),
    ttlMs: 6000,
    heartbeatMs: 1000,
    refreshMs: 1000
  });
  await b.start();
  await a.refresh();
  assert.deepStrictEqual(a.status().ports, [7080, 7180]);
  assert.strictEqual(a.ownerTargetForShard(0).cellId, 'cell-a');

  await a.stop();
  await b.refresh();
  assert.deepStrictEqual(b.status().ports, [7180]);
  await b.stop();

  const first = await provider.register(
    member('cell-a', 0, 'stale', 7080, [0]),
    3000
  );
  clock += 3001;
  const second = await provider.register(
    member('cell-a', 0, 'fresh', 7080, [0]),
    3000
  );
  assert.ok(second.epoch > first.epoch);
  await assert.rejects(
    () => provider.heartbeat(first, 3000),
    /not current/
  );
  assert.strictEqual(
    await provider.unregister(first),
    false,
    'an expired owner must not remove its replacement'
  );
  assert.strictEqual((await provider.list())[0].instanceId, 'fresh');

  let recoveryClock = 2_000_000;
  const recoveryProvider = new MemoryCellRegistry({
    now: () => recoveryClock
  });
  const recovering = new ClusterCellDirectory({
    provider: recoveryProvider,
    local: member('cell-r', 0, 'r-1', 7280, [0]),
    ttlMs: 6000,
    heartbeatMs: 1000,
    refreshMs: 1000
  });
  await recovering.start();
  const oldEpoch = recovering.status().epoch;
  recoveryClock += 6001;
  await recovering.heartbeatOnce();
  assert.ok(recovering.status().epoch > oldEpoch);
  assert.strictEqual(recovering.status().ok, true);
  await recovering.stop();
  return changes;
}

function fakeEtcd() {
  let clock = 10_000;
  let index = 0;
  const rows = new Map();
  const requestImpl = async (method, rawUrl, body) => {
    const url = new URL(rawUrl);
    const key = decodeURIComponent(url.pathname);
    const isEpoch = key.includes('/epochs/');
    const current = rows.get(key);
    const live = current && (isEpoch || current.expiresAt > clock)
      ? current
      : null;
    if (method === 'GET') {
      if (url.searchParams.get('recursive') === 'true') {
        const nodes = Array.from(rows.values())
          .filter((row) => !row.epoch && row.expiresAt > clock
            && decodeURIComponent(row.key).startsWith(key + '/'))
          .map((row) => ({ key: row.key, value: row.value }));
        if (!nodes.length) return { status: 404, body: null };
        return {
          status: 200,
          body: { node: { key: encodeURI(key), dir: true, nodes } }
        };
      }
      if (!live) return { status: 404, body: null };
      return {
        status: 200,
        body: {
          node: {
            value: live.value,
            ttl: isEpoch
              ? 0
              : Math.max(0, Math.ceil((live.expiresAt - clock) / 1000)),
            modifiedIndex: live.index
          }
        }
      };
    }
    if (method === 'PUT') {
      const prevValue = url.searchParams.get('prevValue');
      const prevExist = url.searchParams.get('prevExist');
      if (prevExist === 'false' && live) return { status: 412, body: null };
      if (prevValue != null && (!live || live.value !== prevValue)) {
        return { status: 412, body: null };
      }
      const params = new URLSearchParams(String(body || ''));
      const value = String(params.get('value') || '');
      index += 1;
      rows.set(key, {
        key: encodeURI(key),
        value,
        epoch: isEpoch,
        index,
        expiresAt: isEpoch
          ? Infinity
          : clock + (Number(url.searchParams.get('ttl')) || 1) * 1000
      });
      return {
        status: current ? 200 : 201,
        body: { node: { value } }
      };
    }
    if (method === 'DELETE') {
      const prevValue = url.searchParams.get('prevValue');
      if (!live) return { status: 404, body: null };
      if (prevValue != null && live.value !== prevValue) {
        return { status: 412, body: null };
      }
      rows.delete(key);
      return { status: 200, body: null };
    }
    return { status: 405, body: null };
  };
  return {
    requestImpl,
    advance(ms) { clock += ms; }
  };
}

async function testEtcdRegistry() {
  const etcd = fakeEtcd();
  const provider = new EtcdCellRegistry({
    baseUrl: 'http://etcd.test',
    prefix: '/test/cells',
    requestImpl: etcd.requestImpl
  });
  const first = await provider.register(
    member('cell-a', 0, 'a-1', 7080, [0]),
    5000
  );
  assert.strictEqual(first.epoch, 1);
  assert.strictEqual((await provider.list()).length, 1);
  const renewed = await provider.heartbeat(first, 5000);
  assert.strictEqual(renewed.instanceId, first.instanceId);
  etcd.advance(6000);
  const replacement = await provider.register(
    member('cell-a', 0, 'a-2', 7080, [0]),
    5000
  );
  assert.strictEqual(replacement.epoch, 2);
  await assert.rejects(
    () => provider.heartbeat(first, 5000),
    /not current/
  );
  assert.strictEqual(await provider.unregister(first), false);
  assert.strictEqual((await provider.list())[0].instanceId, 'a-2');
  assert.strictEqual(await provider.unregister(replacement), true);
  assert.deepStrictEqual(await provider.list(), []);
}

async function testFourCellDiscovery() {
  const provider = new MemoryCellRegistry();
  const directories = [
    ['cell-a', 0, 'a-1', 7080, [0], 'cell-a.internal'],
    ['cell-b', 0, 'b-1', 7080, [0], 'cell-b.internal'],
    ['cell-a', 1, 'a-2', 7081, [1], 'cell-a.internal'],
    ['cell-b', 1, 'b-2', 7081, [1], 'cell-b.internal']
  ].map(([cellId, shardId, instanceId, port, ownedShards, host]) =>
    new ClusterCellDirectory({
      provider,
      local: member(cellId, shardId, instanceId, port, ownedShards, host),
      ttlMs: 6000,
      heartbeatMs: 1000,
      refreshMs: 1000
    }));
  for (const directory of directories) await directory.start();
  await directories[0].refresh();
  assert.deepStrictEqual(
    directories[0].status().ports,
    [7080, 7081]
  );
  assert.strictEqual(directories[0].ownerTargetForShard(0).cellId, 'cell-a');
  assert.strictEqual(directories[0].ownerTargetForShard(1).cellId, 'cell-a');
  assert.strictEqual(
    directories[0].targetForInstance('b-1').host,
    'cell-b.internal'
  );
  for (const directory of directories) await directory.stop();
}

async function testRegistryRecoveryAfterStartupFailure() {
  const memory = new MemoryCellRegistry();
  let unavailable = true;
  const provider = {
    list: (...args) => memory.list(...args),
    heartbeat: (...args) => memory.heartbeat(...args),
    unregister: (...args) => memory.unregister(...args),
    register: async (...args) => {
      if (unavailable) throw new Error('registry unavailable');
      return memory.register(...args);
    }
  };
  const directory = new ClusterCellDirectory({
    provider,
    local: member('cell-r', 0, 'r-1', 7280, [0]),
    ttlMs: 6000,
    heartbeatMs: 1000,
    refreshMs: 1000
  });
  await directory.start();
  assert.strictEqual(directory.status().ok, false);
  assert.strictEqual(directory.status().registered, false);
  unavailable = false;
  await directory.heartbeatOnce();
  assert.strictEqual(directory.status().ok, true);
  assert.strictEqual(directory.status().registered, true);
  await directory.stop();
}

async function main() {
  const changes = await testMemoryLifecycle();
  assert.ok(changes.some((row) => row.length === 2));
  await testEtcdRegistry();
  await testFourCellDiscovery();
  await testRegistryRecoveryAfterStartupFailure();
  console.log('cluster-cell-registry: passed');
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
