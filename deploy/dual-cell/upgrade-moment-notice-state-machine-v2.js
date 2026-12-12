#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');

const target = path.resolve(
  process.argv[2] || '/opt/xingyan-dual-cell/release-r1/server.js'
);
const v1 = '/* MOMENT_NOTICE_STATE_MACHINE_V1 */';
const v2 = '/* MOMENT_NOTICE_STATE_MACHINE_V2 */';
let source = fs.readFileSync(target, 'utf8');

if (source.includes(v2)) {
  console.log('moment notice state machine v2 already installed');
  process.exit(0);
}
if (!source.includes(v1)) {
  throw new Error('moment notice state machine v1 is not installed');
}

const oldList = `    const rows = mine.slice(-limit).reverse()
      .filter((r) => momentNoticeState(r) !== 'retracted'
        && db.moments.some((m) => m.id === r.momentId))
      .map((r) => publicMomentNotice(r, user.id));
    ok(res, { items: rows, unread: momentNoticeUnread(user.id), total: mine.length });`;
const nextList = `    const active = mine.filter((r) =>
      momentNoticeState(r) !== 'retracted'
        && db.moments.some((m) => m.id === r.momentId));
    const rows = active.slice(-limit).reverse()
      .map((r) => publicMomentNotice(r, user.id));
    ok(res, {
      items: rows,
      unread: momentNoticeUnread(user.id),
      total: active.length
    });`;

if (!source.includes(oldList)) {
  throw new Error('moment notice state machine: active-list filter is missing');
}
source = source.replace(oldList, nextList).replace(v1, v2);
fs.writeFileSync(target + '.tmp-notice-state-v2', source, 'utf8');
fs.renameSync(target + '.tmp-notice-state-v2', target);
console.log('moment notice state machine upgraded to v2: ' + target);
