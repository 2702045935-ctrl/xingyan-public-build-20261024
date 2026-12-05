'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');

const APPLY = process.argv.includes('--apply');
const ageArg = process.argv.find((item) => item.startsWith('--older-than-minutes='));
const minimumAgeMinutes = Math.max(
  0,
  Number(ageArg ? ageArg.split('=').slice(1).join('=') : 60) || 0
);
const cutoff = Date.now() - minimumAgeMinutes * 60 * 1000;
const tempRoot = path.resolve(os.tmpdir());
const namePattern = /^xingyan-capacity-load-[A-Za-z0-9]+$/;

function directoryBytes(directory) {
  let total = 0;
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const fullPath = path.join(directory, entry.name);
    if (entry.isSymbolicLink()) continue;
    if (entry.isDirectory()) {
      total += directoryBytes(fullPath);
    } else if (entry.isFile()) {
      try {
        total += fs.statSync(fullPath).size;
      } catch (_) {}
    }
  }
  return total;
}

const candidates = fs.readdirSync(tempRoot, { withFileTypes: true })
  .filter((entry) =>
    entry.isDirectory()
    && !entry.isSymbolicLink()
    && namePattern.test(entry.name))
  .map((entry) => {
    const fullPath = path.join(tempRoot, entry.name);
    const stat = fs.lstatSync(fullPath);
    return {
      name: entry.name,
      fullPath,
      modifiedMs: stat.mtimeMs,
      bytes: directoryBytes(fullPath)
    };
  })
  .filter((entry) => entry.modifiedMs <= cutoff)
  .sort((left, right) => left.modifiedMs - right.modifiedMs);

for (const entry of candidates) {
  const resolved = path.resolve(entry.fullPath);
  if (path.dirname(resolved) !== tempRoot
      || !namePattern.test(path.basename(resolved))) {
    throw new Error(`unsafe cleanup target: ${resolved}`);
  }
}

const totalBytes = candidates.reduce((sum, entry) => sum + entry.bytes, 0);
const summary = {
  apply: APPLY,
  tempRoot,
  minimumAgeMinutes,
  directoryCount: candidates.length,
  totalBytes,
  totalMb: Math.round(totalBytes / 1024 / 1024 * 10) / 10,
  directories: candidates.map((entry) => ({
    name: entry.name,
    modifiedAt: new Date(entry.modifiedMs).toISOString(),
    bytes: entry.bytes
  }))
};

if (APPLY) {
  for (const entry of candidates) {
    fs.rmSync(entry.fullPath, {
      recursive: true,
      force: true,
      maxRetries: 10,
      retryDelay: 100
    });
  }
  summary.removed = candidates.length;
  summary.remaining = fs.readdirSync(tempRoot, { withFileTypes: true })
    .filter((entry) => entry.isDirectory() && namePattern.test(entry.name))
    .length;
}

console.log(JSON.stringify(summary, null, 2));
