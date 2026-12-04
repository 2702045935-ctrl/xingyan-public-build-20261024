'use strict';

const assert = require('assert');
const http = require('http');
const {
  ClusterCellDirectory,
  MemoryCellRegistry
} = require('../lib/cluster-cell-registry');

let clock = 5_000_000;
const registry = new MemoryCellRegistry({ now: () => clock });

function listen(port) {
  const received = [];
  const server = http.createServer((req, res) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      received.push(JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}'));
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end('{"ok":true}');
    });
  });
  return new Promise((resolve) => {
    server.listen(port, '127.0.0.1', () => {
      resolve({ server, received, port: server.address().port });
    });
  });
}

function post(target, payload) {
  return new Promise((resolve) => {
    const body = JSON.stringify(payload);
    const req = http.request({
      host: target.host,
      port: target.relayPort,
      path: '/__shard/relay-batch',
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(body)
      }
    }, (response) => {
      response.resume();
      response.on('end', () => resolve(response.statusCode === 200));
    });
    req.setTimeout(1000, () => req.destroy());
    req.on('error', () => resolve(false));
    req.end(body);
  });
}

async function dispatch(directory, payload) {
  const targets = directory.targets()
    .filter((target) => target.instanceId !== directory.local.instanceId);
  return Promise.all(targets.map((target) => post(target, payload)));
}

async function closeEndpoint(endpoint) {
  await new Promise((resolve) => endpoint.server.close(resolve));
}

async function main() {
  const endpoints = [];
  const directories = [];
  try {
    for (let index = 0; index < 3; index += 1) {
      const endpoint = await listen(0);
      endpoints.push(endpoint);
      const directory = new ClusterCellDirectory({
        provider: registry,
        local: {
          cellId: 'cell-' + index,
          shardId: 0,
          instanceId: 'instance-' + index,
          host: '127.0.0.1',
          relayPort: endpoint.port,
          runtimeBasePort: endpoint.port,
          ownedShards: index === 0 ? [0] : [],
          role: 'relay',
          capacity: 100000
        },
        ttlMs: 6000,
        heartbeatMs: 1000,
        refreshMs: 1000
      });
      directories.push(directory);
      await directory.start();
    }
    for (const directory of directories) await directory.refresh();
    await dispatch(directories[0], { items: [{ userId: 'u1', payload: { type: 'message' } }] });
    assert.strictEqual(endpoints[1].received.length, 1);
    assert.strictEqual(endpoints[2].received.length, 1);
    assert.strictEqual(endpoints[0].received.length, 0);

    const lateEndpoint = await listen(0);
    endpoints.push(lateEndpoint);
    const late = new ClusterCellDirectory({
      provider: registry,
      local: {
        cellId: 'cell-late',
        shardId: 0,
        instanceId: 'instance-late',
        host: '127.0.0.1',
        relayPort: lateEndpoint.port,
        runtimeBasePort: lateEndpoint.port,
        ownedShards: [],
        role: 'relay',
        capacity: 100000
      },
      ttlMs: 6000,
      heartbeatMs: 1000,
      refreshMs: 1000
    });
    directories.push(late);
    await late.start();
    await directories[0].refresh();
    await dispatch(directories[0], { items: [{ userId: 'u2', payload: { type: 'message' } }] });
    assert.strictEqual(lateEndpoint.received.length, 1, 'new cell must join fanout automatically');

    for (const directory of [directories[0], directories[2], directories[3]]) {
      await registry.heartbeat(directory.local, 20000);
    }
    registry.rows.delete('cell-1:0');
    await directories[0].refresh();
    await dispatch(directories[0], { items: [{ userId: 'u3', payload: { type: 'message' } }] });
    assert.strictEqual(endpoints[1].received.length, 2, 'expired cell must stop receiving');
    assert.strictEqual(endpoints[2].received.length, 3);
    assert.strictEqual(lateEndpoint.received.length, 2);
    console.log('cluster-cell-relay: passed');
  } finally {
    for (const directory of directories) {
      try { await directory.stop(); } catch (_) { /* best effort */ }
    }
    for (const endpoint of endpoints) {
      try { await closeEndpoint(endpoint); } catch (_) { /* best effort */ }
    }
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
