'use strict';

const assert = require('assert');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-cluster-smoke-'));
let port = 0;
let child = null;
let output = '';

function availablePort() {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const assigned = server.address().port;
      server.close(() => resolve(assigned));
    });
  });
}

function startServer() {
  child = spawn(process.execPath, [path.join(__dirname, '..', 'server.js')], {
    cwd: path.join(__dirname, '..', '..'),
    env: Object.assign({}, process.env, {
      DATA_DIR: path.join(root, 'data'),
      PORT: String(port),
      HOST: '127.0.0.1',
      HTTPS_PORT: String(port + 1000),
      TURN_PORT: String(port + 2000),
      CHRIS_LOCAL_ONLY: '1',
      DISABLE_STARTUP_BOT_BACKFILL: '1',
      WARM_CHATS: '0',
      CLUSTER_CELL_REGISTRY: 'off'
    }),
    stdio: ['ignore', 'pipe', 'pipe']
  });
  child.stdout.on('data', (chunk) => { output += chunk.toString(); });
  child.stderr.on('data', (chunk) => { output += chunk.toString(); });
}

async function waitForHealth() {
  for (let attempt = 0; attempt < 80; attempt += 1) {
    if (child.exitCode != null) {
      throw new Error('server exited before health check\n' + output);
    }
    try {
      const response = await fetch('http://127.0.0.1:' + port + '/api/health', {
        signal: AbortSignal.timeout(1000)
      });
      if (response.ok) return response.json();
    } catch (_) {
      // Retry while startup migration and indexes settle.
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error('server health timeout\n' + output);
}

async function main() {
  try {
    port = await availablePort();
    startServer();
    const payload = await waitForHealth();
    assert.strictEqual(payload.ok, true);
    assert.strictEqual(Number(payload.data.port), port);
    assert.strictEqual(payload.data.clusterDirectory, null);
    assert.strictEqual(payload.data.readiness.ready, true);
    console.log('server-cluster-smoke: passed');
  } finally {
    if (child) {
      child.kill('SIGTERM');
      await new Promise((resolve) => {
        const timer = setTimeout(resolve, 3000);
        child.once('exit', () => {
          clearTimeout(timer);
          resolve();
        });
      });
    }
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
