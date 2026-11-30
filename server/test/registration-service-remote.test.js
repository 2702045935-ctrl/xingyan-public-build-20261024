'use strict';

const assert = require('assert');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { RemoteRegistrationAuthority } = require('../lib/registration-authority');

const SERVER_DIR = path.resolve(__dirname, '..');

function freePort() {
  return new Promise((resolve, reject) => {
    const socket = net.createServer();
    socket.once('error', reject);
    socket.listen(0, '127.0.0.1', () => {
      const port = socket.address().port;
      socket.close(() => resolve(port));
    });
  });
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-registration-service-'));
  const port = await freePort();
  const logs = [];
  let child;
  try {
    fs.writeFileSync(path.join(dataDir, 'secret.key'), 'registration-service-secret\n');
    child = spawn(process.execPath, ['registration-service.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        REGISTRATION_HOST: '127.0.0.1',
        REGISTRATION_PORT: String(port),
        REGISTRATION_WORKERS: '3',
        REGISTRATION_AUTHORITY_KEY: 'local-test-key'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));

    const baseUrl = 'http://127.0.0.1:' + port;
    let ready = false;
    for (let attempt = 0; attempt < 200; attempt += 1) {
      if (child.exitCode !== null) throw new Error(logs.join(''));
      try {
        if ((await fetch(baseUrl + '/health')).ok) {
          ready = true;
          break;
        }
      } catch (_) {}
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    assert.equal(ready, true, 'registration service start timeout');

    const authority = new RemoteRegistrationAuthority({
      baseUrl,
      key: 'local-test-key'
    });
    const results = await Promise.all(Array.from({ length: 30 }, () =>
      authority.call('register-legacy', {
        username: 'remote_state',
        nickname: 'Remote state',
        password: 'test123456',
        requestKey: 'remote-request'
      })
    ));
    assert.equal(new Set(results.map((row) => row.user.id)).size, 1);

    console.log(JSON.stringify({
      remoteRequests: results.length,
      remoteAccounts: 1,
      isolatedService: true
    }));
    console.log('registration-service-remote: passed');
  } finally {
    if (child && child.exitCode === null) child.kill();
    await new Promise((resolve) => setTimeout(resolve, 200));
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
