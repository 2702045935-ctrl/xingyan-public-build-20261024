#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');
const { MessageReliabilityStore } = require('../lib/message-reliability');

function arg(name, fallback) {
  const prefix = `--${name}=`;
  const value = process.argv.slice(2).find((item) => item.startsWith(prefix));
  return value ? value.slice(prefix.length) : fallback;
}

const databaseFile = path.resolve(arg('database', ''));
if (!databaseFile || !fs.existsSync(databaseFile)) {
  console.error('usage: node server/tools/message-storage-compact.js --database=<file> [--vacuum=1]');
  process.exit(2);
}

const store = new MessageReliabilityStore({ databaseFile });
const startedAt = Date.now();
let messages = 0;
let events = 0;
try {
  for (;;) {
    const changedMessages = store.compactLegacyMessages(5000);
    const changedEvents = store.compactMessageCreatedEvents(10000);
    messages += changedMessages;
    events += changedEvents;
    if (!changedMessages && !changedEvents) break;
    if (Date.now() - startedAt > 55_000) {
      console.log(JSON.stringify({
        complete: false,
        messages,
        events,
        elapsedMs: Date.now() - startedAt,
        stats: store.storageStats()
      }, null, 2));
      process.exitCode = 3;
      break;
    }
  }
  if (!process.exitCode && ['1', 'true', 'yes', 'on'].includes(
    String(arg('vacuum', '0')).toLowerCase()
  )) {
    store.db.exec('VACUUM');
  }
  if (!process.exitCode) {
    console.log(JSON.stringify({
      complete: true,
      messages,
      events,
      databaseBytes: fs.statSync(databaseFile).size,
      elapsedMs: Date.now() - startedAt,
      stats: store.storageStats()
    }, null, 2));
  }
} finally {
  store.close();
}
