'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { Readable, Transform } = require('stream');
const { pipeline } = require('stream/promises');
const { DatabaseSync } = require('node:sqlite');

const MAGIC = Buffer.from('MOR1');
const HEADER_BYTES = 20;
const DEFAULT_MAX_BYTES = 2 * 1024 * 1024 * 1024;
const DEFAULT_ORPHAN_GRACE_MS = 7 * 24 * 60 * 60 * 1000;
const DEFAULT_STAGING_GRACE_MS = 24 * 60 * 60 * 1000;
const HASH_RE = /^[a-f0-9]{64}$/;
const REFERENCE_RE = /^objref_[a-f0-9]{32}$/;

class MediaObjectError extends Error {
  constructor(status, message, details) {
    super(message);
    this.name = 'MediaObjectError';
    this.status = status;
    this.details = details || null;
  }
}

function safeText(value, limit) {
  return String(value == null ? '' : value)
    .replace(/[\u0000-\u001f\u007f]/g, '')
    .trim()
    .slice(0, limit);
}

function safeFilename(value) {
  const name = safeText(path.basename(String(value || 'file')), 180);
  return name || 'file';
}

function safeMime(value) {
  const mime = String(value || 'application/octet-stream')
    .toLowerCase()
    .trim();
  return /^[a-z0-9][a-z0-9.+-]*\/[a-z0-9][a-z0-9.+-]*$/.test(mime)
    ? mime.slice(0, 120)
    : 'application/octet-stream';
}

function extensionFor(name, mime) {
  const fromName = path.extname(name).toLowerCase();
  if (/^\.[a-z0-9]{1,8}$/.test(fromName)) return fromName;
  if (mime === 'image/jpeg') return '.jpg';
  if (mime === 'image/png') return '.png';
  if (mime === 'video/quicktime') return '.mov';
  if (mime.startsWith('video/')) return '.mp4';
  if (mime === 'audio/mpeg') return '.mp3';
  if (mime.startsWith('audio/')) return '.m4a';
  if (mime === 'application/pdf') return '.pdf';
  return '.bin';
}

function sha256Text(value) {
  return HASH_RE.test(String(value || '').toLowerCase());
}

function referenceId() {
  return 'objref_' + crypto.randomBytes(16).toString('hex');
}

function counterAt(ivRaw, blockIndex) {
  const counter = Buffer.from(ivRaw);
  let add = blockIndex;
  for (let index = 15; index >= 0 && add > 0; index -= 1) {
    const sum = counter[index] + (add % 256);
    counter[index] = sum & 0xff;
    add = Math.floor(add / 256) + (sum > 255 ? 1 : 0);
  }
  return counter;
}

function sourceStream(source) {
  if (Buffer.isBuffer(source) || source instanceof Uint8Array) {
    return Readable.from([Buffer.from(source)]);
  }
  if (typeof source === 'string') return fs.createReadStream(source);
  if (source && typeof source.pipe === 'function') return source;
  throw new MediaObjectError(400, '媒体内容来源不正确');
}

function syncDirectory(directory) {
  let fd = null;
  try {
    fd = fs.openSync(directory, 'r');
    fs.fsyncSync(fd);
  } catch (_) {
    // Windows cannot fsync a directory handle. The file itself is still
    // fsynced before the atomic rename.
  } finally {
    if (fd !== null) {
      try { fs.closeSync(fd); } catch (_) {}
    }
  }
}

function syncFile(file) {
  let fd = null;
  try {
    fd = fs.openSync(file, 'r+');
    fs.fsyncSync(fd);
  } finally {
    if (fd !== null) {
      try { fs.closeSync(fd); } catch (_) {}
    }
  }
}

class MediaObjectStore {
  constructor(options) {
    const opts = options || {};
    const rootDir = path.resolve(String(opts.rootDir || ''));
    if (!rootDir) throw new Error('rootDir is required');
    const secret = String(opts.secret || '');
    if (!secret) throw new Error('secret is required');

    this.rootDir = rootDir;
    this.stagingDir = path.join(rootDir, 'staging');
    this.objectsDir = path.join(rootDir, 'objects');
    this.databaseFile = path.resolve(
      String(opts.databaseFile || path.join(rootDir, 'media-objects.sqlite3'))
    );
    this.maxBytes = Math.max(
      1,
      Math.min(
        DEFAULT_MAX_BYTES,
        Number(opts.maxBytes) || DEFAULT_MAX_BYTES
      )
    );
    this.maxTotalBytes = Math.max(0, Number(opts.maxTotalBytes) || 0);
    const configuredOrphanGrace = Number(opts.orphanGraceMs);
    const configuredStagingGrace = Number(opts.stagingGraceMs);
    this.orphanGraceMs = Number.isFinite(configuredOrphanGrace)
      ? Math.max(0, configuredOrphanGrace)
      : DEFAULT_ORPHAN_GRACE_MS;
    this.stagingGraceMs = Number.isFinite(configuredStagingGrace)
      ? Math.max(0, configuredStagingGrace)
      : DEFAULT_STAGING_GRACE_MS;
    this.key = crypto.createHmac('sha256', secret)
      .update('media-object-store:v1')
      .digest();
    this.closed = false;

    for (const directory of [
      this.rootDir,
      this.stagingDir,
      this.objectsDir,
      path.dirname(this.databaseFile)
    ]) {
      fs.mkdirSync(directory, { recursive: true });
    }

    this.db = new DatabaseSync(this.databaseFile);
    try { fs.chmodSync(this.databaseFile, 0o600); } catch (_) {}
    this.db.exec(`
      PRAGMA journal_mode = WAL;
      PRAGMA synchronous = FULL;
      PRAGMA foreign_keys = ON;
      PRAGMA busy_timeout = 10000;

      CREATE TABLE IF NOT EXISTS media_objects (
        object_id TEXT PRIMARY KEY,
        size INTEGER NOT NULL CHECK(size > 0),
        mime TEXT NOT NULL,
        storage_name TEXT NOT NULL UNIQUE,
        iv_hex TEXT NOT NULL,
        ref_count INTEGER NOT NULL DEFAULT 0 CHECK(ref_count >= 0),
        state TEXT NOT NULL DEFAULT 'live',
        created_at TEXT NOT NULL,
        last_access_at TEXT NOT NULL
      ) WITHOUT ROWID;

      CREATE TABLE IF NOT EXISTS media_references (
        reference_id TEXT PRIMARY KEY,
        object_id TEXT NOT NULL,
        owner_id TEXT NOT NULL DEFAULT '',
        original_name TEXT NOT NULL DEFAULT '',
        mime TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY(object_id) REFERENCES media_objects(object_id)
          ON DELETE RESTRICT
      ) WITHOUT ROWID;

      CREATE INDEX IF NOT EXISTS media_references_object
        ON media_references(object_id);
      CREATE INDEX IF NOT EXISTS media_references_owner
        ON media_references(owner_id, created_at DESC);
    `);
  }

  assertOpen() {
    if (this.closed) throw new MediaObjectError(503, '媒体对象存储已关闭');
  }

  transaction(work) {
    this.db.exec('BEGIN IMMEDIATE');
    try {
      const result = work();
      this.db.exec('COMMIT');
      return result;
    } catch (error) {
      try { this.db.exec('ROLLBACK'); } catch (_) {}
      throw error;
    }
  }

  objectPath(storageName) {
    const relative = String(storageName || '').replace(/\\/g, '/');
    if (!relative || relative.startsWith('/') || relative.includes('..')) {
      throw new Error('invalid media object storage name');
    }
    const full = path.resolve(this.objectsDir, relative);
    const prefix = this.rootDir + path.sep;
    if (!full.startsWith(prefix)) throw new Error('media object escaped root');
    return full;
  }

  storageNameFor(hash, mime, name) {
    const extension = extensionFor(name, mime);
    return path.posix.join(
      hash.slice(0, 2),
      hash.slice(2, 4),
      hash + extension + '.luc'
    );
  }

  physicalBytes() {
    const row = this.db.prepare(`
      SELECT COALESCE(SUM(size), 0) AS bytes
      FROM media_objects
      WHERE state = 'live'
    `).get();
    return Number(row && row.bytes) || 0;
  }

  assertQuota(additionalBytes) {
    if (!this.maxTotalBytes || additionalBytes <= 0) return;
    if (this.physicalBytes() + additionalBytes > this.maxTotalBytes) {
      throw new MediaObjectError(507, '媒体对象存储空间不足');
    }
  }

  async put(source, options) {
    this.assertOpen();
    const opts = options || {};
    const ownerId = safeText(opts.ownerId, 160);
    const name = safeFilename(opts.name);
    const mime = safeMime(opts.mime);
    const expectedSha256 = String(opts.expectedSha256 || '').toLowerCase();
    if (expectedSha256 && !sha256Text(expectedSha256)) {
      throw new MediaObjectError(422, '文件总哈希不正确');
    }

    const temp = path.join(
      this.stagingDir,
      `put_${process.pid}_${crypto.randomBytes(12).toString('hex')}.part`
    );
    const iv = crypto.randomBytes(16);
    const cipher = crypto.createCipheriv('aes-256-ctr', this.key, iv);
    const hash = crypto.createHash('sha256');
    let size = 0;
    const meter = new Transform({
      transform: (chunk, encoding, callback) => {
        const bytes = Buffer.from(chunk);
        size += bytes.length;
        if (size > this.maxBytes) {
          callback(new MediaObjectError(413, '文件超过服务器允许的大小'));
          return;
        }
        hash.update(bytes);
        callback(null, bytes);
      }
    });
    const writer = fs.createWriteStream(temp, { flags: 'wx' });
    writer.write(Buffer.concat([MAGIC, iv]));

    try {
      await pipeline(sourceStream(source), meter, cipher, writer);
      if (!size) throw new MediaObjectError(422, '没有收到文件');
      syncFile(temp);
      syncDirectory(this.stagingDir);
    } catch (error) {
      try { fs.unlinkSync(temp); } catch (_) {}
      if (error instanceof MediaObjectError) throw error;
      throw new MediaObjectError(422, '文件上传中断，请重试', {
        cause: String(error && error.message || error).slice(0, 240)
      });
    }

    const objectId = hash.digest('hex');
    if (expectedSha256 && expectedSha256 !== objectId) {
      try { fs.unlinkSync(temp); } catch (_) {}
      throw new MediaObjectError(422, '文件总哈希不一致');
    }

    const storageName = this.storageNameFor(objectId, mime, name);
    const destination = this.objectPath(storageName);
    fs.mkdirSync(path.dirname(destination), { recursive: true });
    let createdObject = false;
    try {
      // A hard-link install is create-if-absent on every supported platform.
      // rename would overwrite an existing object on POSIX and could replace
      // the ciphertext while SQLite still has the first writer's IV.
      fs.linkSync(temp, destination);
      createdObject = true;
      try { fs.unlinkSync(temp); } catch (_) {}
      syncDirectory(path.dirname(destination));
    } catch (error) {
      if (error && (error.code === 'EEXIST' || error.code === 'EPERM')) {
        try { fs.unlinkSync(temp); } catch (_) {}
      } else {
        try { fs.unlinkSync(temp); } catch (_) {}
        throw new MediaObjectError(500, '媒体对象落盘失败');
      }
    }

    try {
      const result = this.transaction(() => {
        const existing = this.db.prepare(`
          SELECT object_id, size, mime, storage_name, ref_count
          FROM media_objects
          WHERE object_id = ?
        `).get(objectId);
        const now = new Date().toISOString();
        let created = false;
        if (existing) {
          if (!fs.existsSync(this.objectPath(existing.storage_name))) {
            throw new MediaObjectError(410, '媒体对象文件缺失');
          }
        } else {
          this.assertQuota(size);
          this.db.prepare(`
            INSERT INTO media_objects(
              object_id, size, mime, storage_name, iv_hex, ref_count,
              state, created_at, last_access_at
            ) VALUES (?, ?, ?, ?, ?, 0, 'live', ?, ?)
          `).run(
            objectId,
            size,
            mime,
            storageName,
            iv.toString('hex'),
            now,
            now
          );
          created = true;
        }
        const ref = referenceId();
        this.db.prepare(`
          INSERT INTO media_references(
            reference_id, object_id, owner_id, original_name, mime, created_at
          ) VALUES (?, ?, ?, ?, ?, ?)
        `).run(ref, objectId, ownerId, name, mime, now);
        this.db.prepare(`
          UPDATE media_objects
          SET ref_count = ref_count + 1, last_access_at = ?
          WHERE object_id = ?
        `).run(now, objectId);
        return { referenceId: ref, created };
      });
      return {
        objectId,
        referenceId: result.referenceId,
        url: '/objects/' + result.referenceId,
        size,
        mime,
        name,
        deduplicated: !result.created
      };
    } catch (error) {
      if (createdObject) {
        try { fs.unlinkSync(destination); } catch (_) {}
      }
      throw error;
    }
  }

  get(reference) {
    this.assertOpen();
    const key = String(reference || '');
    const row = REFERENCE_RE.test(key)
      ? this.db.prepare(`
          SELECT r.reference_id, r.object_id, r.owner_id, r.original_name,
                 r.mime AS reference_mime, r.created_at AS referenced_at,
                 o.size, o.mime, o.storage_name, o.iv_hex, o.ref_count,
                 o.state, o.created_at, o.last_access_at
          FROM media_references r
          JOIN media_objects o ON o.object_id = r.object_id
          WHERE r.reference_id = ?
        `).get(key)
      : this.db.prepare(`
          SELECT object_id, size, mime, storage_name, iv_hex, ref_count,
                 state, created_at, last_access_at
          FROM media_objects
          WHERE object_id = ?
        `).get(key);
    if (!row) throw new MediaObjectError(404, '媒体对象不存在');
    const now = new Date().toISOString();
    this.db.prepare(`
      UPDATE media_objects SET last_access_at = ? WHERE object_id = ?
    `).run(now, row.object_id);
    return Object.assign({}, row, {
      file: this.objectPath(row.storage_name)
    });
  }

  header(row) {
    const file = row.file || this.objectPath(row.storage_name);
    const fd = fs.openSync(file, 'r');
    try {
      const header = Buffer.alloc(HEADER_BYTES);
      if (fs.readSync(fd, header, 0, HEADER_BYTES, 0) !== HEADER_BYTES
          || !header.subarray(0, 4).equals(MAGIC)) {
        throw new MediaObjectError(410, '媒体对象文件损坏');
      }
      return { file, iv: header.subarray(4, 20) };
    } finally {
      try { fs.closeSync(fd); } catch (_) {}
    }
  }

  read(reference) {
    const row = this.get(reference);
    const { file, iv } = this.header(row);
    const raw = fs.readFileSync(file);
    const decipher = crypto.createDecipheriv('aes-256-ctr', this.key, iv);
    return Buffer.concat([
      decipher.update(raw.subarray(HEADER_BYTES)),
      decipher.final()
    ]);
  }

  readRange(reference, start, end) {
    const row = this.get(reference);
    const total = Number(row.size);
    const first = Math.max(0, Math.min(total - 1, Number(start) || 0));
    const last = Math.max(
      first,
      Math.min(total - 1, Number.isFinite(Number(end)) ? Number(end) : total - 1)
    );
    const { file, iv } = this.header(row);
    const blockStart = Math.floor(first / 16) * 16;
    const skip = first - blockStart;
    const need = last - blockStart + 1;
    const cipher = Buffer.alloc(need);
    const fd = fs.openSync(file, 'r');
    let received = 0;
    try {
      while (received < need) {
        const count = fs.readSync(
          fd,
          cipher,
          received,
          need - received,
          HEADER_BYTES + blockStart + received
        );
        if (!count) break;
        received += count;
      }
    } finally {
      try { fs.closeSync(fd); } catch (_) {}
    }
    if (received !== need) throw new MediaObjectError(410, '媒体对象文件不完整');
    const decipher = crypto.createDecipheriv(
      'aes-256-ctr',
      this.key,
      counterAt(iv, blockStart / 16)
    );
    const plain = Buffer.concat([decipher.update(cipher), decipher.final()]);
    return plain.subarray(skip, skip + last - first + 1);
  }

  verify(reference) {
    const row = this.get(reference);
    const digest = crypto.createHash('sha256').update(this.read(reference)).digest('hex');
    return {
      ok: digest === row.object_id,
      objectId: row.object_id,
      sha256: digest,
      size: Number(row.size)
    };
  }

  release(reference) {
    this.assertOpen();
    const ref = String(reference || '');
    if (!REFERENCE_RE.test(ref)) {
      throw new MediaObjectError(400, '媒体引用编号不正确');
    }
    return this.transaction(() => {
      const row = this.db.prepare(`
        SELECT object_id FROM media_references WHERE reference_id = ?
      `).get(ref);
      if (!row) return { released: false };
      const deleted = this.db.prepare(`
        DELETE FROM media_references WHERE reference_id = ?
      `).run(ref);
      const now = new Date().toISOString();
      this.db.prepare(`
        UPDATE media_objects
        SET ref_count = MAX(0, ref_count - 1), last_access_at = ?
        WHERE object_id = ?
      `).run(now, row.object_id);
      return {
        released: Number(deleted.changes) > 0,
        objectId: row.object_id
      };
    });
  }

  gc(options) {
    this.assertOpen();
    const opts = options || {};
    const now = Date.now();
    const requestedOrphanGrace = Number(opts.orphanGraceMs);
    const requestedStagingGrace = Number(opts.stagingGraceMs);
    const orphanGraceMs = Number.isFinite(requestedOrphanGrace)
      ? Math.max(0, requestedOrphanGrace)
      : this.orphanGraceMs;
    const stagingGraceMs = Number.isFinite(requestedStagingGrace)
      ? Math.max(0, requestedStagingGrace)
      : this.stagingGraceMs;
    const orphanCutoff = new Date(now - orphanGraceMs).toISOString();
    const stagingCutoff = now - stagingGraceMs;
    let stagingRemoved = 0;
    try {
      for (const name of fs.readdirSync(this.stagingDir)) {
        const file = path.join(this.stagingDir, name);
        try {
          const stat = fs.statSync(file);
          if (stat.isFile() && stat.mtimeMs <= stagingCutoff) {
            fs.unlinkSync(file);
            stagingRemoved += 1;
          }
        } catch (_) {}
      }
    } catch (_) {}

    let objectsRemoved = 0;
    let bytesRemoved = 0;
    const rows = this.db.prepare(`
      SELECT object_id, size, storage_name
      FROM media_objects
      WHERE ref_count = 0 AND last_access_at <= ?
    `).all(orphanCutoff);
    for (const row of rows) {
      try { fs.unlinkSync(this.objectPath(row.storage_name)); } catch (_) {}
      this.transaction(() => {
        this.db.prepare(`
          DELETE FROM media_objects WHERE object_id = ? AND ref_count = 0
        `).run(row.object_id);
      });
      objectsRemoved += 1;
      bytesRemoved += Number(row.size) || 0;
    }
    return { stagingRemoved, objectsRemoved, bytesRemoved };
  }

  stats() {
    this.assertOpen();
    const objects = this.db.prepare(`
      SELECT COUNT(*) AS count,
             COALESCE(SUM(size), 0) AS bytes,
             COALESCE(SUM(CASE WHEN ref_count = 0 THEN 1 ELSE 0 END), 0)
               AS orphans
      FROM media_objects
      WHERE state = 'live'
    `).get();
    const references = this.db.prepare(`
      SELECT COUNT(*) AS count FROM media_references
    `).get();
    return {
      objects: Number(objects && objects.count) || 0,
      references: Number(references && references.count) || 0,
      logicalBytes: Number(objects && objects.bytes) || 0,
      orphanObjects: Number(objects && objects.orphans) || 0,
      maxTotalBytes: this.maxTotalBytes
    };
  }

  close() {
    if (this.closed) return;
    this.closed = true;
    this.db.close();
  }
}

module.exports = {
  MediaObjectStore,
  MediaObjectError,
  MAGIC,
  HEADER_BYTES,
  DEFAULT_MAX_BYTES,
  DEFAULT_ORPHAN_GRACE_MS
};
