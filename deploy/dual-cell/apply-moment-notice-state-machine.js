#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');

const target = path.resolve(
  process.argv[2] || '/opt/xingyan-dual-cell/release-r1/server.js'
);
const marker = '/* MOMENT_NOTICE_STATE_MACHINE_V2 */';
let source = fs.readFileSync(target, 'utf8');

function requireText(fragment, label) {
  if (!source.includes(fragment)) {
    throw new Error('moment notice state machine: missing ' + label);
  }
}

function replaceOnce(from, to, label) {
  requireText(from, label);
  const first = source.indexOf(from);
  if (source.indexOf(from, first + from.length) >= 0) {
    throw new Error('moment notice state machine: ambiguous ' + label);
  }
  source = source.slice(0, first) + to + source.slice(first + from.length);
}

if (source.includes(marker)) {
  console.log('moment notice state machine already installed');
  process.exit(0);
}

const helper = `${marker}
const MOMENT_NOTICE_STATES = new Set(['unread', 'seen', 'retracted']);
function momentNoticeState(row) {
  if (!row || typeof row !== 'object') return '';
  const state = String(row.state || '');
  if (MOMENT_NOTICE_STATES.has(state)) return state;
  const last = String(db.momentNoticeSeen[row.toUserId] || '');
  const migrated = String(row.at || '') > last ? 'unread' : 'seen';
  row.state = migrated;
  return migrated;
}
function broadcastMomentNoticeState(notice) {
  if (!notice || !notice.id || !MULTI_SHARD || GW_MODE) return;
  for (let i = 0; i < SHARD_COUNT; i += 1) {
    if (i === SHARD_ID) continue;
    try {
      BUS.sendToShard(shardName(i), {
        type: 'momentnotice',
        notice: notice
      });
    } catch (_) { }
  }
}
function broadcastMomentNoticeSeen(userId, at) {
  if (!userId || !at || !MULTI_SHARD || GW_MODE) return;
  for (let i = 0; i < SHARD_COUNT; i += 1) {
    if (i === SHARD_ID) continue;
    try {
      BUS.sendToShard(shardName(i), {
        type: 'momentnoticeseen',
        userId: userId,
        at: at
      });
    } catch (_) { }
  }
}

`;

replaceOnce(
  'function momentNoticeUnread(userId) {',
  helper + 'function momentNoticeUnread(userId) {',
  'unread function'
);

replaceOnce(
  `function momentNoticeUnread(userId) {
  const last = db.momentNoticeSeen[userId] || '';
  let n = 0;
  for (let i = db.momentNotices.length - 1; i >= 0; i -= 1) {
    const r = db.momentNotices[i];
    if (r.toUserId !== userId) continue;
    if (String(r.at) > String(last)) n += 1;
  }
  return n;
}`,
  `function momentNoticeUnread(userId) {
  let n = 0;
  for (let i = db.momentNotices.length - 1; i >= 0; i -= 1) {
    const r = db.momentNotices[i];
    if (r.toUserId !== userId) continue;
    if (momentNoticeState(r) === 'unread') n += 1;
  }
  return n;
}`,
  'unread body'
);

replaceOnce(
  '    kind: row.kind,                       // like / comment / reply\n',
  '    kind: row.kind,                       // like / comment / reply\n'
    + '    state: momentNoticeState(row),\n',
  'public notice state'
);

replaceOnce(
  `    commentId: (extra && extra.commentId) || '',
    text: String(text || '').slice(0, 120),
    at: now()
  };`,
  `    commentId: (extra && extra.commentId) || '',
    text: String(text || '').slice(0, 120),
    state: 'unread',
    at: now()
  };`,
  'notice creation state'
);

replaceOnce(
  `  saveMomentNotices();
  /* 对方在线就立刻推一条（连未读数一起带上），离线就等他下次进来拉 */`,
  `  saveMomentNotices();
  broadcastMomentNoticeState(row);
  /* 对方在线就立刻推一条（连未读数一起带上），离线就等他下次进来拉 */`,
  'notice replication'
);

replaceOnce(
  `  if (parts[0] === 'moments' && parts[1] === 'notices' && parts.length === 3
      && parts[2] === 'seen' && method === 'POST') {
    db.momentNoticeSeen[user.id] = now();
    saveMomentNotices();
    ok(res, { unread: 0 });
    return;
  }`,
  `  if (parts[0] === 'moments' && parts[1] === 'notices' && parts.length === 3
      && parts[2] === 'seen' && method === 'POST') {
    const seenAt = now();
    db.momentNoticeSeen[user.id] = seenAt;
    db.momentNotices.forEach((row) => {
      if (row.toUserId === user.id && momentNoticeState(row) === 'unread') {
        row.state = 'seen';
      }
    });
    saveMomentNotices();
    broadcastMomentNoticeSeen(user.id, seenAt);
    ok(res, { unread: 0 });
    return;
  }`,
  'seen route'
);

replaceOnce(
  `    const rows = mine.slice(-limit).reverse()
      .filter((r) => db.moments.some((m) => m.id === r.momentId))
      .map((r) => publicMomentNotice(r, user.id));`,
  `    const active = mine.filter((r) =>
      momentNoticeState(r) !== 'retracted'
        && db.moments.some((m) => m.id === r.momentId));
    const rows = active.slice(-limit).reverse()
      .map((r) => publicMomentNotice(r, user.id));`,
  'notice list filter'
);

replaceOnce(
  `      for (let i = db.momentNotices.length - 1; i >= 0; i -= 1) {
        const r = db.momentNotices[i];
        if (r.momentId === m.id && r.fromUserId === user.id && r.kind === 'like') db.momentNotices.splice(i, 1);
      }
      saveMomentNotices();`,
  `      const retracted = db.momentNotices.filter((r) =>
        r.momentId === m.id
          && r.fromUserId === user.id
          && r.kind === 'like'
          && momentNoticeState(r) !== 'retracted');
      retracted.forEach((r) => { r.state = 'retracted'; });
      saveMomentNotices();
      retracted.forEach((r) => broadcastMomentNoticeState(r));`,
  'unlike retraction'
);

replaceOnce(
  `    for (let i = db.momentNotices.length - 1; i >= 0; i -= 1) {
      if (db.momentNotices[i].commentId === c.id) db.momentNotices.splice(i, 1);
    }
    saveMomentNotices();`,
  `    const retracted = db.momentNotices.filter((r) =>
      r.commentId === c.id && momentNoticeState(r) !== 'retracted');
    retracted.forEach((r) => { r.state = 'retracted'; });
    saveMomentNotices();
    retracted.forEach((r) => broadcastMomentNoticeState(r));`,
  'comment retraction'
);

replaceOnce(
  `    if (p.type === 'friendmetapatch') {             // 备注 / 拉黑 / 朋友圈权限跨分片同步`,
  `    if (p.type === 'momentnotice') {
      const notice = p.notice;
      if (!notice || !notice.id || !notice.toUserId) return;
      const index = db.momentNotices.findIndex((row) =>
        row && String(row.id) === String(notice.id));
      const incomingState = MOMENT_NOTICE_STATES.has(String(notice.state || ''))
        ? String(notice.state)
        : 'unread';
      const seenAt = String(db.momentNoticeSeen[notice.toUserId] || '');
      const effectiveState = incomingState === 'unread'
        && String(notice.at || '') <= seenAt
        ? 'seen'
        : incomingState;
      if (index >= 0) {
        const previousState = momentNoticeState(db.momentNotices[index]);
        notice.state = previousState === 'retracted'
          || (previousState === 'seen' && effectiveState === 'unread')
          ? previousState
          : effectiveState;
        db.momentNotices[index] = notice;
      } else {
        notice.state = effectiveState;
        db.momentNotices.push(notice);
      }
      db.momentNotices.sort((a, b) =>
        String(a.at || '').localeCompare(String(b.at || '')));
      if (db.momentNotices.length > 2000) {
        db.momentNotices.splice(0, db.momentNotices.length - 2000);
      }
      saveMomentNotices();
      return;
    }
    if (p.type === 'momentnoticeseen') {
      const userId = String(p.userId || '');
      const at = String(p.at || '');
      if (userId && at && at > String(db.momentNoticeSeen[userId] || '')) {
        db.momentNoticeSeen[userId] = at;
        db.momentNotices.forEach((row) => {
          if (row.toUserId === userId
              && String(row.at || '') <= at
              && momentNoticeState(row) === 'unread') {
            row.state = 'seen';
          }
        });
        saveMomentNotices();
      }
      return;
    }
    if (p.type === 'friendmetapatch') {             // 备注 / 拉黑 / 朋友圈权限跨分片同步`,
  'bus state transitions'
);

fs.writeFileSync(target + '.tmp-notice-state', source, 'utf8');
fs.renameSync(target + '.tmp-notice-state', target);
console.log('moment notice state machine installed: ' + target);
