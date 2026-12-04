#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');
const { MessageReliabilityStore } = require('../lib/message-reliability');

const databaseFile = path.resolve(process.argv[2] || '');
if (!databaseFile || !fs.existsSync(databaseFile)) {
  console.error('usage: node server/tools/message-storage-report.js <database-file>');
  process.exit(2);
}

const store = new MessageReliabilityStore({ databaseFile });
try {
  const stats = store.storageStats();
  const pages = store.db.prepare('PRAGMA page_count').get();
  const pageSize = store.db.prepare('PRAGMA page_size').get();
  const free = store.db.prepare('PRAGMA freelist_count').get();
  let objects = [];
  try {
    objects = store.db.prepare(`
      SELECT name, SUM(pgsize) AS bytes
      FROM dbstat
      GROUP BY name
      ORDER BY bytes DESC
    `).all().map((row) => ({
      name: String(row.name || ''),
      bytes: Number(row.bytes) || 0
    }));
  } catch (_) { /* dbstat is optional */ }
  console.log(JSON.stringify({
    databaseFile,
    databaseBytes: fs.statSync(databaseFile).size,
    pageCount: Number(pages.page_count) || 0,
    pageSize: Number(pageSize.page_size) || 0,
    freePages: Number(free.freelist_count) || 0,
    objects,
    ...stats
  }, null, 2));
} finally {
  store.close();
}
