#!/usr/bin/env python3
"""Deploy the group-dismiss terminal state to the live dual-cell release."""

import io
import time
import argparse
from pathlib import Path

import paramiko


HOST = "192.140.179.176"
TARGET = "43.242.194.89"
KEY = Path.home() / ".ssh" / "chris_cloud"
SERVER = "/opt/xingyan-dual-cell/release-r1/server.js"
TEMP = SERVER + ".group-dismiss.js"
BACKUP = SERVER + ".bak-group-dismiss-" + time.strftime("%Y%m%d-%H%M%S")
CELLS = {
    "a": {
        "shards": [f"xingyan-dual-cell-a@{index}.service" for index in range(7)],
        "ports": [17080 + index * 100 for index in range(7)],
        "target": TARGET,
        "node_bin": "/opt/node24/bin/node",
    },
    "b": {
        "shards": [f"xingyan-dual-cell-b@{index}.service" for index in range(7)],
        "ports": [19080 + index * 100 for index in range(7)],
        "target": None,
        "node_bin": "/opt/xingyan-prod-replica/runtime/bin/node",
    },
}


def connect(target):
    jump = paramiko.SSHClient()
    jump.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    jump.connect(
        HOST,
        username="root",
        key_filename=str(KEY),
        timeout=10,
        banner_timeout=10,
        auth_timeout=10,
    )
    if not target:
        return jump, jump
    jump_sftp = jump.open_sftp()
    with jump_sftp.open("/root/.ssh/xingyan-cluster") as handle:
        cluster_key = paramiko.Ed25519Key.from_private_key(
            io.StringIO(handle.read().decode("utf-8"))
        )
    channel = jump.get_transport().open_channel(
        "direct-tcpip",
        (target, 22),
        ("127.0.0.1", 0),
    )
    transport = paramiko.Transport(channel)
    transport.start_client(timeout=10)
    transport.auth_publickey("root", cluster_key)
    client = paramiko.SSHClient()
    client._transport = transport
    return jump, client


def run(client: paramiko.SSHClient, command: str) -> str:
    _, stdout, stderr = client.exec_command(command, timeout=300)
    output = stdout.read().decode("utf-8", errors="replace")
    error = stderr.read().decode("utf-8", errors="replace")
    status = stdout.channel.recv_exit_status()
    if status:
        raise RuntimeError((error or output or command).strip())
    return output


def wait_for_health(client: paramiko.SSHClient, port: int) -> None:
    command = (
        f"for i in $(seq 1 240); do "
        f"curl -fsS --max-time 2 http://127.0.0.1:{port}/api/health "
        f">/dev/null 2>&1 && exit 0; sleep 1; done; exit 1"
    )
    run(client, command)


def restart_sequentially(client: paramiko.SSHClient, shards, ports,
                         start_shard: int = 0, end_shard: int | None = None) -> None:
    for index, (shard, port) in enumerate(zip(shards, ports)):
        if index < start_shard:
            continue
        if end_shard is not None and index > end_shard:
            break
        run(client, f"systemctl restart {shard}")
        wait_for_health(client, port)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--start-shard", type=int, default=0)
    parser.add_argument("--end-shard", type=int)
    parser.add_argument("--cell", choices=sorted(CELLS), default="a")
    args = parser.parse_args()
    cell = CELLS[args.cell]
    shards = cell["shards"]
    ports = cell["ports"]
    start_shard = max(0, min(len(shards) - 1, args.start_shard))
    end_shard = (
        max(start_shard, min(len(shards) - 1, args.end_shard))
        if args.end_shard is not None else None
    )
    jump, client = connect(cell["target"])
    try:
        sftp = client.open_sftp()
        with sftp.open(SERVER, "rb") as handle:
            source = handle.read().decode("utf-8")

        membership = """  const chat = chatById(chatId);
  if (!chat) return { error: '会话不存在' };
  if (!chat.memberIds.includes(user.id)) return { error: '你不在这个会话里' };
"""
        terminal = """  const chat = chatById(chatId);
  if (!chat) return { error: '会话不存在' };
  if (chat.dismissed === true
      || (chat.type === 'group' && !chat.memberIds.length)) {
    return { error: '群聊已解散' };
  }
  if (!chat.memberIds.includes(user.id)) return { error: '你不在这个会话里' };
"""
        summary = """  return {
    id: chat.id,
    type: chat.type,
    title,
"""
        summary_terminal = """  return {
    id: chat.id,
    type: chat.type,
    dismissed: !!chat.dismissed,
    title,
"""
        owner_function = """function chatOwnerPort(chatId) {
  const count = Math.max(1, Number(process.env.SHARD_COUNT) || 1);
  if (count <= 1 || !chatRoutePlanEnforced) return PORT;
  return chatOwnerPorts[chatOwnerShard(chatRoutePlan, chatId, count)];
}

function proxyChatHttpToOwner(req, res, chatId) {
  const ownerPort = chatOwnerPort(chatId);
  if (!ownerPort || ownerPort === PORT) return false;
  const headers = Object.assign({}, req.headers);
  delete headers.host;
  const upstream = http.request({
    host: '127.0.0.1',
    port: ownerPort,
    path: req.url,
    method: req.method,
    headers,
    agent: false
  }, (response) => {
    res.statusCode = response.statusCode || 502;
    Object.keys(response.headers).forEach((name) => {
      const value = response.headers[name];
      if (value === undefined
          || name === 'connection'
          || name === 'transfer-encoding') return;
      res.setHeader(name, value);
    });
    response.pipe(res);
  });
  upstream.setTimeout(20000, () => upstream.destroy());
  upstream.on('error', () => {
    if (!res.headersSent) fail(res, 503, '聊天分片暂时不可用，请重试');
    else res.destroy();
  });
  req.pipe(upstream);
  return true;
}

function syncFriendMetaToChatOwner(chatId, ownerId, friendId, row) {
  const ownerPort = chatOwnerPort(chatId);
  if (!ownerPort || ownerPort === PORT) return Promise.resolve(true);
  const text = JSON.stringify({
    ownerId: String(ownerId || ''),
    friendId: String(friendId || ''),
    row: row || {},
    del: false
  });
  return new Promise((resolve) => {
    const request = http.request({
      host: '127.0.0.1',
      port: ownerPort,
      path: '/__shard/friendmeta-patch',
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(text),
        'X-Shard-Relay': db.secret || ''
      }
    }, (response) => {
      const chunks = [];
      response.on('data', (chunk) => chunks.push(chunk));
      response.on('end', () => {
        try {
          const value = JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
          resolve(response.statusCode === 200 && value.ok === true);
        } catch (_) { resolve(false); }
      });
    });
    request.setTimeout(3000, () => request.destroy());
    request.on('error', () => resolve(false));
    request.end(text);
  });
}
"""
        owner_route = """  if (user && parts[0] === 'chats' && parts[1] && parts.length >= 3
      && proxyChatHttpToOwner(req, res, parts[1])) {
    return;
  }
"""
        friendmeta_helper = """function syncFriendMetaToChatOwner(chatId, ownerId, friendId, row) {
  const ownerPort = chatOwnerPort(chatId);
  if (!ownerPort || ownerPort === PORT) return Promise.resolve(true);
  const text = JSON.stringify({
    ownerId: String(ownerId || ''),
    friendId: String(friendId || ''),
    row: row || {},
    del: false
  });
  return new Promise((resolve) => {
    const request = http.request({
      host: '127.0.0.1',
      port: ownerPort,
      path: '/__shard/friendmeta-patch',
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(text),
        'X-Shard-Relay': db.secret || ''
      }
    }, (response) => {
      const chunks = [];
      response.on('data', (chunk) => chunks.push(chunk));
      response.on('end', () => {
        try {
          const value = JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
          resolve(response.statusCode === 200 && value.ok === true);
        } catch (_) { resolve(false); }
      });
    });
    request.setTimeout(3000, () => request.destroy());
    request.on('error', () => resolve(false));
    request.end(text);
  });
}

"""
        friendmeta_http_proxy = """function proxyFriendMetaToChatOwner(req, res, chatId, body) {
  const ownerPort = chatOwnerPort(chatId);
  if (!ownerPort || ownerPort === PORT) return false;
  const text = JSON.stringify(body || {});
  const headers = Object.assign({}, req.headers);
  delete headers.host;
  headers['content-type'] = 'application/json';
  headers['content-length'] = Buffer.byteLength(text);
  const upstream = http.request({
    host: '127.0.0.1',
    port: ownerPort,
    path: req.url,
    method: req.method,
    headers
  }, (response) => {
    res.statusCode = response.statusCode || 502;
    Object.keys(response.headers).forEach((name) => {
      const value = response.headers[name];
      if (value === undefined
          || name === 'connection'
          || name === 'transfer-encoding') return;
      res.setHeader(name, value);
    });
    response.pipe(res);
  });
  upstream.setTimeout(5000, () => upstream.destroy());
  upstream.on('error', () => {
    if (!res.headersSent) fail(res, 503, '关系状态同步失败，请重试');
    else res.destroy();
  });
  upstream.end(text);
  return true;
}

"""
        distributed_block_helper = """async function collectBlockedAcrossShards(userId) {
  const merged = {};
  const ports = Array.from(new Set(
    [PORT].concat(chatOwnerPorts.filter(Boolean).map(Number))
  ));
  const text = JSON.stringify({
    userId: String(userId || ''),
    planHash: chatRoutePlan && chatRoutePlan.hash,
    fileSha256: chatRoutePlan && chatRoutePlan.fileHash
  });
  await Promise.all(ports.map((port) => new Promise((resolve) => {
    const request = http.request({
      host: '127.0.0.1',
      port,
      path: '/__shard/blocklist',
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(text)
      }
    }, (response) => {
      const chunks = [];
      response.on('data', (chunk) => chunks.push(chunk));
      response.on('end', () => {
        try {
          const value = JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}');
          const rows = value && value.ok && value.data && value.data.rows;
          if (rows && typeof rows === 'object') {
            Object.keys(rows).forEach((id) => {
              if (rows[id] && rows[id].block === true) merged[id] = rows[id];
            });
          }
        } catch (_) {}
        resolve();
      });
    });
    request.setTimeout(1500, () => request.destroy());
    request.on('error', () => resolve());
    request.end(text);
  })));
  return merged;
}

"""
        blocklist_route = """  if (parts[0] === 'friends' && parts[1] === 'blocklist'
      && method === 'GET') {
    const byOwner = readFriendMeta().byOwner[user.id] || {};
    const users = Object.keys(byOwner)
      .filter((id) => byOwner[id] && byOwner[id].block === true)
      .map((id) => findUser(id))
      .filter(Boolean)
      .map((target) => Object.assign(publicUserBrief(target, user.id), {
        block: true,
        blockedAt: (byOwner[target.id] && byOwner[target.id].blockedAt) || ''
      }));
    ok(res, { users });
    return;
}

"""
        blocklist_route_new = """  if (parts[0] === 'friends' && parts[1] === 'blocklist'
      && method === 'GET') {
    const byOwner = await collectBlockedAcrossShards(user.id);
    const users = Object.keys(byOwner)
      .filter((id) => byOwner[id] && byOwner[id].block === true)
      .map((id) => findUser(id))
      .filter(Boolean)
      .map((target) => Object.assign(publicUserBrief(target, user.id), {
        block: true,
        blockedAt: (byOwner[target.id] && byOwner[target.id].blockedAt) || ''
      }));
    ok(res, { users });
    return;
  }

"""
        blocklist_anchor = """  if (parts[0] === 'friends' && parts[1] === 'starred' && method === 'GET') {
"""
        relationship_route = """  if (parts[0] === 'relationships' && parts[1] === 'sync'
      && method === 'GET') {
    const since = Math.max(0, Number(query.get('since')) || 0);
    const limit = Math.max(1, Math.min(500, Number(query.get('limit')) || 200));
    const edges = new Map();
    const edgeFor = (peerId) => {
      if (!edges.has(peerId)) {
        edges.set(peerId, {
          ownerId: user.id,
          peerId,
          friendState: 'none',
          friendVersion: 0,
          blockState: 'normal',
          blockVersion: 0,
          updatedAt: ''
        });
      }
      return edges.get(peerId);
    };
    db.friendships.forEach((friendship) => {
      if (!friendship || (friendship.fromId !== user.id
          && friendship.toId !== user.id)) return;
      const peerId = friendship.fromId === user.id
        ? friendship.toId : friendship.fromId;
      const edge = edgeFor(peerId);
      const at = friendship.respondedAt || friendship.createdAt || '';
      edge.friendState = friendship.status === 'accepted' ? 'friend'
        : (friendship.status === 'pending' && friendship.fromId === user.id
          ? 'pending' : 'none');
      edge.friendVersion = Math.max(1, Date.parse(at) || 1);
      edge.updatedAt = at;
    });
    const removals = readFriendRemovals();
    Object.keys(removals).forEach((key) => {
      const ids = String(key).split('|');
      if (ids.length !== 2 || !ids.includes(user.id)) return;
      const peerId = ids[0] === user.id ? ids[1] : ids[0];
      const edge = edgeFor(peerId);
      const at = String(removals[key] || '');
      const version = Math.max(1, Date.parse(at) || 1);
      if (version >= edge.friendVersion) {
        edge.friendState = 'deleted';
        edge.friendVersion = version;
        edge.updatedAt = at || edge.updatedAt;
      }
    });
    const mine = readFriendMeta().byOwner[user.id] || {};
    Object.keys(mine).forEach((peerId) => {
      const meta = mine[peerId] || {};
      if (meta.block !== true) return;
      const edge = edgeFor(peerId);
      const at = meta.blockedAt || meta.updatedAt || '';
      edge.blockState = 'blocked';
      edge.blockVersion = Math.max(1, Date.parse(at) || 1);
      if (String(at) > String(edge.updatedAt)) edge.updatedAt = at;
    });
    const changes = Array.from(edges.values())
      .map((edge) => Object.assign({
        sequence: Math.max(edge.friendVersion, edge.blockVersion)
      }, edge))
      .filter((edge) => edge.sequence > since)
      .sort((a, b) => a.sequence - b.sequence)
      .slice(0, limit);
    ok(res, {
      changes,
      cursor: changes.length ? changes[changes.length - 1].sequence : since,
      hasMore: changes.length === limit
    });
    return;
  }

"""
        relationship_anchor = """  /* 朋友资料：备注名 / 标签 / 星标 / 朋友权限 / 拉黑（微信「设置备注和标签」那一套） */
"""
        events_route = """  if (parts[0] === 'message-events' && method === 'GET') {
    if (!messageReliability) {
      return ok(res, { events: [], sequence: 0, hasMore: false });
    }
    const after = Math.max(0, Number(query.get('after')) || 0);
    const limit = Math.min(500, Math.max(1, Number(query.get('limit')) || 200));
    const scanned = messageReliability.eventsAfter(after, limit);
    const events = scanned.filter((event) => {
      const payload = event.payload || {};
      if (event.type === 'chat.cleared') return payload.userId === user.id;
      if (event.type === 'chat.removed') return payload.ownerId === user.id;
      if (event.type === 'friend.removed') return payload.ownerId === user.id;
      const chatId = String(payload.chatId || '');
      const chat = chatId ? db.chats.find((c) => c.id === chatId) : null;
      return !!(chat && chat.memberIds.includes(user.id));
    }).map((event) => ({
      sequence: event.sequence,
      eventId: event.eventId,
      type: event.type,
      entityId: event.entityId,
      version: event.version,
      payload: event.payload,
      createdAt: event.createdAt
    }));
    ok(res, {
      events,
      sequence: scanned.length ? scanned[scanned.length - 1].sequence : after,
      hasMore: scanned.length === limit
    });
    return;
  }

"""
        events_anchor = """  if (parts[0] === 'messages' && parts[2] === 'recall' && method === 'POST') {
"""
        friendmeta_route = """    if (parsed.pathname === '/__shard/friendmeta-patch') {
      if (req.method !== 'POST') return fail(res, 405, 'Method Not Allowed');
      const supplied = String(req.headers['x-shard-relay'] || '');
      const expected = String(db.secret || '');
      const suppliedBuffer = Buffer.from(supplied);
      const expectedBuffer = Buffer.from(expected);
      if (!expected || suppliedBuffer.length !== expectedBuffer.length
          || !crypto.timingSafeEqual(suppliedBuffer, expectedBuffer)) {
        return fail(res, 403, '禁止访问');
      }
      const body = await readBody(req);
      applyFriendMetaPatch(
        str(body.ownerId, 80),
        str(body.friendId, 80),
        body.row && typeof body.row === 'object' ? body.row : null,
        body.del === true
      );
      return ok(res, { synced: true });
    }
"""
        blocklist_internal_route = """    if (parsed.pathname === '/__shard/blocklist') {
      if (req.method !== 'POST') return fail(res, 405, 'Method Not Allowed');
      const body = await readBody(req);
      if (!chatRoutePlan
          || String(body.planHash || '') !== chatRoutePlan.hash
          || String(body.fileSha256 || '') !== chatRoutePlan.fileHash) {
        return fail(res, 409, '聊天路由计划不一致');
      }
      const ownerId = str(body.userId, 80);
      const rows = ownerId
        ? (readFriendMeta().byOwner[ownerId] || {})
        : {};
      return ok(res, { rows });
    }
"""
        friendmeta_anchor = """    if (parsed.pathname === '/__shard/chat-action') {
"""
        set_meta_anchor = """    const saved = setMeta(user.id, target.id, patch);
"""
        set_meta_sync = """    const saved = setMeta(user.id, target.id, patch);
    const directChat = db.chats.find((chat) => chat && chat.type === 'direct'
      && Array.isArray(chat.memberIds)
      && chat.memberIds.includes(user.id)
      && chat.memberIds.includes(target.id));
    if (directChat && patch.block !== undefined) {
      const synced = await syncFriendMetaToChatOwner(
        directChat.id,
        user.id,
        target.id,
        saved
      );
      if (!synced) {
        return fail(res, 503, '关系状态同步失败，请重试');
      }
    }
"""

        if terminal not in source:
            if source.count(membership) != 1:
                raise RuntimeError("deliverMessage membership guard is not unique")
            source = source.replace(membership, terminal, 1)
        if summary_terminal not in source:
            if source.count(summary) != 1:
                raise RuntimeError("chatSummary return block is not unique")
            source = source.replace(summary, summary_terminal, 1)
        if "function proxyChatHttpToOwner(req, res, chatId)" not in source:
            owner_anchor = """function chatOwnerPort(chatId) {
  const count = Math.max(1, Number(process.env.SHARD_COUNT) || 1);
  if (count <= 1 || !chatRoutePlanEnforced) return PORT;
  return chatOwnerPorts[chatOwnerShard(chatRoutePlan, chatId, count)];
}
"""
            if source.count(owner_anchor) != 1:
                raise RuntimeError("chatOwnerPort block is not unique")
            source = source.replace(owner_anchor, owner_function, 1)

        upload_slot_old = """function acquireUploadSlot(res) {
  if (OPS.uploadActive >= MAX_UPLOAD_CONCURRENCY) {
    OPS.uploadRejected += 1;
    return false;
  }
  OPS.uploadActive += 1;
  let released = false;
  const release = () => {
    if (released) return;
    released = true;
    OPS.uploadActive = Math.max(0, OPS.uploadActive - 1);
  };
  res.once('finish', release);
  res.once('close', release);
  return true;
}
"""
        upload_slot_previous = """const MAX_UPLOAD_SLOT_MS = Math.max(
  15000,
  Number(process.env.MAX_UPLOAD_SLOT_MS || 120000)
);
function acquireUploadSlot(res) {
  if (OPS.uploadActive >= MAX_UPLOAD_CONCURRENCY) {
    OPS.uploadRejected += 1;
    return false;
  }
  OPS.uploadActive += 1;
  let released = false;
  const release = () => {
    if (released) return;
    released = true;
    clearTimeout(slotTimer);
    OPS.uploadActive = Math.max(0, OPS.uploadActive - 1);
  };
  const slotTimer = setTimeout(release, MAX_UPLOAD_SLOT_MS);
  if (slotTimer.unref) slotTimer.unref();
  res.once('finish', release);
  res.once('close', release);
  res.once('error', release);
  if (res.req && typeof res.req.once === 'function') {
    res.req.once('aborted', release);
    res.req.once('error', release);
  }
  return true;
}
"""
        upload_slot_new = """const MAX_UPLOAD_SLOT_MS = Math.max(
  15000,
  Number(process.env.MAX_UPLOAD_SLOT_MS || 120000)
);
const uploadWaiters = [];
function takeUploadSlot(res) {
  OPS.uploadActive += 1;
  let released = false;
  const release = () => {
    if (released) return;
    released = true;
    clearTimeout(slotTimer);
    OPS.uploadActive = Math.max(0, OPS.uploadActive - 1);
    while (uploadWaiters.length && OPS.uploadActive < MAX_UPLOAD_CONCURRENCY) {
      const waiter = uploadWaiters.shift();
      if (waiter && waiter.grant()) break;
    }
  };
  const slotTimer = setTimeout(release, MAX_UPLOAD_SLOT_MS);
  if (slotTimer.unref) slotTimer.unref();
  res.once('finish', release);
  res.once('close', release);
  res.once('error', release);
  if (res.req && typeof res.req.once === 'function') {
    res.req.once('aborted', release);
    res.req.once('error', release);
  }
  return true;
}
async function acquireUploadSlot(res) {
  if (OPS.uploadActive < MAX_UPLOAD_CONCURRENCY) return takeUploadSlot(res);
  if (uploadWaiters.length >= 512) {
    OPS.uploadRejected += 1;
    return false;
  }
  return new Promise((resolve) => {
    let settled = false;
    const waiter = {
      grant() {
        if (settled) return false;
        settled = true;
        clearTimeout(timer);
        resolve(takeUploadSlot(res));
        return true;
      },
      cancel() {
        if (settled) return;
        settled = true;
        clearTimeout(timer);
        const index = uploadWaiters.indexOf(waiter);
        if (index >= 0) uploadWaiters.splice(index, 1);
        resolve(false);
      }
    };
    const timer = setTimeout(waiter.cancel, 120000);
    if (timer.unref) timer.unref();
    uploadWaiters.push(waiter);
    res.once('close', waiter.cancel);
  });
}
"""

        meta_dispatch_anchor = """    if (!target) return fail(res, 404, '用户不存在');
    if (target.id === user.id) return fail(res, 422, '不能给自己设备注');
"""
        meta_dispatch = """    if (!target) return fail(res, 404, '用户不存在');
    if (target.id === user.id) return fail(res, 422, '不能给自己设备注');
    const directFriendChat = db.chats.find((chat) => chat && chat.type === 'direct'
      && Array.isArray(chat.memberIds)
      && chat.memberIds.includes(user.id)
      && chat.memberIds.includes(target.id));
    if (body.block !== undefined && directFriendChat
        && proxyFriendMetaToChatOwner(req, res, directFriendChat.id, body)) {
      return;
    }
"""
        if "proxyChatHttpToOwner(req, res, parts[1])" not in source:
            handle_api = source.index("async function handleApi(")
            current_user = source.index("const user = currentUser(req);",
                                         handle_api)
            if current_user - handle_api > 2000:
                raise RuntimeError("handleApi authentication anchor is missing")
            source = (
                source[:current_user]
                + "const user = currentUser(req);\n\n"
                + owner_route
                + source[current_user + len("const user = currentUser(req);\n"):]
            )
        if "parts[1] === 'blocklist'" not in source:
            if source.count(blocklist_anchor) != 1:
                raise RuntimeError("blocklist insertion point is not unique")
            source = source.replace(
                blocklist_anchor,
                blocklist_route + blocklist_anchor,
                1,
            )
        else:
            block_start = source.index(
                "  if (parts[0] === 'friends' && parts[1] === 'blocklist'"
            )
            block_end = source.index(blocklist_anchor, block_start)
            source = (
                source[:block_start]
                + blocklist_route_new
                + source[block_end:]
            )
        if "parts[0] === 'relationships' && parts[1] === 'sync'" not in source:
            if source.count(relationship_anchor) != 1:
                raise RuntimeError("relationship sync insertion point is not unique")
            source = source.replace(
                relationship_anchor,
                relationship_route + relationship_anchor,
                1,
            )
        if "parts[0] === 'message-events'" not in source:
            if source.count(events_anchor) != 1:
                raise RuntimeError("message events insertion point is not unique")
            source = source.replace(events_anchor, events_route + events_anchor, 1)
        bad_removals = "    const removals = readFriendRemovals();\n"
        safe_removals = """    let removals = {};
    try {
      const rawRemovals = readJson(
        path.join(DATA_DIR, 'friend-removals.json'),
        { pairs: {} }
      );
      removals = rawRemovals && rawRemovals.pairs
        && typeof rawRemovals.pairs === 'object'
        ? rawRemovals.pairs : {};
    } catch (_) { removals = {}; }
"""
        if bad_removals in source:
            source = source.replace(bad_removals, safe_removals, 1)
        if upload_slot_new not in source:
            if upload_slot_previous in source:
                source = source.replace(upload_slot_previous, upload_slot_new, 1)
            elif upload_slot_old in source:
                source = source.replace(upload_slot_old, upload_slot_new, 1)
            else:
                raise RuntimeError("upload slot allocator is not available")
        source = source.replace(
            "if (!acquireUploadSlot(res))",
            "if (!await acquireUploadSlot(res))"
        )
        source = source.replace(
            "    if (!messageReliability) {\n"
            "      return ok(res, { events: [], sequence: 0, hasMore: false });\n",
            "    if (typeof messageReliability === 'undefined'\n"
            "        || !messageReliability) {\n"
            "      return ok(res, { events: [], sequence: 0, hasMore: false });\n",
            1,
        )
        if "/__shard/friendmeta-patch" not in source:
            if source.count(friendmeta_anchor) != 1:
                raise RuntimeError("friendmeta relay insertion point is not unique")
            source = source.replace(
                friendmeta_anchor,
                friendmeta_route + friendmeta_anchor,
                1,
            )
        if "/__shard/blocklist" not in source:
            if source.count(friendmeta_anchor) != 1:
                raise RuntimeError("blocklist relay insertion point is not unique")
            source = source.replace(
                friendmeta_anchor,
                blocklist_internal_route + friendmeta_anchor,
                1,
            )
        if "function syncFriendMetaToChatOwner(" not in source:
            helper_anchor = (
                "function lookupRemoteUserByUsernameAcrossShards(username) {\n"
            )
            if source.count(helper_anchor) != 1:
                raise RuntimeError("friendmeta helper insertion point is not unique")
            source = source.replace(
                helper_anchor,
                friendmeta_helper + helper_anchor,
                1,
            )
        if "function proxyFriendMetaToChatOwner(" not in source:
            helper_anchor = (
                "function lookupRemoteUserByUsernameAcrossShards(username) {\n"
            )
            if source.count(helper_anchor) != 1:
                raise RuntimeError("friendmeta HTTP helper insertion point is not unique")
            source = source.replace(
                helper_anchor,
                friendmeta_http_proxy + helper_anchor,
                1,
            )
        if "function collectBlockedAcrossShards(" not in source:
            helper_anchor = (
                "function lookupRemoteUserByUsernameAcrossShards(username) {\n"
            )
            if source.count(helper_anchor) != 1:
                raise RuntimeError("distributed block helper insertion point is not unique")
            source = source.replace(
                helper_anchor,
                distributed_block_helper + helper_anchor,
                1,
            )
        source = source.replace(
            "    const mine = readFriendMeta().byOwner[user.id] || {};\n",
            "    const mine = await collectBlockedAcrossShards(user.id);\n",
            1,
        )
        if set_meta_sync in source:
            source = source.replace(set_meta_sync, set_meta_anchor, 1)
        if (
            "proxyFriendMetaToChatOwner(req, res, directFriendChat.id, body)"
            not in source
        ):
            if source.count(meta_dispatch_anchor) != 1:
                raise RuntimeError("friendmeta dispatch point is not unique")
            source = source.replace(
                meta_dispatch_anchor,
                meta_dispatch,
                1,
            )

        with sftp.open(TEMP, "wb") as handle:
            handle.write(source.encode("utf-8"))
        sftp.chmod(TEMP, 0o644)
        run(client, f"{cell['node_bin']} --check {TEMP}")
        run(client, f"cp -p {SERVER} {BACKUP}")
        run(client, f"mv {TEMP} {SERVER}")

        try:
            restart_sequentially(
                client, shards, ports, start_shard, end_shard
            )
            states = run(
                client,
                "systemctl is-active " + " ".join(shards),
            ).splitlines()
            if any(state.strip() != "active" for state in states):
                raise RuntimeError("one or more dual-cell shards are not active")
        except Exception:
            run(client, f"cp -p {BACKUP} {SERVER}")
            restart_sequentially(
                client, shards, ports, start_shard, end_shard
            )
            raise

        print(f"backup={BACKUP}")
        print("group-dismiss-state: deployed")
    finally:
        client.close()
        jump.close()


if __name__ == "__main__":
    main()
