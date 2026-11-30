'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { DatabaseSync } = require('node:sqlite');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'test123456';
const ALICE = 'u_relationship_alice';
const BOB = 'u_relationship_bob';
const CHAT_ID = 'c_relationship_direct';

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

function user(id, username, nickname) {
  const salt = crypto.randomBytes(16).toString('hex');
  return {
    id,
    username,
    nickname,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 0,
    transferLimit: 20000,
    salt,
    passwordHash: crypto.scryptSync(PASSWORD, salt, 64).toString('hex'),
    createdAt: new Date().toISOString(),
    tokenVersion: 0,
    phoneSession: 0
  };
}

async function call(base, cookie, method, route, body) {
  const headers = { 'x-device-kind': 'desktop' };
  if (cookie) headers.Cookie = cookie;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + route, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let envelope = {};
  try { envelope = text ? JSON.parse(text) : {}; } catch (_) {}
  return {
    status: response.status,
    data: envelope && envelope.data !== undefined ? envelope.data : envelope,
    headers: response.headers
  };
}

async function login(base, username) {
  const response = await call(base, '', 'POST', '/api/login', {
    username,
    password: PASSWORD
  });
  assert.equal(response.status, 200, JSON.stringify(response.data));
  const cookie = (response.headers.getSetCookie
    ? response.headers.getSetCookie()[0]
    : response.headers.get('set-cookie') || '').split(';')[0];
  assert.ok(cookie);
  return cookie;
}

async function contacts(base, cookie) {
  const response = await call(base, cookie, 'GET', '/api/contacts');
  assert.equal(response.status, 200, JSON.stringify(response.data));
  return response.data;
}

async function waitForHealth(base, child, logs) {
  for (let attempt = 0; attempt < 200; attempt += 1) {
    if (child.exitCode !== null) throw new Error(logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) {}
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('server start timeout');
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-relationship-state-'));
  const port = await freePort();
  const turnPort = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  let child;
  try {
    fs.mkdirSync(path.join(dataDir, 'messages'), { recursive: true });
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
      users: [
        user(ALICE, 'relationship_alice', 'Alice'),
        user(BOB, 'relationship_bob', 'Bob')
      ]
    }));
    fs.writeFileSync(path.join(dataDir, 'friendships.json'), JSON.stringify({
      friendships: [{
        id: 'f_relationship',
        fromId: ALICE,
        toId: BOB,
        status: 'accepted',
        createdAt: new Date().toISOString(),
        respondedAt: new Date().toISOString()
      }]
    }));
    fs.writeFileSync(path.join(dataDir, 'chats.json'), JSON.stringify({
      chats: [{
        id: CHAT_ID,
        type: 'direct',
        name: '',
        avatar: '',
        memberIds: [ALICE, BOB],
        ownerId: ALICE,
        seq: 0,
        createdAt: new Date().toISOString()
      }]
    }));
    fs.writeFileSync(path.join(dataDir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dataDir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));
    fs.writeFileSync(path.join(dataDir, 'im.json'), JSON.stringify({ allowStranger: false }));

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        PORT: String(port),
        TURN_PORT: String(turnPort),
        CHRIS_LOCAL_ONLY: '1',
        AML_RUNTIME_ENABLED: '0',
        DISABLE_STARTUP_BOT_BACKFILL: '1',
        DISABLE_WELCOME_PROVISIONING: '1'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitForHealth(base, child, logs);

    const alice = await login(base, 'relationship_alice');
    const bob = await login(base, 'relationship_bob');
    let aliceContacts = await contacts(base, alice);
    let bobContacts = await contacts(base, bob);
    assert.ok((aliceContacts.friends || []).some((row) => row.id === BOB));
    assert.ok((bobContacts.friends || []).some((row) => row.id === ALICE));

    let response = await call(base, alice, 'POST', '/api/friends/remove', {
      userId: BOB,
      requestId: 'delete-once'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const repeatedDelete = await call(base, alice, 'POST', '/api/friends/remove', {
      userId: BOB,
      requestId: 'delete-once'
    });
    assert.equal(repeatedDelete.status, 200, JSON.stringify(repeatedDelete.data));
    let stateDb = new DatabaseSync(
      path.join(dataDir, 'relationship-state.sqlite'),
      { readOnly: true }
    );
    let aliceEdge = stateDb.prepare(`
      SELECT friend_state, friend_version FROM relationship_edges
      WHERE owner_id = ? AND peer_id = ?
    `).get(ALICE, BOB);
    const deletedVersion = Number(aliceEdge.friend_version);
    stateDb.close();
    assert.equal(aliceEdge.friend_state, 'deleted');
    aliceContacts = await contacts(base, alice);
    bobContacts = await contacts(base, bob);
    assert.ok(!(aliceContacts.friends || []).some((row) => row.id === BOB),
      '删除方必须立即从通讯录移除');
    assert.ok((bobContacts.friends || []).some((row) => row.id === ALICE),
      '被删除方不能同步丢失好友');

    response = await call(base, bob, 'POST', `/api/chats/${CHAT_ID}/messages`, {
      kind: 'text',
      content: 'deleted recipient message'
    });
    assert.notEqual(response.status, 200,
      '被删除方消息必须被接收方关系状态拦截');

    response = await call(base, alice, 'POST', '/api/friends/meta', {
      userId: BOB,
      block: true,
      requestId: 'block-once'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const repeatedBlock = await call(base, alice, 'POST', '/api/friends/meta', {
      userId: BOB,
      block: true,
      requestId: 'block-once'
    });
    assert.equal(repeatedBlock.status, 200, JSON.stringify(repeatedBlock.data));
    stateDb = new DatabaseSync(
      path.join(dataDir, 'relationship-state.sqlite'),
      { readOnly: true }
    );
    aliceEdge = stateDb.prepare(`
      SELECT friend_state, friend_version, block_state, block_version
      FROM relationship_edges WHERE owner_id = ? AND peer_id = ?
    `).get(ALICE, BOB);
    stateDb.close();
    assert.equal(aliceEdge.friend_state, 'deleted');
    assert.equal(Number(aliceEdge.friend_version), deletedVersion);
    assert.equal(aliceEdge.block_state, 'blocked');
    response = await call(base, alice, 'GET', '/api/friends/meta?userId=' + BOB);
    assert.equal(response.data.meta.block, true);
    response = await call(base, alice, 'POST', '/api/friends/meta', {
      userId: BOB,
      block: false,
      requestId: 'unblock-once'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    aliceContacts = await contacts(base, alice);
    assert.ok(!(aliceContacts.friends || []).some((row) => row.id === BOB),
      '解除拉黑不能恢复已删除的好友关系');

    response = await call(base, alice, 'POST', '/api/friends/request', {
      userId: BOB,
      message: '重新添加'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(response.data.requestId);
    bobContacts = await contacts(base, bob);
    assert.ok((bobContacts.incoming || []).some((row) => row.id === ALICE));

    response = await call(base, bob, 'POST', '/api/friends/respond', {
      requestId: response.data.requestId,
      accept: true
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    aliceContacts = await contacts(base, alice);
    bobContacts = await contacts(base, bob);
    assert.ok((aliceContacts.friends || []).some((row) => row.id === BOB));
    assert.ok((bobContacts.friends || []).some((row) => row.id === ALICE));

    response = await call(base, bob, 'POST', `/api/chats/${CHAT_ID}/messages`, {
      kind: 'text',
      content: 'relationship restored'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));

    const sync = await call(base, alice, 'GET', '/api/relationships/sync?since=0');
    assert.equal(sync.status, 200, JSON.stringify(sync.data));
    assert.ok(Array.isArray(sync.data.changes) && sync.data.changes.length >= 4);
    assert.ok(sync.data.changes.every((row, index, rows) =>
      index === 0 || row.sequence > rows[index - 1].sequence));
    assert.ok(sync.data.changes.some((row) =>
      row.ownerId === ALICE && row.peerId === BOB
      && row.friendState === 'deleted'));
    assert.ok(sync.data.changes.some((row) =>
      row.ownerId === ALICE && row.peerId === BOB
      && row.blockState === 'blocked'));

    console.log(JSON.stringify({
      directionalDelete: true,
      peerRetainedFriend: true,
      blockIndependent: true,
      reAddVerification: true,
      messageAuthorization: true,
      cursorSync: true
    }));
    console.log('relationship-state: passed');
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
