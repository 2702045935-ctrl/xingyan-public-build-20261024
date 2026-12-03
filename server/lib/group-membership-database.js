'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');

const MAX_MEMBERS = 10000;

function normalizeMembers(members) {
  if (!Array.isArray(members)) throw new Error('members must be an array');
  const unique = new Set();
  for (const value of members) {
    const member = String(value == null ? '' : value).trim();
    if (!member) continue;
    if (member.length > 160) throw new Error('member id is too long');
    unique.add(member);
  }
  return Array.from(unique).sort();
}

function memberDigest(members) {
  return crypto.createHash('sha256')
    .update(members.join('\u0000'))
    .digest('hex');
}

function generationId() {
  return Date.now().toString(36) + '-' + crypto.randomBytes(8).toString('hex');
}

class GroupMembershipDatabase {
  constructor(options = {}) {
    this.file = path.resolve(String(options.file || options.databaseFile || ''));
    if (!options.file && !options.databaseFile) {
      throw new Error('group membership database file is required');
    }
    this.maxMembers = Math.max(
      2,
      Math.min(MAX_MEMBERS, Number(options.maxMembers) || MAX_MEMBERS)
    );
    fs.mkdirSync(path.dirname(this.file), { recursive: true });
    this.db = new DatabaseSync(this.file);
    try { fs.chmodSync(this.file, 0o600); } catch (_) {}
    this.execBusy('PRAGMA busy_timeout = 10000;');
    this.execBusy(`
      PRAGMA journal_mode = WAL;
      PRAGMA synchronous = NORMAL;
      PRAGMA temp_store = MEMORY;

      CREATE TABLE IF NOT EXISTS group_membership_groups (
        chat_id TEXT PRIMARY KEY,
        member_count INTEGER NOT NULL CHECK(member_count > 0),
        member_digest TEXT NOT NULL,
        generation TEXT NOT NULL,
        updated_at TEXT NOT NULL
      ) WITHOUT ROWID;

      CREATE TABLE IF NOT EXISTS group_memberships (
        chat_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        PRIMARY KEY(chat_id, user_id)
      ) WITHOUT ROWID;

      CREATE INDEX IF NOT EXISTS group_memberships_user
        ON group_memberships(user_id, chat_id);
    `);
    this.deleteMembers = this.db.prepare(
      'DELETE FROM group_memberships WHERE chat_id = ?'
    );
    this.insertMember = this.db.prepare(
      'INSERT OR IGNORE INTO group_memberships(chat_id, user_id) VALUES (?, ?)'
    );
    this.upsertGroup = this.db.prepare(`
      INSERT INTO group_membership_groups(
        chat_id, member_count, member_digest, generation, updated_at
      ) VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(chat_id) DO UPDATE SET
        member_count = excluded.member_count,
        member_digest = excluded.member_digest,
        generation = excluded.generation,
        updated_at = excluded.updated_at
    `);
  }

  execBusy(sql, attempts = 120) {
    const max = Math.max(1, Number(attempts) || 120);
    for (let attempt = 0; attempt < max; attempt += 1) {
      try {
        this.db.exec(String(sql || ''));
        return;
      } catch (error) {
        const code = Number(error && error.errcode);
        if ((code !== 5 && code !== 6) || attempt + 1 >= max) throw error;
        Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 100);
      }
    }
  }

  transaction(work) {
    this.execBusy('BEGIN IMMEDIATE');
    try {
      const value = work();
      this.execBusy('COMMIT');
      return value;
    } catch (error) {
      try { this.execBusy('ROLLBACK'); } catch (_) {}
      throw error;
    }
  }

  replaceGroup(chatId, members, options = {}) {
    const id = String(chatId || '').trim();
    if (!id) throw new Error('chatId is required');
    const normalized = normalizeMembers(members);
    if (!normalized.length) throw new Error('group must have at least one member');
    if (normalized.length > this.maxMembers) {
      throw new Error('group exceeds membership limit');
    }
    const generation = String(options.generation || generationId());
    const digest = memberDigest(normalized);
    this.transaction(() => {
      this.deleteMembers.run(id);
      for (const member of normalized) this.insertMember.run(id, member);
      this.upsertGroup.run(
        id,
        normalized.length,
        digest,
        generation,
        new Date().toISOString()
      );
    });
    return {
      chatId: id,
      memberCount: normalized.length,
      memberDigest: digest,
      generation
    };
  }

  replaceGroups(entries, options = {}) {
    const rows = Array.isArray(entries) ? entries : [];
    const batchSize = Math.max(1, Math.min(100, Number(options.batchSize) || 20));
    const manifests = [];
    let index = 0;
    while (index < rows.length) {
      const batch = rows.slice(index, index + batchSize);
      this.transaction(() => {
        for (const entry of batch) {
          const id = String(entry && entry.chatId || '').trim();
          const members = normalizeMembers(entry && entry.members);
          if (!id || !members.length || members.length > this.maxMembers) {
            throw new Error('invalid group membership row');
          }
          const generation = generationId();
          const digest = memberDigest(members);
          this.deleteMembers.run(id);
          for (const member of members) this.insertMember.run(id, member);
          this.upsertGroup.run(
            id,
            members.length,
            digest,
            generation,
            new Date().toISOString()
          );
          manifests.push({
            chatId: id,
            memberCount: members.length,
            memberDigest: digest,
            generation
          });
        }
      });
      index += batch.length;
    }
    return manifests;
  }

  groupRow(chatId) {
    return this.db.prepare(`
      SELECT chat_id, member_count, member_digest, generation, updated_at
      FROM group_membership_groups WHERE chat_id = ?
    `).get(String(chatId || ''));
  }

  hasGroup(chatId) {
    return !!this.groupRow(chatId);
  }

  count(chatId) {
    const row = this.groupRow(chatId);
    return row ? Number(row.member_count) || 0 : 0;
  }

  page(chatId, cursor, limit) {
    const row = this.groupRow(chatId);
    if (!row) throw new Error('group membership directory is missing');
    const start = Math.max(0, Math.min(Number(row.member_count) || 0,
      Number(cursor) || 0));
    const take = Math.max(1, Math.min(1000, Number(limit) || 100));
    const members = this.db.prepare(`
      SELECT user_id FROM group_memberships
      WHERE chat_id = ? ORDER BY user_id LIMIT ? OFFSET ?
    `).all(String(chatId || ''), take, start).map((item) => item.user_id);
    const nextCursor = start + members.length;
    return {
      members,
      nextCursor,
      hasMore: nextCursor < Number(row.member_count),
      memberCount: Number(row.member_count)
    };
  }

  contains(chatId, userId) {
    const wanted = String(userId || '');
    if (!wanted) return false;
    return !!this.db.prepare(`
      SELECT 1 AS found FROM group_memberships
      WHERE chat_id = ? AND user_id = ? LIMIT 1
    `).get(String(chatId || ''), wanted);
  }

  all(chatId) {
    const row = this.groupRow(chatId);
    if (!row) throw new Error('group membership directory is missing');
    const members = this.db.prepare(`
      SELECT user_id FROM group_memberships
      WHERE chat_id = ? ORDER BY user_id
    `).all(String(chatId || '')).map((item) => item.user_id);
    if (members.length !== Number(row.member_count)
        || memberDigest(members) !== row.member_digest) {
      throw new Error('group membership generation is incomplete');
    }
    return members;
  }

  groupsForUser(userId) {
    const wanted = String(userId || '');
    if (!wanted) return [];
    return this.db.prepare(`
      SELECT chat_id FROM group_memberships
      WHERE user_id = ? ORDER BY chat_id
    `).all(wanted).map((item) => item.chat_id);
  }

  removeGroup(chatId) {
    const id = String(chatId || '');
    this.transaction(() => {
      this.deleteMembers.run(id);
      this.db.prepare(
        'DELETE FROM group_membership_groups WHERE chat_id = ?'
      ).run(id);
    });
  }

  close() {
    this.db.close();
  }
}

module.exports = {
  GroupMembershipDatabase,
  MAX_MEMBERS,
  memberDigest,
  normalizeMembers
};
