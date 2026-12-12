#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');

const target = path.resolve(
  process.argv[2] || '/opt/xingyan-dual-cell/release-r1/server.js'
);
const v2 = '/* MOMENT_NOTICE_STATE_MACHINE_V2 */';
const v3 = '/* MOMENT_NOTICE_STATE_MACHINE_V3 */';
let source = fs.readFileSync(target, 'utf8');

if (source.includes(v3)) {
  console.log('moment notice state machine v3 already installed');
  process.exit(0);
}
if (!source.includes(v2)) {
  throw new Error('moment notice state machine v2 is not installed');
}

function replaceOnce(from, to, label) {
  const first = source.indexOf(from);
  if (first < 0) throw new Error('missing ' + label);
  if (source.indexOf(from, first + from.length) >= 0) {
    throw new Error('ambiguous ' + label);
  }
  source = source.slice(0, first) + to + source.slice(first + from.length);
}

replaceOnce(
  `  let thumb = '';
  if (m && Array.isArray(m.images) && m.images.length) thumb = String(m.images[0] || '');
  const preview = m ? String(m.content || '').slice(0, 60) : '';`,
  `  let thumb = '';
  if (m && Array.isArray(m.images) && m.images.length) thumb = String(m.images[0] || '');
  if (!thumb) thumb = String(row.momentThumb || '').slice(0, 2000);
  const preview = m
    ? String(m.content || '').slice(0, 60)
    : String(row.momentPreview || '').slice(0, 60);`,
  'notice snapshot fallback'
);

replaceOnce(
  `    avatar: u.avatarPath || u.avatar || '',
    deleted: !m
  };`,
  `    avatar: u.avatarPath || u.avatar || '',
    deleted: false
  };`,
  'notice deletion state'
);

replaceOnce(
  `function pushMomentNotice(toUserId, fromUserId, kind, momentId, text, extra) {
  if (!toUserId || !fromUserId || toUserId === fromUserId) return;
  const row = {`,
  `function pushMomentNotice(toUserId, fromUserId, kind, momentId, text, extra) {
  if (!toUserId || !fromUserId || toUserId === fromUserId) return;
  const moment = db.moments.find((item) => item && item.id === momentId);
  const row = {`,
  'notice moment lookup'
);

replaceOnce(
  `    commentId: (extra && extra.commentId) || '',
    text: String(text || '').slice(0, 120),
    state: 'unread',
    at: now()
  };`,
  `    commentId: (extra && extra.commentId) || '',
    text: String(text || '').slice(0, 120),
    momentPreview: String((moment && moment.content) || '').slice(0, 60),
    momentThumb: String(
      (moment && Array.isArray(moment.images) && moment.images[0]) || ''
    ).slice(0, 2000),
    state: 'unread',
    at: now()
  };`,
  'notice moment snapshot'
);

replaceOnce(
  `    const active = mine.filter((r) =>
      momentNoticeState(r) !== 'retracted'
        && db.moments.some((m) => m.id === r.momentId));`,
  `    const active = mine.filter((r) =>
      momentNoticeState(r) !== 'retracted');`,
  'notice owner-shard filter'
);

replaceOnce(
  `  if (parts[0] === 'moments' && method === 'GET' && parts.length === 1) {`,
  `  if (parts[0] === 'moments' && parts.length === 2 && method === 'GET') {
    syncMomentStoreFromDisk(false);
    const moment = db.moments.find((row) => row && row.id === parts[1]);
    if (!moment) return fail(res, 404, '动态不存在');
    if (!momentAudience(moment.authorId).includes(user.id)) {
      return fail(res, 403, '看不到这条动态');
    }
    ok(res, { moment: visibleMoment(moment, user.id) });
    return;
  }

  if (parts[0] === 'moments' && method === 'GET' && parts.length === 1) {`,
  'single moment fetch'
);

source = source.replace(v2, v3);
fs.writeFileSync(target + '.tmp-notice-state-v3', source, 'utf8');
fs.renameSync(target + '.tmp-notice-state-v3', target);
console.log('moment notice state machine upgraded to v3: ' + target);
