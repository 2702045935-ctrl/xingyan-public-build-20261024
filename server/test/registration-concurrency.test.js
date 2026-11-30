'use strict';

const assert = require('assert');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { DatabaseSync } = require('node:sqlite');

const SERVER_DIR = path.resolve(__dirname, '..');
const PRELOADED_USERS = 1000;
const REGISTRATIONS = 200;
const CONCURRENCY = 100;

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

function percentile(values, percent) {
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.min(sorted.length - 1, Math.ceil(sorted.length * percent / 100) - 1)] || 0;
}

async function call(base, method, route, body, ip) {
  const headers = { 'x-device-kind': 'phone' };
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (ip) headers['x-forwarded-for'] = ip;
  const response = await fetch(base + route, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let payload = {};
  try { payload = text ? JSON.parse(text) : {}; } catch (_) {}
  return {
    status: response.status,
    data: payload && payload.data !== undefined ? payload.data : payload
  };
}

function registrationBody(username) {
  return {
    username,
    nickname: username,
    password: 'test123456',
    phone: '',
    quick: true,
    captchaId: '',
    captcha: ''
  };
}

async function waitForServer(base, child, logs) {
  for (let i = 0; i < 300; i += 1) {
    if (child.exitCode !== null) throw new Error(logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('server start timeout');
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-register-concurrency-'));
  const port = await freePort();
  const turnPort = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  let child;

  try {
    const preloaded = Array.from({ length: PRELOADED_USERS }, (_, index) => ({
      id: 'u_preload_' + index,
      username: 'preload_' + index,
      nickname: 'Preload ' + index,
      avatar: '',
      bio: '',
      phone: '',
      gender: 'secret',
      balance: 0,
      transferLimit: 20000,
      salt: '00',
      passwordHash: '00',
      favorites: [],
      createdAt: '2026-01-01T00:00:00.000Z',
      tokenVersion: 0,
      phoneSession: 0
    }));
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({ users: preloaded }));
    fs.writeFileSync(path.join(dataDir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dataDir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));

    const serverEnv = Object.assign({}, process.env, {
      DATA_DIR: dataDir,
      PORT: String(port),
      TURN_PORT: String(turnPort),
      CHRIS_LOCAL_ONLY: '1',
      AML_RUNTIME_ENABLED: '0',
      DISABLE_STARTUP_BOT_BACKFILL: '1',
      DISABLE_WELCOME_PROVISIONING: '1',
      USERS_SAVE_BATCH_MS: '32',
      REGISTRATION_WORKERS: '4'
    });
    const launchServer = () => {
      const processHandle = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: serverEnv,
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
      });
      processHandle.stdout.on('data', (chunk) => logs.push(chunk.toString()));
      processHandle.stderr.on('data', (chunk) => logs.push(chunk.toString()));
      return processHandle;
    };
    child = launchServer();
    await waitForServer(base, child, logs);

    let next = 0;
    const latencies = [];
    const responses = [];
    const startedAt = performance.now();
    async function worker() {
      while (true) {
        const index = next;
        next += 1;
        if (index >= REGISTRATIONS) return;
        const username = 'burst_' + index;
        const requestStartedAt = performance.now();
        const response = await call(base, 'POST', '/api/register',
          registrationBody(username), '10.' + (index >> 8) + '.' + (index & 255) + '.1');
        latencies.push(performance.now() - requestStartedAt);
        responses.push({ username, response });
      }
    }
    await Promise.all(Array.from({ length: CONCURRENCY }, worker));
    const elapsedMs = Math.round(performance.now() - startedAt);
    assert.equal(responses.length, REGISTRATIONS);
    assert.ok(responses.every((row) => row.response.status === 200),
      JSON.stringify(responses.filter((row) => row.response.status !== 200).slice(0, 5)));

    const registrationDb = new DatabaseSync(
      path.join(dataDir, 'registration-authority.sqlite'),
      { readOnly: true }
    );
    const storedJson = registrationDb.prepare(`
      SELECT user_json FROM registered_accounts ORDER BY created_at ASC
    `).all();
    const states = registrationDb.prepare(`
      SELECT state, COUNT(*) AS count FROM registration_requests GROUP BY state
    `).all();
    registrationDb.close();
    const stored = storedJson.map((row) => JSON.parse(row.user_json));
    assert.equal(stored.length, REGISTRATIONS);
    assert.equal(new Set(stored.map((user) => user.id)).size, stored.length);
    assert.equal(new Set(stored.map((user) => user.username)).size, stored.length);
    assert.ok(states.some((row) => row.state === 'active' && row.count >= REGISTRATIONS));

    const duplicateUsername = 'race_same_name';
    const duplicate = await Promise.all([
      call(base, 'POST', '/api/register', registrationBody(duplicateUsername), '10.250.0.1'),
      call(base, 'POST', '/api/register', registrationBody(duplicateUsername), '10.250.0.2')
    ]);
    assert.deepEqual(duplicate.map((row) => row.status).sort(), [200, 409]);

    const stateRequestId = 'state-machine-replay';
    const replays = await Promise.all(Array.from({ length: 20 }, (_, index) =>
      call(base, 'POST', '/api/register', Object.assign(
        registrationBody('state_replay'),
        { requestId: stateRequestId }
      ), '10.251.0.' + (index + 1))
    ));
    assert.ok(replays.every((row) => row.status === 200), JSON.stringify(replays.slice(0, 5)));
    assert.equal(new Set(replays.map((row) => row.data.user.id)).size, 1);

    const phone = '13800009999';
    const codeResult = await call(base, 'POST', '/api/login/phone-code',
      { phone, register: true }, '10.250.1.1');
    assert.equal(codeResult.status, 200, JSON.stringify(codeResult.data));
    const code = String(codeResult.data.devCode || '');
    assert.match(code, /^\d{6}$/);
    const first = await call(base, 'POST', '/api/login/phone',
      { phone, code, register: true }, '10.250.1.1');
    const replay = await call(base, 'POST', '/api/login/phone',
      { phone, code, register: true }, '10.250.1.2');
    assert.equal(first.status, 200, JSON.stringify(first.data));
    assert.equal(replay.status, 200, JSON.stringify(replay.data));
    assert.equal(first.data.created, true);
    assert.equal(replay.data.replayed, true);
    assert.equal(replay.data.user.id, first.data.user.id);

    child.kill();
    await new Promise((resolve) => child.once('exit', resolve));
    child = launchServer();
    await waitForServer(base, child, logs);
    const recoveredLogin = await call(base, 'POST', '/api/login',
      { username: 'burst_0', password: 'test123456' }, '10.252.0.1');
    assert.equal(recoveredLogin.status, 200, JSON.stringify(recoveredLogin.data));
    assert.equal(recoveredLogin.data.user.username, 'burst_0');

    console.log(JSON.stringify({
      registrations: REGISTRATIONS,
      concurrency: CONCURRENCY,
      elapsedMs,
      successPerSecond: Number((REGISTRATIONS * 1000 / elapsedMs).toFixed(1)),
      p50Ms: Math.round(percentile(latencies, 50)),
      p95Ms: Math.round(percentile(latencies, 95)),
      p99Ms: Math.round(percentile(latencies, 99)),
      duplicateUsername,
      phoneReplay: true,
      restartRecovery: true
    }));
    console.log('registration-concurrency: passed');
  } finally {
    if (child && child.exitCode === null) child.kill();
    await new Promise((resolve) => setTimeout(resolve, 150));
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
