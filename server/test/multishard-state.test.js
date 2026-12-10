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
const PAY_PASSWORD = '123456';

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

function makeUser(id, username, nickname, balance) {
  const salt = crypto.randomBytes(16).toString('hex');
  const paySalt = crypto.randomBytes(16).toString('hex');
  return {
    id,
    username,
    nickname,
    avatar: 'https://example.invalid/' + username + '.png',
    bio: '',
    phone: '',
    gender: 'secret',
    balance,
    salt,
    passwordHash: crypto.scryptSync(PASSWORD, salt, 64).toString('hex'),
    paySalt,
    payPasswordHash: crypto.scryptSync(PAY_PASSWORD, paySalt, 64).toString('hex'),
    realName: nickname,
    realNameVerified: true,
    idCardHash: crypto.createHash('sha256').update('multishard:' + id).digest('hex'),
    idCardMask: '110105********' + id.slice(-4).padStart(4, '0'),
    idCardVerifiedAt: new Date(Date.now() - 86400000).toISOString(),
    createdAt: new Date(Date.now() - 86400000).toISOString(),
    tokenVersion: 0,
    phoneSession: 0
  };
}

async function call(base, method, endpoint, body, cookie) {
  const headers = { 'x-device-kind': 'desktop' };
  if (cookie) headers.Cookie = cookie;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + endpoint, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let envelope = {};
  try { envelope = text ? JSON.parse(text) : {}; } catch (_) { envelope = { raw: text }; }
  return {
    status: response.status,
    data: envelope && envelope.data !== undefined ? envelope.data : envelope,
    headers: response.headers
  };
}

function cookieOf(response) {
  const raw = response.headers.getSetCookie
    ? response.headers.getSetCookie()[0]
    : response.headers.get('set-cookie') || '';
  return raw.split(';')[0];
}

async function login(base, username) {
  const response = await call(base, 'POST', '/api/login', { username, password: PASSWORD });
  assert.strictEqual(response.status, 200, JSON.stringify(response.data));
  const cookie = cookieOf(response);
  assert.ok(cookie);
  return { cookie, user: response.data.user };
}

async function waitForHealth(base, child, logs) {
  for (let i = 0; i < 160; i += 1) {
    if (child.exitCode !== null) throw new Error('测试服务提前退出：\n' + logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return;
    } catch (_) { /* starting */ }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('测试服务启动超时：\n' + logs.join(''));
}

async function startServer(dataDir, port, turnPort) {
  const logs = [];
  const child = spawn(process.execPath, ['server.js'], {
    cwd: SERVER_DIR,
    env: Object.assign({}, process.env, {
      DATA_DIR: dataDir,
      PORT: String(port),
      TURN_PORT: String(turnPort),
      CHRIS_LOCAL_ONLY: '1',
      AML_RUNTIME_ENABLED: '0',
      ADMIN_PASSWORD: 'multishard-test-admin'
    }),
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true
  });
  child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
  child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
  const base = 'http://127.0.0.1:' + port;
  await waitForHealth(base, child, logs);
  return { child, logs, base };
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-multishard-state-'));
  const portA = await freePort();
  const portB = await freePort();
  const turnA = await freePort();
  const turnB = await freePort();
  let a;
  let b;

  try {
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
      users: [
        makeUser('u_shard_alice', 'shard_alice', 'Alice', 1000),
        makeUser('u_shard_bob', 'shard_bob', 'Bob', 0)
      ]
    }));
    fs.writeFileSync(path.join(dataDir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dataDir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));

    a = await startServer(dataDir, portA, turnA);
    b = await startServer(dataDir, portB, turnB);
    const relaySecret = fs.readFileSync(path.join(dataDir, 'secret.key'), 'utf8').trim();

    const alice = await login(a.base, 'shard_alice');
    const bob = await login(b.base, 'shard_bob');

    let response = await call(a.base, 'POST', '/api/friends/request', {
      username: 'shard_bob'
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(b.base, 'GET', '/api/contacts', undefined, bob.cookie);
    const request = (response.data.incoming || [])[0];
    assert.ok(request && request.requestId);
    response = await call(b.base, 'POST', '/api/friends/respond', {
      requestId: request.requestId,
      accept: true
    }, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));

    response = await call(a.base, 'GET', '/api/contacts', undefined, alice.cookie);
    assert.ok((response.data.friends || []).some((u) => u.id === bob.user.id));

    response = await call(a.base, 'POST', '/api/chats/direct', {
      userId: bob.user.id
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const deletedFriendChatId = response.data.chat.id;

    response = await call(a.base, 'POST', '/api/friends/remove', {
      userId: bob.user.id
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(b.base, 'GET', '/api/contacts', undefined, bob.cookie);
    assert.ok((response.data.friends || []).some((u) => u.id === alice.user.id),
      'unilateral delete must retain the peer direction on another shard: '
        + JSON.stringify(response.data));
    response = await call(b.base, 'GET',
      '/api/chats/' + deletedFriendChatId + '/messages?limit=100',
      undefined, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.messages || []).some((message) =>
      message.relation && message.relation.action === 'friend_removed'),
    'deleting a friend must not notify the other side with a relation message');
    response = await call(b.base, 'POST',
      '/api/chats/' + deletedFriendChatId + '/messages',
      { kind: 'text', content: 'deleted friend must not bypass send guard on another shard' },
      bob.cookie);
    assert.ok([403, 422].includes(response.status),
      'deleted friend send guard must follow the relationship tombstone across shards: '
        + JSON.stringify(response.data));

    response = await call(b.base, 'POST', '/api/friends/request', {
      username: 'shard_alice',
      message: '对方删除后反向添加'
    }, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const readdResponse = response.data;
    assert.ok(readdResponse.requestId,
      'the peer must be able to add back after the other side deletes: '
        + JSON.stringify(readdResponse));
    response = await call(a.base, 'GET', '/api/contacts', undefined, alice.cookie);
    const readdRequest = (response.data.incoming || [])[0];
    const relationshipDb = new DatabaseSync(
      path.join(dataDir, 'relationship-state.sqlite'),
      { readOnly: true }
    );
    const requestStates = relationshipDb.prepare(`
      SELECT id, from_id, to_id, state, note FROM relationship_requests
      WHERE from_id = ? OR to_id = ?
    `).all(alice.user.id, bob.user.id);
    relationshipDb.close();
    assert.ok(readdRequest && readdRequest.requestId,
      'the deleted side must receive the peer re-add request: '
        + JSON.stringify({ contacts: response.data, requestStates }));
    response = await call(a.base, 'POST', '/api/friends/respond', {
      requestId: readdRequest.requestId,
      accept: true
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));

    response = await call(a.base, 'POST', '/api/chats/direct', { userId: bob.user.id }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const directId = response.data.chat.id;
    response = await call(a.base, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '重新添加后主动方跨分片可以发送' },
      alice.cookie);
    assert.strictEqual(response.status, 200,
      '重新添加好友后主动方仍被跨分片发送守卫拦截：' + JSON.stringify(response.data));
    await fetch(b.base + '/__shard/relay', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Shard-Relay': relaySecret
      },
      body: JSON.stringify({
        userId: bob.user.id,
        payload: { type: 'message', chatId: directId }
      })
    });
    response = await call(b.base, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '重新添加后接受方跨分片可以发送' },
      bob.cookie);
    assert.strictEqual(response.status, 200,
      '重新添加好友后接受方仍被跨分片发送守卫拦截：' + JSON.stringify(response.data));

    response = await call(a.base, 'POST', '/api/friends/meta', {
      userId: bob.user.id,
      block: true,
      requestId: 'multishard-block-bob'
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    let peerMeta = null;
    for (let attempt = 0; attempt < 40; attempt += 1) {
      response = await call(b.base, 'GET',
        '/api/friends/meta?userId=' + alice.user.id,
        undefined, bob.cookie);
      assert.strictEqual(response.status, 200, JSON.stringify(response.data));
      peerMeta = response.data;
      if (peerMeta && peerMeta.blockedMe === true) break;
      await new Promise((resolve) => setTimeout(resolve, 50));
    }
    assert.strictEqual(peerMeta && peerMeta.blockedMe, true,
      'block state must replicate before the peer can send: '
        + JSON.stringify(peerMeta));
    response = await call(b.base, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '拉黑后必须被跨分片发送守卫拒绝' },
      bob.cookie);
    assert.ok([403, 422].includes(response.status),
      'blocked peer send must be rejected across shards: '
        + JSON.stringify(response.data));
    response = await call(a.base, 'GET', '/api/friends/blocklist',
      undefined, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.ok((response.data.users || []).some((row) => row.id === bob.user.id),
      'blocklist must expose the authoritative blocked peer');
    response = await call(a.base, 'POST', '/api/friends/meta', {
      userId: bob.user.id,
      block: false,
      requestId: 'multishard-unblock-bob'
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    for (let attempt = 0; attempt < 40; attempt += 1) {
      response = await call(b.base, 'GET',
        '/api/friends/meta?userId=' + alice.user.id,
        undefined, bob.cookie);
      assert.strictEqual(response.status, 200, JSON.stringify(response.data));
      peerMeta = response.data;
      if (peerMeta && peerMeta.blockedMe === false) break;
      await new Promise((resolve) => setTimeout(resolve, 50));
    }
    assert.strictEqual(peerMeta && peerMeta.blockedMe, false,
      'unblock state must replicate to the peer: ' + JSON.stringify(peerMeta));

    await fetch(a.base + '/__shard/relay', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Shard-Relay': relaySecret
      },
      body: JSON.stringify({
        userId: alice.user.id,
        payload: { type: 'message', chatId: directId }
      })
    });

    response = await call(a.base, 'DELETE', '/api/chats/' + directId, undefined, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(b.base, 'GET', '/api/chats', undefined, alice.cookie);
    assert.ok(!(response.data.chats || []).some((chat) => chat.id === directId),
      'hidden chat must stay hidden on another shard');

    response = await call(a.base, 'POST', '/api/chats/group', {
      name: '跨分片解散群',
      memberIds: [bob.user.id]
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const groupId = response.data.chat.id;
    response = await call(a.base, 'POST', '/api/chats/' + groupId + '/kick', {
      userId: bob.user.id
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(b.base, 'GET', '/api/chats', undefined, bob.cookie);
    assert.ok(!(response.data.chats || []).some((chat) => chat.id === groupId),
      'kicked member must lose the group on another shard');

    response = await call(a.base, 'POST', '/api/chats/group', {
      name: '跨分片解散群二',
      memberIds: [bob.user.id]
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const dismissId = response.data.chat.id;
    response = await call(a.base, 'POST', '/api/chats/' + dismissId + '/dismiss', {}, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(b.base, 'GET', '/api/chats', undefined, bob.cookie);
    assert.ok(!(response.data.chats || []).some((chat) => chat.id === dismissId),
      'dismissed group must disappear on another shard');

    response = await call(a.base, 'POST', '/api/moments', {
      content: '跨分片生活圈测试',
      images: []
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const momentId = response.data.moment.id;
    response = await call(b.base, 'GET', '/api/moments?limit=20', undefined, bob.cookie);
    assert.ok((response.data.moments || []).some((m) => m.id === momentId),
      'new moment must be visible on another shard');
    response = await call(b.base, 'POST', '/api/moments/' + momentId + '/comments', {
      content: '跨分片评论'
    }, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(a.base, 'GET', '/api/moments?limit=20', undefined, alice.cookie);
    const moment = (response.data.moments || []).find((m) => m.id === momentId);
    assert.ok((moment.comments || []).some((c) => c.content === '跨分片评论'),
      'comment must be visible on another shard: ' + JSON.stringify(moment));

    response = await call(b.base, 'POST', '/api/moments/' + momentId + '/like', {}, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(a.base, 'GET', '/api/moments?limit=20', undefined, alice.cookie);
    const liked = (response.data.moments || []).find((m) => m.id === momentId);
    const like = (liked.likes || []).find((row) => row.userId === bob.user.id);
    assert.ok(like && like.avatar, 'like response must include the liker avatar');

    response = await call(b.base, 'GET',
      '/api/chats/' + directId + '/messages?limit=50', undefined, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.messages || []).some((m) => m.kind === 'transfer'));
    response = await call(b.base, 'POST',
      '/api/chats/' + directId + '/read', {}, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    response = await call(a.base, 'POST', '/api/pay/transfer', {
      chatId: directId,
      amount: 10,
      password: PAY_PASSWORD,
      requestId: 'multishard_claim_1',
      note: '跨分片收款'
    }, alice.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const transferId = response.data.transfer.id;
    const relay = await fetch(b.base + '/__shard/relay', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Shard-Relay': relaySecret
      },
      body: JSON.stringify({
        userId: bob.user.id,
        payload: { type: 'message', chatId: directId }
      })
    });
    assert.strictEqual(relay.status, 200, await relay.text());
    response = await call(b.base, 'GET',
      '/api/chats/' + directId + '/messages?limit=50', undefined, bob.cookie);
    assert.ok((response.data.messages || []).some((m) =>
      m.kind === 'transfer' && JSON.parse(m.content).id === transferId),
    'transfer card must invalidate the recipient shard message cache');
    response = await call(b.base, 'GET', '/api/chats', undefined, bob.cookie);
    const transferChat = (response.data.chats || []).find((chat) => chat.id === directId);
    assert.ok(transferChat && transferChat.unread > 0,
      'incoming transfer must produce an unread badge on the recipient shard');
    assert.strictEqual(transferChat.lastMessage.kind, 'transfer');
    response = await call(b.base, 'POST', '/api/transfers/' + transferId + '/claim', {}, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const firstBalance = Number(response.data.balance);
    response = await call(b.base, 'POST', '/api/transfers/' + transferId + '/claim', {}, bob.cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual(response.data.alreadyReceived, true);
    assert.strictEqual(Number(response.data.balance), firstBalance);

    console.log('multishard-state: passed');
  } finally {
    if (a && a.child.exitCode === null) a.child.kill();
    if (b && b.child.exitCode === null) b.child.kill();
    await new Promise((resolve) => setTimeout(resolve, 200));
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
