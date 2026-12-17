'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const {
  MomentNearbyRankingKernel
} = require('../lib/moment-nearby-ranking');

const dir = fs.mkdtempSync(
  path.join(os.tmpdir(), 'xingyan-moment-nearby-')
);
const file = path.join(dir, 'events.json');
const kernel = new MomentNearbyRankingKernel({ file });
const now = Date.parse('2026-12-17T12:00:00.000Z');

const items = [
  {
    id: 'near',
    authorId: 'a1',
    createdAt: new Date(now - 2 * 3600 * 1000).toISOString(),
    distanceKm: 0.3,
    likesCount: 2,
    commentsCount: 0,
    location: '静安'
  },
  {
    id: 'social',
    authorId: 'a2',
    createdAt: new Date(now - 18 * 3600 * 1000).toISOString(),
    distanceKm: 2.4,
    likesCount: 5,
    commentsCount: 2,
    engagedUserIds: ['friend-1', 'friend-2'],
    commenterIds: ['friend-3'],
    location: '徐汇'
  },
  {
    id: 'far-old',
    authorId: 'a3',
    createdAt: new Date(now - 240 * 3600 * 1000).toISOString(),
    distanceKm: 7.8,
    likesCount: 0,
    commentsCount: 0,
    location: '浦东'
  },
  {
    id: 'dup-1',
    authorId: 'noisy',
    createdAt: new Date(now - 3600 * 1000).toISOString(),
    distanceKm: 0.5,
    likesCount: 30,
    commentsCount: 12,
    location: '静安'
  },
  {
    id: 'dup-2',
    authorId: 'noisy',
    createdAt: new Date(now - 7200 * 1000).toISOString(),
    distanceKm: 0.4,
    likesCount: 25,
    commentsCount: 10,
    location: '静安'
  },
  {
    id: 'dup-3',
    authorId: 'noisy',
    createdAt: new Date(now - 10800 * 1000).toISOString(),
    distanceKm: 0.6,
    likesCount: 22,
    commentsCount: 9,
    location: '静安'
  }
];

const ranked = kernel.rank('viewer-1', items, {
  friendIds: ['friend-1', 'friend-2', 'friend-3'],
  radiusKm: 8,
  limit: 6,
  now
});
assert.ok(ranked.length >= 5);
assert.ok(ranked.every((row) => row.score >= 0));
assert.ok(
  ranked.findIndex((row) => row.item.id === 'near')
    < ranked.findIndex((row) => row.item.id === 'far-old'),
  'close fresh content must outrank far stale content'
);
assert.strictEqual(
  ranked.find((row) => row.item.id === 'social').reason,
  'mutual'
);
const noisyPositions = ranked
  .map((row, index) => row.item.authorId === 'noisy' ? index : -1)
  .filter((index) => index >= 0);
assert.ok(
  noisyPositions.length <= 2,
  'reranking must cap a single author in the first page'
);

kernel.record('viewer-1', [
  {
    type: 'not_interested',
    itemId: 'near',
    authorId: 'a1',
    at: now
  }
]);
const suppressed = kernel.rank('viewer-1', items, {
  friendIds: [],
  radiusKm: 8,
  limit: 6,
  now
});
assert.ok(
  !suppressed.some((row) => row.item.authorId === 'a1'),
  'not interested must suppress that author for the learning window'
);

const firstUser = kernel.rank('viewer-a', items, {
  radiusKm: 8,
  limit: 6,
  now
});
const secondUser = kernel.rank('viewer-b', items, {
  radiusKm: 8,
  limit: 6,
  now
});
assert.deepStrictEqual(
  new Set(firstUser.map((row) => row.item.id)),
  new Set(secondUser.map((row) => row.item.id)),
  'every candidate should remain in the recalled pool'
);

fs.rmSync(dir, { recursive: true, force: true });
console.log('moment-nearby-ranking: passed');
