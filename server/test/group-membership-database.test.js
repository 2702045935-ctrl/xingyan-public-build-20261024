'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const {
  GroupMembershipDatabase,
  memberDigest
} = require('../lib/group-membership-database');

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-membership-db-'));
const file = path.join(root, 'group-memberships.sqlite3');
const directory = new GroupMembershipDatabase({ file });

try {
  const groupA = Array.from({ length: 10000 }, (_, index) => `a-${index}`);
  const groupB = Array.from({ length: 10000 }, (_, index) => `b-${index}`);
  directory.replaceGroups([
    { chatId: 'group-a', members: groupA },
    { chatId: 'group-b', members: groupB }
  ], { batchSize: 1 });

  assert.strictEqual(directory.count('group-a'), 10000);
  assert.strictEqual(directory.count('group-b'), 10000);
  assert.strictEqual(directory.contains('group-a', 'a-9999'), true);
  assert.strictEqual(directory.contains('group-a', 'b-9999'), false);
  assert.strictEqual(directory.contains('group-b', 'b-9999'), true);
  assert.deepStrictEqual(directory.groupsForUser('a-9999'), ['group-a']);
  assert.deepStrictEqual(directory.groupsForUser('b-9999'), ['group-b']);

  const page = directory.page('group-a', 9980, 100);
  assert.deepStrictEqual(page.members, groupA.slice().sort().slice(9980));
  assert.strictEqual(page.memberCount, 10000);
  assert.strictEqual(page.hasMore, false);

  const all = directory.all('group-a');
  assert.strictEqual(all.length, 10000);
  assert.strictEqual(memberDigest(all), memberDigest(groupA.slice().sort()));

  directory.replaceGroup('group-a', ['a-1', 'a-2']);
  assert.strictEqual(directory.count('group-a'), 2);
  assert.deepStrictEqual(directory.groupsForUser('a-9999'), []);

  directory.removeGroup('group-b');
  assert.strictEqual(directory.hasGroup('group-b'), false);
  assert.deepStrictEqual(directory.groupsForUser('b-9999'), []);
  console.log('group-membership-database: passed');
} finally {
  directory.close();
  fs.rmSync(root, { recursive: true, force: true });
}
