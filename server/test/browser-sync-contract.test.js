'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');

const source = fs.readFileSync(
  path.join(__dirname, '..', 'server.js'),
  'utf8'
);

assert(source.includes("const BROWSER_SYNC_FILE = 'browser-sync.json'"));
assert(source.includes(
  "parts[0] === 'browser' && parts[1] === 'sync'"
));
assert(source.includes(
  'mergeBrowserSyncRows(history, body.history, 200)'
));
assert(source.includes(
  'mergeBrowserSyncRows(bookmarks, body.bookmarks, 500)'
));
assert(source.includes(
  "if (!syncedUser) return fail(res, 401, '请先登录')"
));
assert(source.includes('/^https?:\\/\\//i.test(row.url)'));

console.log('browser-sync-contract: passed');
