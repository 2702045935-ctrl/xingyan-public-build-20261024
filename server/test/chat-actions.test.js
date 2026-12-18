'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'test123456';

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

async function waitForHealth(base, child, logs) {
  for (let i = 0; i < 100; i++) {
    if (child.exitCode !== null) {
      throw new Error('测试服务器提前退出：\n' + logs.join(''));
    }
    try {
      const response = await fetch(base + '/api/health');
      if (response.ok) return;
    } catch (_) {
      // 服务器还在启动。
    }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  throw new Error('测试服务器启动超时：\n' + logs.join(''));
}

async function call(base, cookie, method, url, body) {
  const headers = { 'x-device-kind': 'desktop' };
  if (cookie) headers.Cookie = cookie;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const response = await fetch(base + url, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const text = await response.text();
  let envelope = {};
  try { envelope = text ? JSON.parse(text) : {}; } catch (_) { envelope = { raw: text }; }
  const data = envelope && envelope.data !== undefined ? envelope.data : envelope;
  return { status: response.status, data, headers: response.headers };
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
  assert.ok(cookie, '登录响应缺少会话 Cookie');
  return { cookie, user: response.data.user };
}

function openSocket(base, cookie) {
  const pair = String(cookie || '').split(';')
    .map((part) => part.trim())
    .find((part) => part.includes('=')) || '';
  const token = pair.slice(pair.indexOf('=') + 1);
  assert.ok(token, '登录 Cookie 中没有实时通道令牌');
  const events = [];
  const socket = new WebSocket(
    base.replace(/^http/, 'ws') + '/?token=' + encodeURIComponent(token)
  );
  socket.addEventListener('message', (event) => {
    try { events.push(JSON.parse(String(event.data || ''))); } catch (_) {}
  });
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('实时通道连接超时')), 5000);
    socket.addEventListener('error', () => {
      clearTimeout(timer);
      reject(new Error('实时通道连接失败'));
    });
    socket.addEventListener('message', (event) => {
      try {
        if (JSON.parse(String(event.data || '')).type === 'ready') {
          clearTimeout(timer);
          resolve({ socket, events });
        }
      } catch (_) {}
    });
  });
}

async function waitForEvent(events, predicate, timeoutMs) {
  const deadline = Date.now() + (timeoutMs || 2000);
  while (Date.now() < deadline) {
    const event = events.find(predicate);
    if (event) return event;
    await new Promise((resolve) => setTimeout(resolve, 20));
  }
  throw new Error('等待实时消息事件超时');
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-chat-actions-'));
  const port = await freePort();
  const turnPort = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const logs = [];
  let child;

  try {
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
      users: [
        user('u_alice_smoke', 'alice_smoke', 'Alice'),
        user('u_bob_smoke', 'bob_smoke', 'Bob'),
        user('u_carol_search', 'carol_search', 'Carol Searchable')
      ]
    }, null, 2));
    fs.writeFileSync(path.join(dataDir, 'security.json'),
      JSON.stringify({ sliderLogin: 0 }, null, 2));
    fs.writeFileSync(path.join(dataDir, 'ui.json'),
      JSON.stringify({ multiDevice: 1 }, null, 2));
    fs.writeFileSync(path.join(dataDir, 'im.json'),
      JSON.stringify({ allowStranger: true, strangerMessageLimit: 3 }, null, 2));

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        PORT: String(port),
        TURN_PORT: String(turnPort),
        CHRIS_LOCAL_ONLY: '1'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    await waitForHealth(base, child, logs);

    const alice = await login(base, 'alice_smoke');
    const bob = await login(base, 'bob_smoke');

    let searchResponse = await call(base, alice.cookie, 'GET',
      '/api/search?q=carol_search&scope=people&limit=30');
    assert.equal(searchResponse.status, 200, JSON.stringify(searchResponse.data));
    assert.ok((searchResponse.data.people || [])
      .some((person) => person.id === 'u_carol_search'),
    'unified search must find accounts beyond the friend list');

    let response = await call(base, alice.cookie, 'PATCH', '/api/me', {
      username: 'alice_renamed'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.user.username, 'alice_renamed');
    response = await call(base, '', 'POST', '/api/login', {
      username: 'alice_smoke',
      password: PASSWORD
    });
    assert.equal(response.status, 401, '旧星言号仍然可以登录');
    const aliceRenamed = await login(base, 'alice_renamed');
    assert.equal(aliceRenamed.user.username, 'alice_renamed');
    Object.assign(alice, aliceRenamed);

    const friendCounts = {};
    for (const account of [alice, bob]) {
      response = await call(base, account.cookie, 'GET', '/api/contacts');
      assert.equal(response.status, 200, JSON.stringify(response.data));
      friendCounts[account.user.id] = (response.data.friends || []).length;
    }

    response = await call(base, alice.cookie, 'POST', '/api/friends/request', {
      username: 'bob_smoke',
      message: '接口烟测'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'POST', '/api/friends/request', {
      username: 'bob_smoke',
      message: '重复申请'
    });
    assert.equal(response.status, 200, '重复好友申请必须幂等成功：' + JSON.stringify(response.data));
    assert.equal(response.data.alreadyRequested, true);

    response = await call(base, bob.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const request = (response.data.incoming || [])[0];
    assert.ok(request && request.requestId,
      'Bob 没收到好友申请：' + JSON.stringify(response.data));

    response = await call(base, bob.cookie, 'POST', '/api/friends/respond', {
      requestId: request.requestId,
      accept: true
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(response.data.chat && response.data.chat.id, '同意好友后未返回会话');
    assert.equal(response.data.chat.title, 'Alice');
    response = await call(base, bob.cookie, 'POST', '/api/friends/respond', {
      requestId: request.requestId,
      accept: true
    });
    assert.equal(response.status, 200, '重复同意必须幂等成功：' + JSON.stringify(response.data));
    assert.equal(response.data.alreadyAccepted, true);
    const directId = response.data.chat.id;
    for (const [account, friendId] of [
      [alice, bob.user.id],
      [bob, alice.user.id]
    ]) {
      response = await call(base, account.cookie, 'GET', '/api/contacts');
      assert.equal(response.status, 200, JSON.stringify(response.data));
      const friends = response.data.friends || [];
      assert.ok(friends.some((friend) => friend.id === friendId),
        '通过好友后双方通讯录数量或内容不一致：' + JSON.stringify(response.data));
      assert.equal(new Set(friends.map((friend) => friend.id)).size, friends.length,
        '通讯录出现重复好友行');
      assert.equal(friends.length, friendCounts[account.user.id] + 1,
        '通过好友后好友数量没有各增加 1');
    }

    const groupRequestId = 'group-idempotency-smoke';
    response = await call(base, alice.cookie, 'POST', '/api/chats/group', {
      name: '幂等建群烟测',
      memberIds: [bob.user.id],
      requestId: groupRequestId
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const idempotentGroupId = response.data.chat.id;
    response = await call(base, alice.cookie, 'POST', '/api/chats/group', {
      name: '幂等建群烟测',
      memberIds: [bob.user.id],
      requestId: groupRequestId
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.alreadyCreated, true);
    assert.equal(response.data.chat.id, idempotentGroupId, '同一建群请求不能创建两个群');

    const momentRequestId = 'moment-idempotency-smoke';
    response = await call(base, bob.cookie, 'POST', '/api/moments', {
      content: '好友生活圈可见性回归',
      images: [],
      requestId: momentRequestId
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const friendMomentId = response.data.moment.id;
    response = await call(base, bob.cookie, 'POST', '/api/moments', {
      content: '好友生活圈可见性回归',
      images: [],
      requestId: momentRequestId
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.alreadyCreated, true);
    assert.equal(response.data.moment.id, friendMomentId,
      '同一发布请求不能生成两条生活圈');
    response = await call(base, alice.cookie, 'GET', '/api/moments?limit=20');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok((response.data.moments || []).some((moment) => moment.id === friendMomentId),
      '好友发布的动态必须出现在生活圈：' + JSON.stringify(response.data));

    const invisibleDelivery = await openSocket(base, alice.cookie);
    try {
      response = await call(base, alice.cookie, 'POST', '/api/me/status', {
        status: 'invisible'
      });
      assert.equal(response.status, 200, JSON.stringify(response.data));
      response = await call(base, bob.cookie, 'POST',
        '/api/chats/' + directId + '/messages',
        { kind: 'text', content: '隐身状态实时送达回归' });
      assert.equal(response.status, 200, JSON.stringify(response.data));
      await waitForEvent(
        invisibleDelivery.events,
        (event) => event.type === 'message'
          && event.message
          && event.message.content === '隐身状态实时送达回归',
        1500
      );
    } finally {
      invisibleDelivery.socket.close();
      response = await call(base, alice.cookie, 'POST', '/api/me/status', {
        status: 'online'
      });
      assert.equal(response.status, 200, JSON.stringify(response.data));
    }
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/read', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'GET', '/api/chats');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const redDotBaseline = ((response.data.chats || [])
      .find((chat) => chat.id === directId) || {}).unread || 0;
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const redDotTotalBaseline = response.data.unreadTotal || 0;

    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '拉黑前消息' });
    assert.equal(response.status, 200, JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'GET', '/api/chats');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    let redDotChat = (response.data.chats || []).find((chat) => chat.id === directId);
    assert.equal(redDotChat && redDotChat.unread, redDotBaseline + 1,
      '收到消息后会话未读没有增加：' + JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    redDotChat = (response.data.recentChats || []).find((chat) => chat.id === directId);
    assert.equal(redDotChat && redDotChat.unread, redDotBaseline + 1,
      'badge-counts 没有返回最新会话红点：' + JSON.stringify(response.data));
    assert.equal(response.data.unreadTotal, redDotTotalBaseline + 1,
      '桌面角标总数没有随新消息增加：' + JSON.stringify(response.data));
    const redDotTotalAfterMessage = response.data.unreadTotal;

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/read', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    redDotChat = (response.data.recentChats || []).find((chat) => chat.id === directId);
    assert.equal(redDotChat && redDotChat.unread, 0,
      '标为已读后 badge-counts 红点没有清零：' + JSON.stringify(response.data));
    assert.ok(response.data.unreadTotal < redDotTotalAfterMessage,
      '标为已读后桌面角标总数没有减少：' + JSON.stringify(response.data));
    const redDotTotalAfterRead = response.data.unreadTotal;

    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '已读后的新消息' });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    redDotChat = (response.data.recentChats || []).find((chat) => chat.id === directId);
    assert.equal(redDotChat && redDotChat.unread, 1,
      '已读后再次收到消息红点没有恢复：' + JSON.stringify(response.data));
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead + 1,
      '已读后再次收到消息桌面角标没有恢复：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/read', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead,
      '重新已读后桌面角标没有回到基线：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/unread', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    redDotChat = (response.data.recentChats || []).find((chat) => chat.id === directId);
    assert.equal(redDotChat && redDotChat.unread, 1,
      '标为未读后会话行没有红点：' + JSON.stringify(response.data));
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead + 1,
      '标为未读后桌面角标没有增加：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/mute', { muted: true });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead,
      '静音会话仍被计入桌面角标：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/unread', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead,
      '静音会话标为未读后仍被计入桌面角标：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/mute', { muted: false });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead + 1,
      '取消静音后未读会话没有恢复桌面角标：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/clear', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead,
      '清空聊天记录后未读仍计入桌面角标：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'DELETE',
      '/api/chats/' + directId, undefined);
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/badge-counts');
    redDotChat = (response.data.recentChats || []).find((chat) => chat.id === directId);
    assert.ok(!redDotChat, '删除后的会话仍出现在 badge-counts：' + JSON.stringify(response.data));
    assert.equal(response.data.unreadTotal, redDotTotalAfterRead,
      '删除后的会话仍计入桌面角标：' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/direct', { userId: bob.user.id });
    assert.equal(response.status, 200, JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST', '/api/moments', {
      content: '拉黑方的生活圈也必须一起拦截',
      images: []
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const aliceMomentId = response.data.moment.id;

    response = await call(base, alice.cookie, 'POST', '/api/friends/meta', {
      userId: bob.user.id,
      block: true
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.meta.block, true);

    for (let i = 1; i <= 12; i++) {
      response = await call(base, bob.cookie, 'POST',
        '/api/chats/' + directId + '/messages',
        { kind: 'text', content: '拉黑后消息 ' + i, clientId: 'blocked-peer-' + i });
      assert.equal(response.status, 403, JSON.stringify(response.data));
      assert.equal(response.data.error, '消息已发出，但被对方拒收了');

      response = await call(base, alice.cookie, 'POST',
        '/api/chats/' + directId + '/messages',
        { kind: 'text', content: '拉黑方消息 ' + i, clientId: 'blocked-owner-' + i });
      assert.equal(response.status, 403, JSON.stringify(response.data));
      assert.equal(response.data.error, '你已将对方加入黑名单，请先移出黑名单');
    }

    for (const [account, clientId, expected] of [
      [bob, 'ws-blocked-peer', /拒收/],
      [alice, 'ws-blocked-owner', /加入黑名单/]
    ]) {
      const delivery = await openSocket(base, account.cookie);
      try {
        delivery.socket.send(JSON.stringify({
          type: 'send',
          chatId: directId,
          kind: 'text',
          content: 'WebSocket 不能绕过黑名单',
          clientId
        }));
        const event = await waitForEvent(
          delivery.events,
          (item) => item.type === 'error' && item.clientId === clientId,
          3000
        );
        assert.match(event.error || '', expected,
          'WebSocket blocked send must fail with the same relationship guard: '
            + JSON.stringify(event));
      } finally {
        delivery.socket.close();
      }
    }
    for (const [account, targetId, expected] of [
      [bob, alice.user.id, /拒收|黑名单/],
      [alice, bob.user.id, /加入黑名单/]
    ]) {
      const delivery = await openSocket(base, account.cookie);
      try {
        delivery.socket.send(JSON.stringify({
          type: 'pat',
          chatId: directId,
          targetId
        }));
        const event = await waitForEvent(
          delivery.events,
          (item) => item.type === 'toast'
            && expected.test(String(item.text || '')),
          3000
        );
        assert.match(event.text || '', expected);
      } finally {
        delivery.socket.close();
      }
    }

    for (const [account, momentId] of [
      [alice, friendMomentId],
      [bob, aliceMomentId]
    ]) {
      response = await call(base, account.cookie, 'GET',
        '/api/moments/' + momentId);
      assert.equal(response.status, 403,
        'blocked moment detail bypass: ' + JSON.stringify(response.data));
      response = await call(base, account.cookie, 'POST',
        '/api/moments/' + momentId + '/like', {});
      assert.equal(response.status, 403,
        'blocked moment like bypass: ' + JSON.stringify(response.data));
      response = await call(base, account.cookie, 'POST',
        '/api/moments/' + momentId + '/comments', {
          content: '拉黑后不应还能评论'
        });
      assert.equal(response.status, 403,
        'blocked moment comment bypass: ' + JSON.stringify(response.data));
    }
    response = await call(base, bob.cookie, 'POST', '/api/friends/request', {
      username: alice.user.username,
      message: '拉黑后不应绕过申请'
    });
    assert.equal(response.status, 403,
      'blocked friend request bypass: ' + JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST', '/api/friends/meta', {
      userId: bob.user.id,
      block: false
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '移出黑名单后恢复发送' });
    assert.equal(response.status, 200,
      '移出黑名单后消息没有恢复：' + JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET',
      '/api/moments/' + friendMomentId);
    assert.equal(response.status, 200,
      '移出黑名单后生活圈没有恢复：' + JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET',
      '/api/moments/' + aliceMomentId);
    assert.equal(response.status, 200,
      '移出黑名单后对方生活圈没有恢复：' + JSON.stringify(response.data));

    response = await call(base, bob.cookie, 'DELETE',
      '/api/chats/' + directId + '?clear=1');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.hidden, true);
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.chats || []).some((chat) => chat.id === directId),
      '删除后会话仍立即出现在列表里');
    for (let i = 0; i < 6; i++) {
      await new Promise((resolve) => setTimeout(resolve, 250));
      response = await call(base, bob.cookie, 'GET', '/api/chats');
      assert.ok(!(response.data.chats || []).some((chat) => chat.id === directId),
        '删除后会话在刷新周期内回流');
    }

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '删除后真正的新消息', clientId: 'revive-after-delete' });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.ok((response.data.chats || []).some((chat) => chat.id === directId),
      '删除后出现真正的新消息时必须像微信一样重新回到会话列表');

    response = await call(base, bob.cookie, 'DELETE',
      '/api/chats/' + directId, undefined);
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.hidden, true);
    for (let i = 0; i < 6; i++) {
      await new Promise((resolve) => setTimeout(resolve, 250));
      response = await call(base, bob.cookie, 'GET', '/api/chats');
      assert.ok(!(response.data.chats || []).some((chat) => chat.id === directId),
        '不显示后会话在刷新周期内回流');
    }

    /* 微信“不显示”：保留聊天记录，只隐藏当前账号；新消息后完整回来。 */
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '不显示后的新消息', clientId: 'hide-then-new' });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.ok((response.data.chats || []).some((chat) => chat.id === directId),
      '不显示后收到真正的新消息必须重新出现');
    response = await call(base, bob.cookie, 'GET',
      '/api/chats/' + directId + '/messages?limit=100');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok((response.data.messages || []).some(
      (message) => message.content === '删除后真正的新消息'
    ), '不显示不能清空已有聊天记录');

    /* 名片/搜索主动打开只恢复当前账号，不能把对方隐藏的会话一起放出来。 */
    response = await call(base, bob.cookie, 'DELETE',
      '/api/chats/' + directId, undefined);
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'DELETE',
      '/api/chats/' + directId, undefined);
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/direct', { userId: bob.user.id });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/chats');
    assert.ok((response.data.chats || []).some((chat) => chat.id === directId),
      '主动打开会话必须恢复当前账号的会话');
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.ok(!(response.data.chats || []).some((chat) => chat.id === directId),
      '主动打开不能影响对方自己的隐藏状态');
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + directId + '/show', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.ok((response.data.chats || []).some((chat) => chat.id === directId),
      '主动打开隐藏会话后必须恢复到自己的列表');

    /* 删除操作延迟到新消息之后才落库：只清到当时看到的序号，不能吞掉新消息。 */
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '删除截止点前的最后一条', clientId: 'clear-cutoff' });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    const cutoffChat = (response.data.chats || []).find((chat) => chat.id === directId);
    assert.ok(cutoffChat && cutoffChat.lastMessage &&
      Number(cutoffChat.lastMessage.seq) > 0,
    '会话摘要必须带最后一条消息序号，删除才能使用稳定截止点');
    const clearCutoff = Number(cutoffChat.lastMessage.seq);
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '删除后到达的新消息', clientId: 'after-clear-cutoff' });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'DELETE',
      '/api/chats/' + directId + '?clear=1&through=' + clearCutoff);
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.hidden, false,
      '删除重试遇到更新的消息时不能再次隐藏会话');
    assert.equal(response.data.stale, true);
    assert.equal(response.data.cleared, clearCutoff);
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.ok((response.data.chats || []).some((chat) => chat.id === directId),
      '删除重试后存在更新消息，会话必须保持可见');
    response = await call(base, bob.cookie, 'GET',
      '/api/chats/' + directId + '/messages?limit=100');
    const afterDeleteMessages = response.data.messages || [];
    assert.ok(afterDeleteMessages.some(
      (message) => message.content === '删除后到达的新消息'
    ), '删除延迟重试不能清掉新消息');
    assert.ok(afterDeleteMessages.every(
      (message) => Number(message.seq || 0) > clearCutoff
    ), '删除只清到操作当时的截止序号');

    /* 不显示的延迟重试同样不能把刚出现的新消息再次藏掉。 */
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    const hideChat = (response.data.chats || []).find((chat) => chat.id === directId);
    const hideCutoff = Number(hideChat && hideChat.lastMessage
      && hideChat.lastMessage.seq);
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '不显示重试后的新消息', clientId: 'after-hide-cutoff' });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'DELETE',
      '/api/chats/' + directId + '?through=' + hideCutoff);
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.hidden, false);
    assert.equal(response.data.stale, true);
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    assert.ok((response.data.chats || []).some((chat) => chat.id === directId),
      '不显示延迟重试遇到新消息时必须保持可见');

    response = await call(base, alice.cookie, 'POST', '/api/chats/group', {
      name: '接口烟测群',
      memberIds: [bob.user.id]
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const groupId = response.data.chat.id;
    response = await call(base, alice.cookie, 'GET',
      '/api/chats/' + groupId + '/members?limit=200&cursor=0&q=Bob');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.deepEqual(
      (response.data.members || []).map((member) => member.id),
      [bob.user.id],
      'mention search must resolve members beyond the first loaded page'
    );
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + groupId + '/messages', {
        kind: 'chat_record',
        content: JSON.stringify({
          id: 'record-smoke',
          title: '群聊的聊天记录',
          sourceName: '接口烟测群',
          createdAt: new Date().toISOString(),
          records: [{
            id: 'record-message-1',
            senderId: bob.user.id,
            senderName: 'Bob',
            senderAvatar: '',
            kind: 'text',
            content: '合并转发测试',
            createdAt: new Date().toISOString()
          }]
        })
      });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/chats');
    const recordChat = (response.data.chats || [])
      .find((chat) => chat.id === groupId);
    assert.ok(recordChat &&
      recordChat.lastMessage.kind === 'chat_record' &&
      recordChat.lastMessage.preview.startsWith('[聊天记录]'),
    'merged chat records must stay one message with a readable preview');

    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + groupId + '/dismiss', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.dismissed, true);
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + groupId + '/messages',
      { kind: 'text', content: '解散后不应还能发送' });
    assert.ok(response.status >= 400,
      '群主解散后仍然可以发送消息：' + JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + groupId + '/messages',
      { kind: 'text', content: '被解散群不应还能发送' });
    assert.ok(response.status >= 400,
      '群成员在群解散后仍然可以发送消息：' + JSON.stringify(response.data));

    for (const account of [alice, bob]) {
      for (let i = 0; i < 6; i++) {
        response = await call(base, account.cookie, 'GET', '/api/chats');
        assert.equal(response.status, 200, JSON.stringify(response.data));
        assert.ok(!(response.data.chats || []).some((chat) => chat.id === groupId),
          '解散后群会话在刷新周期内回流');
        await new Promise((resolve) => setTimeout(resolve, 250));
      }
    }

    response = await call(base, alice.cookie, 'POST', '/api/chats/group', {
      name: '退群发送校验',
      memberIds: [bob.user.id]
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const leaveGroupId = response.data.chat.id;
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + leaveGroupId + '/leave', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + leaveGroupId + '/messages',
      { kind: 'text', content: '退群后不应还能发送' });
    assert.ok(response.status >= 400,
      '退出群聊后仍然可以发送消息：' + JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + leaveGroupId + '/messages',
      { kind: 'text', content: '留下的人仍可发送' });
    assert.equal(response.status, 200, JSON.stringify(response.data));

    response = await call(base, alice.cookie, 'POST', '/api/friends/remove', {
      userId: bob.user.id
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'POST', '/api/friends/remove', {
      userId: bob.user.id
    });
    assert.equal(response.status, 200, '重复删除好友必须保持幂等：' + JSON.stringify(response.data));
    assert.equal(response.data.alreadyRemoved, true);
    for (let i = 1; i <= 12; i++) {
      response = await call(base, alice.cookie, 'POST',
        '/api/chats/' + directId + '/messages',
        { kind: 'text', content: '删除好友后消息 ' + i, clientId: 'removed-owner-' + i });
      assert.ok([403, 422].includes(response.status),
        '删除好友后普通单聊必须禁止发送：' + JSON.stringify(response.data));
      assert.match(response.data.error || '', /已解除好友关系/);

      response = await call(base, bob.cookie, 'POST',
        '/api/chats/' + directId + '/messages',
        { kind: 'text', content: '对方删除好友后消息 ' + i, clientId: 'removed-peer-' + i });
      assert.ok([403, 422].includes(response.status),
        '对方删除好友后仍可发送：' + JSON.stringify(response.data));
      assert.match(response.data.error || '', /已解除好友关系/);
    }
    response = await call(base, bob.cookie, 'POST', '/api/chats/direct', {
      userId: alice.user.id
    });
    assert.equal(response.status, 403,
      'deleted friend chat reopen bypass: ' + JSON.stringify(response.data));
    assert.match(response.data.error || '', /已解除好友关系/);
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + directId + '/show', {});
    assert.equal(response.status, 403,
      'deleted friend chat unhide bypass: ' + JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.friends || []).some((friend) => friend.id === bob.user.id),
      '删除好友后联系人仍立即存在');
    response = await call(base, bob.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok((response.data.friends || []).some((friend) => friend.id === alice.user.id),
      '单向删除不能让对方立即失去联系人');
    response = await call(base, bob.cookie, 'GET',
      '/api/chats/' + directId + '/messages?limit=100');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.messages || []).some((message) =>
      message.relation && message.relation.action === 'friend_removed'),
    '删除联系人不应向对方聊天里写入解除关系提示');
    response = await call(base, alice.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal((response.data.friends || []).length, friendCounts[alice.user.id],
      '删除方好友数量没有恢复到添加前');
    response = await call(base, bob.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal((response.data.friends || []).length, friendCounts[bob.user.id] + 1,
      '被删除方好友数量不能同步减少');

    response = await call(base, alice.cookie, 'POST', '/api/friends/request', {
      username: 'bob_smoke',
      message: '一键清除回归'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET', '/api/contacts');
    const clearRequest = (response.data.incoming || []).find((item) => item.requestId);
    assert.ok(clearRequest && clearRequest.requestId, '一键清除前置好友申请缺失');
    response = await call(base, bob.cookie, 'POST', '/api/friends/respond', {
      requestId: clearRequest.requestId,
      accept: false
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    for (const account of [alice, bob]) {
      response = await call(base, account.cookie, 'GET', '/api/contacts');
      assert.equal(response.status, 200, JSON.stringify(response.data));
      assert.equal((response.data.friends || []).length,
        friendCounts[account.user.id] + (account.user.id === bob.user.id ? 1 : 0),
        '拒绝好友申请后好友数量发生变化：' + account.user.username
          + ' ' + JSON.stringify(response.data.friends));
    }
    response = await call(base, alice.cookie, 'POST', '/api/friends/request', {
      username: 'bob_smoke',
      message: '拒绝后重新添加'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'GET', '/api/contacts');
    const acceptedRequest = (response.data.incoming || []).find((item) => item.requestId);
    assert.ok(acceptedRequest && acceptedRequest.requestId, '重新添加好友申请缺失');
    response = await call(base, bob.cookie, 'POST', '/api/friends/respond', {
      requestId: acceptedRequest.requestId,
      accept: true
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    for (const [account, friendId] of [
      [alice, bob.user.id],
      [bob, alice.user.id]
    ]) {
      response = await call(base, account.cookie, 'GET', '/api/contacts');
      assert.equal(response.status, 200, JSON.stringify(response.data));
      assert.ok((response.data.friends || []).some((friend) => friend.id === friendId),
        '重新添加好友后关系没有双向恢复');
      assert.equal((response.data.friends || []).length, friendCounts[account.user.id] + 1,
        '重新添加好友后好友数量没有同步恢复');
    }
    response = await call(base, alice.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '重新添加好友后主动方可以发送' });
    assert.equal(response.status, 200,
      '重新添加好友后主动方仍被发送守卫拦截：' + JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'POST',
      '/api/chats/' + directId + '/messages',
      { kind: 'text', content: '重新添加好友后接受方可以发送' });
    assert.equal(response.status, 200,
      '重新添加好友后接受方仍被发送守卫拦截：' + JSON.stringify(response.data));
    const previewCases = [
      { kind: 'image', content: '/uploads/preview-image.jpg', expected: '[图片]' },
      { kind: 'video', content: '/uploads/preview-video.mp4', expected: '[视频]' },
      {
        kind: 'file',
        content: JSON.stringify({ name: '项目资料.pdf', url: '/uploads/preview-file.pdf' }),
        expected: '[文件] 项目资料.pdf'
      }
    ];
    for (const row of previewCases) {
      response = await call(base, alice.cookie, 'POST',
        '/api/chats/' + directId + '/messages',
        { kind: row.kind, content: row.content });
      assert.equal(response.status, 200, JSON.stringify(response.data));
    }
    response = await call(base, bob.cookie, 'GET', '/api/chats');
    const previewChat = (response.data.chats || []).find((chat) => chat.id === directId);
    assert.ok(previewChat && previewChat.lastMessage.preview === '[文件] 项目资料.pdf',
      '文件预览没有按微信显示文件名：' + JSON.stringify(previewChat && previewChat.lastMessage));
    response = await call(base, alice.cookie, 'POST', '/api/feed/publish', {
      video: '/uploads/feed-friends-test.mp4',
      desc: '仅朋友可见作品',
      visibility: 'friends'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const friendsFeedId = response.data.id;
    response = await call(base, bob.cookie, 'GET', '/api/feed?tab=recommend');
    assert.ok((response.data.items || []).some((item) => item.id === friendsFeedId),
      '朋友可见作品没有对好友展示');
    response = await call(base, alice.cookie, 'POST', '/api/feed/follow', {
      userId: bob.user.id,
      follow: true
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, bob.cookie, 'POST', '/api/feed/follow', {
      userId: alice.user.id,
      follow: true
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/feed/social');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.following, 1);
    assert.equal(response.data.followers, 1);
    assert.equal(response.data.mutual, 1);
    assert.ok(response.data.works >= 1);
    response = await call(base, alice.cookie, 'GET',
      '/api/feed/social?userId=' + encodeURIComponent(bob.user.id));
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.isFollowing, true,
      'identity card must expose the viewer follow state');
    response = await call(base, alice.cookie, 'POST', '/api/status/like', {
      id: bob.user.id
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.liked, true);
    response = await call(base, alice.cookie, 'GET',
      '/api/feed/social?userId=' + encodeURIComponent(bob.user.id));
    assert.equal(response.data.liked, true,
      'identity card must expose the viewer like state');
    assert.ok(response.data.profileLikes >= 1);

    response = await call(base, alice.cookie, 'POST', '/api/friends/clear', {});
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(response.data.removed >= 1, '一键清除没有删除好友关系');
    response = await call(base, alice.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok(!(response.data.friends || []).some((friend) => friend.id === bob.user.id),
      '一键清除后执行方通讯录仍保留好友');
    response = await call(base, bob.cookie, 'GET', '/api/contacts');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.ok((response.data.friends || []).some((friend) => friend.id === alice.user.id),
      '一键清除不能同步删除对方通讯录');
    response = await call(base, bob.cookie, 'GET', '/api/feed?tab=recommend');
    assert.ok(!(response.data.items || []).some((item) => item.id === friendsFeedId),
      '解除朋友关系后仅朋友作品仍然可见');

    response = await call(base, alice.cookie, 'POST', '/api/feed/publish', {
      video: '/uploads/feed-public-test.mp4',
      desc: '公开作品',
      visibility: 'public'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const publicFeedId = response.data.id;
    response = await call(base, alice.cookie, 'POST', '/api/feed/publish', {
      video: '/uploads/feed-private-test.mp4',
      desc: '私密作品',
      visibility: 'private'
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const privateFeedId = response.data.id;

    response = await call(base, alice.cookie, 'GET', '/api/feed?mine=1');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const mineFeed = response.data.items || [];
    assert.ok(mineFeed.some((item) =>
      item.id === publicFeedId && item.visibility === 'public'),
    '公开视频发布后没有进入作品集');
    assert.ok(mineFeed.some((item) =>
      item.id === privateFeedId && item.visibility === 'private'),
    '私密视频发布后没有进入作品集');

    response = await call(base, alice.cookie, 'POST', '/api/feed/favorite', {
      id: privateFeedId
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, alice.cookie, 'GET', '/api/feed?mine=1');
    const favoritedPrivate = (response.data.items || [])
      .find((item) => item.id === privateFeedId);
    assert.ok(favoritedPrivate && favoritedPrivate.favorited === true,
      '收藏私密作品后作品集没有同步收藏状态');

    response = await call(base, bob.cookie, 'GET', '/api/feed?tab=recommend');
    assert.equal(response.status, 200, JSON.stringify(response.data));
    const otherFeed = response.data.items || [];
    assert.ok(otherFeed.some((item) => item.id === publicFeedId),
      '其他用户看不到公开作品');
    assert.ok(!otherFeed.some((item) => item.id === privateFeedId),
      '私密作品泄漏到了推荐流');

    const passwordRequestId = 'password-idempotency-smoke';
    const nextPassword = PASSWORD + '-next';
    response = await call(base, alice.cookie, 'POST', '/api/me/password', {
      currentPassword: PASSWORD,
      newPassword: nextPassword,
      requestId: passwordRequestId
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    response = await call(base, '', 'POST', '/api/login/password-change-status', {
      requestId: passwordRequestId,
      newPassword: nextPassword
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));
    assert.equal(response.data.updated, true);
    response = await call(base, '', 'POST', '/api/login', {
      username: 'alice_renamed',
      password: nextPassword
    });
    assert.equal(response.status, 200, JSON.stringify(response.data));

    console.log('chat-actions: passed');
  } finally {
    if (child && child.exitCode === null) {
      const exited = new Promise((resolve) => child.once('exit', resolve));
      child.kill();
      await Promise.race([
        exited,
        new Promise((resolve) => setTimeout(resolve, 1000))
      ]);
    }
    fs.rmSync(dataDir, {
      recursive: true,
      force: true,
      maxRetries: 8,
      retryDelay: 100
    });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
