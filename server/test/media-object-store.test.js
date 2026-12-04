'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const os = require('os');
const path = require('path');
const {
  MediaObjectStore,
  MediaObjectError,
  MAGIC,
  HEADER_BYTES
} = require('../lib/media-object-store');

function sha256(buffer) {
  return crypto.createHash('sha256').update(buffer).digest('hex');
}

async function main() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-media-objects-'));
  const secret = 'media-object-test-secret';
  const payload = crypto.randomBytes(2 * 1024 * 1024 + 37);
  let store = new MediaObjectStore({
    rootDir: root,
    secret,
    orphanGraceMs: 0,
    stagingGraceMs: 0
  });

  try {
    const first = await store.put(payload, {
      ownerId: 'u1',
      name: 'photo.jpg',
      mime: 'image/jpeg',
      expectedSha256: sha256(payload)
    });
    assert.strictEqual(first.objectId, sha256(payload));
    assert.strictEqual(first.size, payload.length);
    assert.strictEqual(first.deduplicated, false);
    assert.ok(first.referenceId.startsWith('objref_'));

    const second = await store.put(payload, {
      ownerId: 'u2',
      name: 'same-photo.jpg',
      mime: 'image/jpeg'
    });
    assert.strictEqual(second.objectId, first.objectId);
    assert.notStrictEqual(second.referenceId, first.referenceId);
    assert.strictEqual(second.deduplicated, true);

    const stats = store.stats();
    assert.strictEqual(stats.objects, 1);
    assert.strictEqual(stats.references, 2);
    assert.strictEqual(stats.logicalBytes, payload.length);

    assert.ok(store.read(first.referenceId).equals(payload));
    assert.ok(store.readRange(first.referenceId, 17, 120_000)
      .equals(payload.subarray(17, 120_001)));
    assert.strictEqual(store.verify(first.referenceId).ok, true);
    const objectRow = store.get(first.referenceId);
    const encrypted = fs.readFileSync(objectRow.file);
    assert.ok(encrypted.subarray(0, 4).equals(MAGIC));
    assert.ok(!encrypted.subarray(HEADER_BYTES).equals(payload),
      'media objects must not be stored as plaintext');
    encrypted[HEADER_BYTES + 11] ^= 0xff;
    fs.writeFileSync(objectRow.file, encrypted);
    assert.strictEqual(store.verify(first.referenceId).ok, false);
    encrypted[HEADER_BYTES + 11] ^= 0xff;
    fs.writeFileSync(objectRow.file, encrypted);
    assert.strictEqual(store.verify(first.referenceId).ok, true);

    const staleStaging = path.join(store.stagingDir, 'stale.part');
    fs.writeFileSync(staleStaging, 'stale');
    const staleTime = new Date(Date.now() - 10_000);
    fs.utimesSync(staleStaging, staleTime, staleTime);
    assert.strictEqual(store.gc({ stagingGraceMs: 0 }).stagingRemoved, 1);

    const duplicateStorm = await Promise.all(
      Array.from({ length: 8 }, (_, index) => store.put(payload, {
        ownerId: 'storm-' + index,
        name: 'storm-' + index + '.jpg',
        mime: 'image/jpeg'
      }))
    );
    assert.strictEqual(new Set(duplicateStorm.map((row) => row.objectId)).size, 1);
    assert.strictEqual(store.stats().objects, 1);
    assert.strictEqual(store.stats().references, 10);
    assert.ok(store.read(first.referenceId).equals(payload));

    await assert.rejects(
      store.put(Buffer.from('bad hash'), {
        ownerId: 'u3',
        name: 'bad.bin',
        mime: 'application/octet-stream',
        expectedSha256: '0'.repeat(64)
      }),
      (error) => error instanceof MediaObjectError && error.status === 422
    );

    const concurrent = await Promise.all(
      Array.from({ length: 12 }, (_, index) => store.put(payload, {
        ownerId: 'ref-' + index,
        name: 'ref-' + index + '.jpg',
        mime: 'image/jpeg'
      }))
    );
    assert.strictEqual(new Set(concurrent.map((row) => row.objectId)).size, 1);
    assert.strictEqual(store.stats().references, 22);
    assert.ok(store.read(first.referenceId).equals(payload));

    store.close();
    store = new MediaObjectStore({
      rootDir: root,
      secret,
      orphanGraceMs: 0,
      stagingGraceMs: 0
    });
    assert.ok(store.read(first.referenceId).equals(payload));

    for (const row of [first, second, ...duplicateStorm, ...concurrent]) {
      store.release(row.referenceId);
    }
    assert.strictEqual(store.stats().references, 0);
    const collected = store.gc({ orphanGraceMs: 0, stagingGraceMs: 0 });
    assert.strictEqual(collected.objectsRemoved, 1);
    assert.strictEqual(store.stats().objects, 0);

    await assert.rejects(
      Promise.resolve().then(() => store.read(first.referenceId)),
      (error) => error instanceof MediaObjectError && error.status === 404
    );

    const quotaRoot = fs.mkdtempSync(path.join(os.tmpdir(), 'xingyan-media-quota-'));
    const quotaStore = new MediaObjectStore({
      rootDir: quotaRoot,
      secret,
      maxTotalBytes: 128
    });
    try {
      await assert.rejects(
        quotaStore.put(Buffer.alloc(256, 1), {
          ownerId: 'quota',
          name: 'quota.bin',
          mime: 'application/octet-stream'
        }),
        (error) => error instanceof MediaObjectError && error.status === 507
      );
      assert.strictEqual(quotaStore.stats().objects, 0);
    } finally {
      quotaStore.close();
      fs.rmSync(quotaRoot, { recursive: true, force: true });
    }

    console.log('media-object-store: passed');
  } finally {
    try { store.close(); } catch (_) {}
    fs.rmSync(root, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
