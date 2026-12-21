'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { buildRoutePlan } = require('../lib/shard-route-plan');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'test123456';
const SECRET = crypto.randomBytes(32).toString('hex');

async function freeBase(count) {
  for (let base = 27000; base < 50000; base += 1) {
    const sockets = [];
    let ok = true;
    for (let index = 0; index < count; index += 1) {
      try {
        await new Promise((resolve, reject) => {
          const server = net.createServer();
          sockets.push(server);
          server.once('error', reject);
          server.listen(base + index * 100, '127.0.0.1', resolve);
        });
      } catch (_) {
        ok = false;
        break;
      }
    }
    await Promise.all(sockets.map((server) => new Promise((resolve) => server.close(resolve))));
    if (ok) return base;
  }
  throw new Error('no free shard port range');
}

function makeUser(id, username) {
  const salt = crypto.randomBytes(16).toString('hex');
  return {
    id,
    username,
    nickname: username,
    avatar: '',
    bio: '',
    phone: '',
    gender: 'secret',
    balance: 0,
    salt,
    passwordHash: crypto.scryptSync(PASSWORD, salt, 64).toString('hex'),
    createdAt: new Date().toISOString(),
    tokenVersion: 0,
    phoneSession: 0
  };
}

async function call(base, method, endpoint, body, cookie) {
  const headers = { 'x-device-kind': 'phone' };
  if (cookie) headers.Cookie = cookie;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + endpoint, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const payload = await response.json();
  return {
    status: response.status,
    data: payload && payload.data !== undefined ? payload.data : payload,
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
  return cookieOf(response);
}

async function waitForNotices(base, cookie, predicate, timeoutMs = 6000) {
  const deadline = Date.now() + timeoutMs;
  let latest = null;
  while (Date.now() < deadline) {
    const response = await call(base, 'GET', '/api/moments/notices', undefined, cookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    latest = response.data;
    if (predicate(latest)) return latest;
    await new Promise((resolve) => setTimeout(resolve, 120));
  }
  throw new Error('moment notices did not replicate: ' + JSON.stringify(latest));
}

function socketToken(userId) {
  const payload = Buffer.from(JSON.stringify({
    sub: userId,
    v: 0,
    exp: Date.now() + 60 * 60 * 1000,
    k: 'desktop'
  })).toString('base64url');
  const signature = crypto.createHmac('sha256', SECRET)
    .update(payload)
    .digest('base64url');
  return payload + '.' + signature;
}

async function connectSocket(base, user) {
  const socketUrl = base.replace(/^http/, 'ws')
    + '/?token=' + encodeURIComponent(socketToken(user.id));
  const socket = new WebSocket(socketUrl);
  const events = [];
  const waiters = [];

  function settleWaiters(event) {
    for (let index = waiters.length - 1; index >= 0; index -= 1) {
      const waiter = waiters[index];
      if (!waiter.predicate(event)) continue;
      clearTimeout(waiter.timer);
      waiters.splice(index, 1);
      waiter.resolve(event);
    }
  }

  socket.addEventListener('message', (message) => {
    let event;
    try {
      event = JSON.parse(String(message.data));
    } catch (_) {
      return;
    }
    events.push(event);
    settleWaiters(event);
  });

  let rejectReady = null;
  const ready = new Promise((resolve, reject) => {
    rejectReady = reject;
    const timer = setTimeout(() => reject(new Error('websocket ready timeout')), 10000);
    const waiter = (event) => event.type === 'ready';
    waiters.push({
      predicate: waiter,
      resolve: (event) => {
        clearTimeout(timer);
        resolve(event);
      },
      timer
    });
  });
  socket.addEventListener('error', () => {
    if (rejectReady) rejectReady(new Error('websocket connection failed'));
  });
  await ready;

  return {
    socket,
    waitFor(predicate, timeoutMs = 5000) {
      const existing = events.find(predicate);
      if (existing) return Promise.resolve(existing);
      return new Promise((resolve, reject) => {
        const timer = setTimeout(() => {
          const index = waiters.findIndex((row) => row.timer === timer);
          if (index >= 0) waiters.splice(index, 1);
          reject(new Error('websocket event timeout'));
        }, timeoutMs);
        waiters.push({ predicate, resolve, reject, timer });
      });
    }
  };
}

async function startShard(dir, port, basePort, shardId, routePlanFile, routePlanHash) {
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  const child = spawn(process.execPath, ['server.js'], {
    cwd: SERVER_DIR,
    env: Object.assign({}, process.env, {
      DATA_DIR: dir,
      PORT: String(port),
      SHARD_COUNT: '2',
      SHARD_ID: String(shardId),
      SHARD_BASE_PORT: String(basePort),
      SHARD_ROUTE_PLAN_FILE: routePlanFile,
      SHARD_ROUTE_PLAN_FILE_SHA256: routePlanHash,
      SHARD_ROUTE_PLAN_ENFORCED: '0',
      CHRIS_LOCAL_ONLY: '1',
      DISABLE_STARTUP_BOT_BACKFILL: '1',
      AML_RUNTIME_ENABLED: '0'
    }),
    stdio: ['ignore', 'pipe', 'pipe'],
    windowsHide: true
  });
  child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
  child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
  for (let i = 0; i < 180; i += 1) {
    if (child.exitCode !== null) throw new Error(logs.join(''));
    try {
      if ((await fetch(base + '/api/health')).ok) return { child, base, logs };
    } catch (_) { /* starting */ }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('shard start timeout\n' + logs.join(''));
}

async function stop(child) {
  if (!child || child.exitCode !== null) return;
  child.kill();
  await new Promise((resolve) => child.once('exit', resolve));
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-moment-replication-'));
  const basePort = await freeBase(2);
  const dirs = [0, 1].map((index) => path.join(root, 'shard-' + index));
  dirs.forEach((dir) => fs.mkdirSync(dir, { recursive: true }));
  const alice = makeUser('u_moment_replication_alice', 'moment_replication_alice');
  const bob = makeUser('u_moment_replication_bob', 'moment_replication_bob');
  const routePlan = buildRoutePlan({
    users: [alice, bob],
    chats: [],
    shardCount: 2,
    ports: [basePort, basePort + 100],
    topologyId: 'moment-replication-2-test',
    baselineDate: '2026-11-16',
    createdAt: '2026-11-16T00:00:00Z'
  });
  const routePlanFile = path.join(root, 'route-plan.json');
  fs.writeFileSync(routePlanFile, JSON.stringify(routePlan, null, 2));
  const routePlanHash = crypto.createHash('sha256')
    .update(fs.readFileSync(routePlanFile)).digest('hex');

  for (const dir of dirs) {
    fs.writeFileSync(path.join(dir, 'secret.key'), SECRET);
    fs.writeFileSync(path.join(dir, 'users.json'), JSON.stringify({ users: [alice, bob] }));
    fs.writeFileSync(path.join(dir, 'friendships.json'), JSON.stringify({
      friendships: [{
        id: 'f_moment_replication',
        fromId: alice.id,
        toId: bob.id,
        status: 'accepted',
        createdAt: new Date().toISOString()
      }]
    }));
    fs.writeFileSync(path.join(dir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));
  }

  const servers = [];
  try {
    servers.push(await startShard(dirs[0], basePort, basePort, 0, routePlanFile, routePlanHash));
    servers.push(await startShard(dirs[1], basePort + 100, basePort, 1, routePlanFile, routePlanHash));
    const aliceCookie = await login(servers[0].base, alice.username);
    const bobCookie = await login(servers[1].base, bob.username);
    const aliceSocket = await connectSocket(servers[0].base, alice);
    const bobSocket = await connectSocket(servers[1].base, bob);
    await new Promise((resolve) => setTimeout(resolve, 600));

    let response = await call(servers[0].base, 'POST', '/api/moments', {
      content: '跨分片新发布必须可见',
      images: []
    }, aliceCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const momentId = response.data.moment.id;
    const [aliceNewBatch, bobNewBatch] = await Promise.all([
      aliceSocket.waitFor((event) => event.type === 'moment'
        && event.action === 'newBatch'),
      bobSocket.waitFor((event) => event.type === 'moment'
        && event.action === 'newBatch')
    ]);
    assert.strictEqual(aliceNewBatch.count, 1,
      'the author must receive the local moment signal');
    assert.strictEqual(bobNewBatch.count, 1,
      'a viewer connected to the other cell must receive the moment signal');
    assert.strictEqual(bobNewBatch.momentUnreadDelta, 1,
      'the cross-cell moment must increase the remote viewer unread count');

    response = await call(servers[1].base, 'GET', '/api/moments?limit=20', undefined, bobCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.ok((response.data.moments || []).some((moment) => moment.id === momentId),
      'new moment must be replicated to the other shard');

    response = await call(servers[0].base, 'PATCH',
      '/api/moments/' + momentId, {
        content: '跨分片编辑必须同步',
        location: '上海',
        visibility: 'public',
        visibleTo: [],
        hiddenFrom: [],
        nearbyVisible: false
      }, aliceCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual(response.data.moment.content, '跨分片编辑必须同步');
    let editedOnOtherShard = false;
    const editDeadline = Date.now() + 6000;
    while (Date.now() < editDeadline) {
      response = await call(
        servers[1].base,
        'GET',
        '/api/moments/' + momentId,
        undefined,
        bobCookie
      );
      if (response.status === 200
          && response.data.moment
          && response.data.moment.content === '跨分片编辑必须同步') {
        editedOnOtherShard = true;
        break;
      }
      await new Promise((resolve) => setTimeout(resolve, 120));
    }
    assert.strictEqual(editedOnOtherShard, true,
      'edited moment must replicate to the viewer shard');

    const likeNoticePush = aliceSocket.waitFor((event) =>
      event.type === 'moment-notice'
      && event.notice
      && event.notice.kind === 'like'
      && event.momentNoticeUnread === 1);
    response = await call(servers[1].base, 'POST',
      '/api/moments/' + momentId + '/like', {}, bobCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual((await likeNoticePush).unread, 1,
      'new notice push must carry both compatibility and canonical unread count');
    const commentNoticePush = aliceSocket.waitFor((event) =>
      event.type === 'moment-notice'
      && event.notice
      && event.notice.kind === 'comment'
      && event.momentNoticeUnread === 2);
    response = await call(servers[1].base, 'POST',
      '/api/moments/' + momentId + '/comments', {
        content: '跨分片互动必须出现在铃铛里'
      }, bobCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const commentPush = await commentNoticePush;
    assert.strictEqual(commentPush.notice.text, '跨分片互动必须出现在铃铛里');
    const comments = response.data.moment && response.data.moment.comments || [];
    const commentId = comments[comments.length - 1] && comments[comments.length - 1].id;
    assert.ok(commentId);

    let notices = await waitForNotices(servers[0].base, aliceCookie, (data) =>
      (data.items || []).some((row) => row.kind === 'like')
        && (data.items || []).some((row) => row.kind === 'comment'
          && row.text.includes('跨分片互动')));
    assert.strictEqual(notices.unread, 2,
      'both cross-shard interactions must be unread on the owner shard');

    const seenSnapshot = aliceSocket.waitFor((event) =>
      event.type === 'moment-notice'
      && event.momentNoticeUnread === 0
      && Array.isArray(event.notices)
      && event.notices.length === 2);
    response = await call(servers[0].base, 'POST',
      '/api/moments/notices/seen', {}, aliceCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.strictEqual((await seenSnapshot).notices.every((row) => row.state === 'seen'), true);
    notices = await waitForNotices(
      servers[1].base,
      aliceCookie,
      (data) => data.unread === 0
        && (data.items || []).length === 2
        && (data.items || []).every((row) => row.state === 'seen')
    );

    response = await call(servers[1].base, 'POST',
      '/api/moments/' + momentId + '/like', {}, bobCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    const unlikeSnapshot = aliceSocket.waitFor((event) =>
      event.type === 'moment-notice'
      && event.momentNoticeUnread === 0
      && Array.isArray(event.notices)
      && event.notices.length === 1);
    await unlikeSnapshot;
    await waitForNotices(servers[0].base, aliceCookie, (data) =>
      !(data.items || []).some((row) => row.kind === 'like'));

    const commentDeleteSnapshot = aliceSocket.waitFor((event) =>
      event.type === 'moment-notice'
      && event.momentNoticeUnread === 0
      && Array.isArray(event.notices)
      && event.notices.length === 0);
    response = await call(servers[1].base, 'DELETE',
      '/api/moments/' + momentId + '/comments/' + commentId,
      undefined, bobCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    await commentDeleteSnapshot;
    await waitForNotices(servers[0].base, aliceCookie, (data) =>
      !(data.items || []).some((row) => row.commentId === commentId));

    response = await call(servers[0].base, 'DELETE', '/api/moments/' + momentId,
      undefined, aliceCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    await Promise.all([
      aliceSocket.waitFor((event) => event.type === 'moment'
        && event.action === 'delete' && event.momentId === momentId),
      bobSocket.waitFor((event) => event.type === 'moment'
        && event.action === 'delete' && event.momentId === momentId)
    ]);
    response = await call(servers[1].base, 'GET', '/api/moments?limit=20', undefined, bobCookie);
    assert.strictEqual(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.moments || []).some((moment) => moment.id === momentId),
      'deleted moment must not remain visible on the other shard');
    const receiverLog = fs.readFileSync(path.join(dirs[1], 'moments-log.jsonl'), 'utf8');
    assert.ok(receiverLog.includes('"op":"delete"'),
      'the receiver must persist a deletion tombstone');
    aliceSocket.socket.close();
    bobSocket.socket.close();
  } finally {
    for (const server of servers) await stop(server.child);
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().then(() => {
  console.log('moment-shard-replication: passed');
}).catch((error) => {
  console.error(error.stack || error);
  process.exit(1);
});
