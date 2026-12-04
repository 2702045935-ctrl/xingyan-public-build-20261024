'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

function availablePort() {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const port = server.address().port;
      server.close(() => resolve(port));
    });
  });
}

function fakeEtcd() {
  const rows = new Map();
  let index = 0;
  const live = (key) => {
    const row = rows.get(key);
    if (!row) return null;
    if (row.expiresAt <= Date.now()) {
      rows.delete(key);
      return null;
    }
    return row;
  };
  const server = http.createServer((req, res) => {
    const url = new URL(req.url, 'http://127.0.0.1');
    const key = decodeURIComponent(url.pathname);
    const write = (status, body) => {
      res.writeHead(status, { 'Content-Type': 'application/json' });
      res.end(body == null ? '' : JSON.stringify(body));
    };
    if (req.method === 'GET' && url.searchParams.get('recursive') === 'true') {
      const nodes = Array.from(rows.keys())
        .filter((rowKey) => rowKey.startsWith(key + '/')
          && rowKey.indexOf('/epochs/') < 0)
        .map((rowKey) => live(rowKey))
        .filter(Boolean)
        .map((row) => ({ key: row.key, value: row.value }));
      if (!nodes.length) return write(404, null);
      return write(200, { node: { dir: true, nodes } });
    }
    if (req.method === 'GET') {
      const row = live(key);
      if (!row) return write(404, null);
      return write(200, {
        node: {
          value: row.value,
          ttl: Math.max(0, Math.ceil((row.expiresAt - Date.now()) / 1000)),
          modifiedIndex: row.index
        }
      });
    }
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      const body = new URLSearchParams(Buffer.concat(chunks).toString('utf8'));
      if (req.method === 'PUT') {
        const row = live(key);
        const prevExist = url.searchParams.get('prevExist');
        const prevValue = url.searchParams.get('prevValue');
        if (prevExist === 'false' && row) return write(412, null);
        if (prevValue != null && (!row || row.value !== prevValue)) {
          return write(412, null);
        }
        index += 1;
        rows.set(key, {
          key: encodeURI(key),
          value: String(body.get('value') || ''),
          index,
          expiresAt: key.includes('/epochs/')
            ? Infinity
            : Date.now() + (Number(url.searchParams.get('ttl')) || 1) * 1000
        });
        return write(row ? 200 : 201, { node: { value: body.get('value') } });
      }
      if (req.method === 'DELETE') {
        const row = live(key);
        const prevValue = url.searchParams.get('prevValue');
        if (!row) return write(404, null);
        if (prevValue != null && row.value !== prevValue) return write(412, null);
        rows.delete(key);
        return write(200, null);
      }
      return write(405, null);
    });
  });
  return new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => resolve({
      server,
      url: 'http://127.0.0.1:' + server.address().port
    }));
  });
}

function startCell(options) {
  const dataDir = path.join(options.root, options.cellId);
  fs.mkdirSync(dataDir, { recursive: true });
  fs.writeFileSync(path.join(dataDir, 'secret.key'), options.secret, 'utf8');
  fs.writeFileSync(
    path.join(dataDir, 'users.json'),
    JSON.stringify({ users: options.users || [] }),
    'utf8'
  );
  const child = spawn(process.execPath, [path.join(__dirname, '..', 'server.js')], {
    cwd: path.join(__dirname, '..', '..'),
    env: Object.assign({}, process.env, {
      DATA_DIR: dataDir,
      PORT: String(options.port),
      HOST: '127.0.0.1',
      HTTPS_PORT: String(options.httpsPort),
      TURN_PORT: String(options.turnPort),
      CHRIS_LOCAL_ONLY: '1',
      DISABLE_STARTUP_BOT_BACKFILL: '1',
      WARM_CHATS: '0',
      SHARD_COUNT: '1',
      CLUSTER_INSTANCE_ID: options.instanceId || '',
      CLUSTER_CELL_REGISTRY: 'etcd',
      CLUSTER_ETCD_URL: options.etcdUrl,
      CLUSTER_CELL_PREFIX: '/process/cells',
      CLUSTER_CELL_ID: options.cellId,
      CLUSTER_SHARD_ID: '0',
      CLUSTER_RELAY_HOST: '127.0.0.1',
      CLUSTER_OWNED_SHARDS: '0',
      CLUSTER_CELL_TTL_MS: '3000',
      CLUSTER_CELL_HEARTBEAT_MS: '750',
      CLUSTER_CELL_REFRESH_MS: '500',
      CELL_DRAIN_GRACE_MS: '100'
    }),
    stdio: ['ignore', 'pipe', 'pipe']
  });
  const output = [];
  child.stdout.on('data', (chunk) => output.push(chunk.toString()));
  child.stderr.on('data', (chunk) => output.push(chunk.toString()));
  return { child, output };
}

function testUser(id, username) {
  return {
    id,
    username,
    nickname: username,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 0,
    transferLimit: 20000,
    salt: '',
    passwordHash: '',
    createdAt: '2026-01-01T00:00:00.000Z',
    tokenVersion: 0,
    phoneSession: 0
  };
}

function signToken(userId, secret) {
  const payload = Buffer.from(JSON.stringify({
    sub: userId,
    v: 0,
    exp: Date.now() + 3600000,
    k: 'desktop'
  })).toString('base64url');
  const signature = crypto.createHmac('sha256', secret)
    .update(payload).digest('base64url');
  return payload + '.' + signature;
}

async function connectUser(port, userId, secret) {
  const socket = new WebSocket(
    'ws://127.0.0.1:' + port + '/?token='
      + encodeURIComponent(signToken(userId, secret))
  );
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('websocket open timeout')), 5000);
    socket.addEventListener('open', () => {
      clearTimeout(timer);
      resolve();
    }, { once: true });
    socket.addEventListener('error', () => {
      clearTimeout(timer);
      reject(new Error('websocket open failed'));
    }, { once: true });
  });
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('websocket ready timeout')), 5000);
    const onMessage = (event) => {
      try {
        const data = JSON.parse(String(event.data || '{}'));
        if (data.type !== 'ready') return;
        clearTimeout(timer);
        socket.removeEventListener('message', onMessage);
        resolve();
      } catch (_) {
        // Ignore unrelated frames until the ready frame arrives.
      }
    };
    socket.addEventListener('message', onMessage);
  });
  return socket;
}

async function health(port) {
  try {
    const response = await fetch('http://127.0.0.1:' + port + '/api/health', {
      signal: AbortSignal.timeout(1000)
    });
    if (!response.ok) return null;
    return response.json();
  } catch (_) {
    return null;
  }
}

async function waitFor(predicate, timeoutMs, label) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    const value = await predicate();
    if (value) return value;
    await new Promise((resolve) => setTimeout(resolve, 150));
  }
  throw new Error(label + ' timed out');
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-etcd-process-'));
  const etcd = await fakeEtcd();
  const ports = await Promise.all(Array.from({ length: 12 }, () => availablePort()));
  const secret = 'cluster-process-test-secret';
  const users = [
    testUser('u_process_a', 'process_a'),
    testUser('u_process_b', 'process_b')
  ];
  const cells = [];
  const sockets = [];
  try {
    cells.push(startCell({
      root,
      cellId: 'cell-a',
      port: ports[0],
      httpsPort: ports[1],
      turnPort: ports[2],
      etcdUrl: etcd.url,
      secret,
      users
    }));
    await waitFor(async () => {
      const payload = await health(ports[0]);
      return payload && payload.data.clusterDirectory
        && payload.data.clusterDirectory.registered === true
        ? payload : null;
    }, 20000, 'cell-a registration');
    sockets.push(await connectUser(ports[0], 'u_process_a', secret));
    const singleCell = await health(ports[0]);
    assert.strictEqual(singleCell.data.clusterDirectory.memberCount, 1);
    assert.strictEqual(singleCell.data.presenceDirectory.targets, 0);

    cells.push(startCell({
      root,
      cellId: 'cell-b',
      port: ports[3],
      httpsPort: ports[4],
      turnPort: ports[5],
      etcdUrl: etcd.url,
      secret,
      instanceId: 'cell-b-stable',
      users
    }));

    const first = await waitFor(async () => {
      const payload = await health(ports[0]);
      return payload && payload.data.clusterDirectory
        && payload.data.clusterDirectory.memberCount === 2
        ? payload : null;
    }, 20000, 'cell-a membership');
    assert.strictEqual(first.data.presenceDirectory.onlineUsers, 0);
    const second = await waitFor(async () => {
      const payload = await health(ports[3]);
      return payload && payload.data.clusterDirectory
        && payload.data.clusterDirectory.memberCount === 2
        ? payload : null;
    }, 20000, 'cell-b membership');
    assert.deepStrictEqual(
      first.data.clusterDirectory.ports.slice().sort((a, b) => a - b),
      [ports[0], ports[3]].sort((a, b) => a - b)
    );
    assert.strictEqual(second.data.clusterDirectory.ok, true);
    const originalEpoch = second.data.clusterDirectory.epoch;
    const presence = await waitFor(async () => {
      const payload = await health(ports[0]);
      const directory = payload && payload.data.presenceDirectory;
      return directory && directory.targets === 1 && directory.ready === true
        ? payload : null;
    }, 10000, 'peer presence convergence');
    assert.strictEqual(presence.data.presenceDirectory.onlineUsers, 0);

    sockets.push(await connectUser(ports[3], 'u_process_b', secret));
    await waitFor(async () => {
      const payload = await health(ports[0]);
      return payload && payload.data.presenceDirectory
        && payload.data.presenceDirectory.onlineUsers === 1
        ? payload : null;
    }, 10000, 'cross-cell websocket presence');

    process.kill(cells[1].child.pid, 'SIGKILL');
    await new Promise((resolve) => cells[1].child.once('exit', resolve));
    const remaining = await waitFor(async () => {
      const payload = await health(ports[0]);
      if (!payload || !payload.data.clusterDirectory) return null;
      return payload.data.clusterDirectory.memberCount === 1
        && payload.data.clusterDirectory.ports.length === 1
        && payload.data.presenceDirectory.targets === 0
        && payload.data.presenceDirectory.ready === true
        ? payload : null;
    }, 10000, 'expired cell removal');
    assert.strictEqual(remaining.data.clusterDirectory.ok, true);

    cells.push(startCell({
      root,
      cellId: 'cell-b',
      port: ports[6],
      httpsPort: ports[7],
      turnPort: ports[8],
      etcdUrl: etcd.url,
      secret,
      instanceId: 'cell-b-stable',
      users
    }));
    const replacement = await waitFor(async () => {
      const payload = await health(ports[6]);
      return payload && payload.data.clusterDirectory
        && payload.data.clusterDirectory.registered === true
        ? payload : null;
    }, 10000, 'replacement cell registration');
    const replacementInstance =
      replacement.data.clusterDirectory.instanceId;
    assert.ok(
      replacement.data.clusterDirectory.epoch > originalEpoch,
      'replacement must receive a higher epoch'
    );
    const converged = await waitFor(async () => {
      const payload = await health(ports[0]);
      const directory = payload && payload.data.presenceDirectory;
      const instance = directory && directory.instances
        && directory.instances.find((row) => row.key === 'cell-b:0');
      return payload
        && payload.data.clusterDirectory.memberCount === 2
        && directory.targets === 1
        && directory.ready === true
        && instance
        && instance.instanceId === replacementInstance
        ? payload : null;
    }, 15000, 'replacement presence convergence');
    assert.strictEqual(
      converged.data.presenceDirectory.instances[0].relayPort,
      ports[6]
    );
    sockets.push(await connectUser(ports[6], 'u_process_b', secret));
    await waitFor(async () => {
      const payload = await health(ports[0]);
      return payload && payload.data.presenceDirectory
        && payload.data.presenceDirectory.onlineUsers === 1
        ? payload : null;
    }, 10000, 'replacement websocket presence');

    const drainResponse = await fetch(
      'http://127.0.0.1:' + ports[6] + '/__shard/drain',
      {
        method: 'POST',
        headers: { 'X-Shard-Relay': secret }
      }
    );
    assert.strictEqual(drainResponse.status, 200);
    await waitFor(async () => cells[2].child.exitCode != null, 5000,
      'draining cell exit');
    await waitFor(async () => {
      const payload = await health(ports[0]);
      return payload
        && payload.data.clusterDirectory.memberCount === 1
        && payload.data.presenceDirectory.targets === 0
        && payload.data.presenceDirectory.onlineUsers === 0
        ? payload : null;
    }, 10000, 'draining cell removal');
    console.log('cluster-cell-etcd-process: passed');
  } finally {
    sockets.forEach((socket) => {
      try { socket.close(); } catch (_) { /* best effort */ }
    });
    for (const cell of cells) {
      if (cell.child.exitCode == null) {
        cell.child.kill('SIGTERM');
      }
    }
    await new Promise((resolve) => setTimeout(resolve, 500));
    await new Promise((resolve) => etcd.server.close(resolve));
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
