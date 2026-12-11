'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const https = require('https');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn, spawnSync } = require('child_process');

const ROOT = path.resolve(__dirname, '..', '..');
const PROXY = path.join(ROOT, 'server', 'tools', 'dual-cell-tls-proxy.js');

function freePort() {
  return new Promise((resolve, reject) => {
    const server = net.createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const port = server.address().port;
      server.close(() => resolve(port));
    });
  });
}

function healthServer(onUpgrade) {
  const server = http.createServer((req, res) => {
    if (req.url === '/api/health') {
      res.writeHead(200, { 'content-type': 'application/json' });
      res.end('{"ok":true}');
      return;
    }
    res.writeHead(404);
    res.end();
  });
  server.on('upgrade', onUpgrade);
  return server;
}

function listen(server, port) {
  return new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(port, '127.0.0.1', resolve);
  });
}

function upgradeThroughProxy(port) {
  return new Promise((resolve, reject) => {
    const started = Date.now();
    const key = crypto.randomBytes(16).toString('base64');
    const request = https.request({
      host: '127.0.0.1',
      port,
      path: '/?token=not-a-real-token',
      method: 'GET',
      rejectUnauthorized: false,
      headers: {
        Connection: 'Upgrade',
        Upgrade: 'websocket',
        'Sec-WebSocket-Key': key,
        'Sec-WebSocket-Version': '13'
      }
    });
    request.setTimeout(4000, () => request.destroy(new Error('proxy timeout')));
    request.on('upgrade', (response, socket) => {
      socket.destroy();
      resolve({
        elapsed: Date.now() - started,
        status: response.statusCode,
        backend: String(response.headers['x-test-backend'] || '')
      });
    });
    request.on('response', (response) => {
      response.resume();
      reject(new Error('expected 101, got ' + response.statusCode));
    });
    request.on('error', reject);
    request.end();
  });
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-proxy-failover-'));
  const cert = path.join(root, 'cert.pem');
  const key = path.join(root, 'key.pem');
  const windowsOpenSSL = 'C:\\Program Files\\Git\\mingw64\\bin\\openssl.exe';
  const openssl = process.env.OPENSSL_BIN
    || (process.platform === 'win32' && fs.existsSync(windowsOpenSSL)
      ? windowsOpenSSL
      : 'openssl');
  const generated = spawnSync(openssl, [
    'req', '-x509', '-newkey', 'rsa:2048', '-nodes',
    '-keyout', key, '-out', cert, '-sha256', '-days', '1',
    '-subj', '/CN=localhost'
  ], { encoding: 'utf8' });
  if (generated.status !== 0) {
    throw new Error(generated.stderr || generated.stdout || 'openssl failed');
  }

  const primaryPort = await freePort();
  const secondaryPort = await freePort();
  const proxyPort = await freePort();
  let primaryAttempts = 0;
  let secondaryAttempts = 0;

  const primary = healthServer(() => {
    primaryAttempts += 1;
    // Simulate the production failure: the backend never answers the upgrade.
  });
  const secondary = healthServer((req, socket) => {
    secondaryAttempts += 1;
    const accept = crypto.createHash('sha1')
      .update(String(req.headers['sec-websocket-key'])
        + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11')
      .digest('base64');
    socket.write(
      'HTTP/1.1 101 Switching Protocols\r\n'
      + 'Upgrade: websocket\r\n'
      + 'Connection: Upgrade\r\n'
      + 'Sec-WebSocket-Accept: ' + accept + '\r\n'
      + 'X-Test-Backend: secondary\r\n\r\n'
    );
  });

  await listen(primary, primaryPort);
  await listen(secondary, secondaryPort);

  const proxy = spawn(process.execPath, [PROXY], {
    cwd: ROOT,
    env: Object.assign({}, process.env, {
      TLS_PORT: String(proxyPort),
      TLS_CERT: cert,
      TLS_KEY: key,
      SHARD_COUNT: '2',
      SHARD_OWNER_PORTS: primaryPort + ',' + secondaryPort,
      TLS_BACKEND_HEALTH_INTERVAL_MS: '250',
      TLS_BACKEND_HEALTH_TIMEOUT_MS: '250',
      TLS_UPGRADE_ATTEMPT_TIMEOUT_MS: '500',
      TLS_UPGRADE_COOLDOWN_MS: '1000'
    }),
    stdio: ['ignore', 'pipe', 'pipe']
  });

  try {
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error('proxy start timeout')), 4000);
      proxy.once('error', reject);
      proxy.stdout.on('data', (chunk) => {
        if (String(chunk).includes('dual-cell-tls-proxy')) {
          clearTimeout(timer);
          resolve();
        }
      });
    });
    const result = await upgradeThroughProxy(proxyPort);
    assert.strictEqual(result.status, 101);
    assert.strictEqual(result.backend, 'secondary');
    assert.strictEqual(primaryAttempts, 1);
    assert.strictEqual(secondaryAttempts, 1);
    assert.ok(result.elapsed < 2000, 'fallback handshake took too long: ' + result.elapsed);
    console.log('dual-cell-tls-proxy-failover: passed');
  } finally {
    proxy.kill('SIGTERM');
    primary.close();
    secondary.close();
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
