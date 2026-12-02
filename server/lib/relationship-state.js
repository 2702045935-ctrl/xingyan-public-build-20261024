'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');

const FRIEND_STATES = new Set(['none', 'pending', 'friend', 'deleted']);
const BLOCK_STATES = new Set(['normal', 'blocked']);

class RelationshipStateStore {
  constructor(options) {
    const opts = options || {};
    this.dataDir = path.resolve(String(opts.dataDir || ''));
    if (!this.dataDir) throw new Error('relationship state data directory is required');
    fs.mkdirSync(this.dataDir, { recursive: true });
    this.file = path.join(this.dataDir, 'relationship-state.sqlite');
    this.db = new DatabaseSync(this.file);
    this.db.exec('PRAGMA busy_timeout = 15000;');
    this.db.exec('PRAGMA journal_mode = WAL;');
    this.db.exec('PRAGMA synchronous = NORMAL;');
    this.db.exec(`
      CREATE TABLE IF NOT EXISTS relationship_edges (
        owner_id TEXT NOT NULL,
        peer_id TEXT NOT NULL,
        pair_key TEXT NOT NULL,
        friend_state TEXT NOT NULL DEFAULT 'none',
        friend_version INTEGER NOT NULL DEFAULT 0,
        block_state TEXT NOT NULL DEFAULT 'normal',
        block_version INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        PRIMARY KEY(owner_id, peer_id)
      );
      CREATE INDEX IF NOT EXISTS relationship_edges_pair
        ON relationship_edges(pair_key);
      CREATE TABLE IF NOT EXISTS relationship_requests (
        id TEXT PRIMARY KEY,
        from_id TEXT NOT NULL,
        to_id TEXT NOT NULL,
        state TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
      CREATE INDEX IF NOT EXISTS relationship_requests_incoming
        ON relationship_requests(to_id, state, created_at);
      CREATE INDEX IF NOT EXISTS relationship_requests_outgoing
        ON relationship_requests(from_id, state, created_at);
      CREATE TABLE IF NOT EXISTS relationship_operations (
        actor_id TEXT NOT NULL,
        operation_id TEXT NOT NULL,
        operation_type TEXT NOT NULL,
        peer_id TEXT NOT NULL,
        result_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY(actor_id, operation_id)
      );
      CREATE TABLE IF NOT EXISTS relationship_outbox (
        sequence INTEGER PRIMARY KEY AUTOINCREMENT,
        pair_key TEXT NOT NULL,
        owner_id TEXT NOT NULL,
        peer_id TEXT NOT NULL,
        event_type TEXT NOT NULL,
        version INTEGER NOT NULL,
        payload_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        delivered_at TEXT NOT NULL DEFAULT ''
      );
      CREATE TABLE IF NOT EXISTS relationship_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    `);
  }

  pairKey(a, b) {
    return [String(a || ''), String(b || '')].sort().join('|');
  }

  now() {
    return new Date().toISOString();
  }

  transaction(work) {
    this.db.exec('BEGIN IMMEDIATE;');
    try {
      const result = work();
      this.db.exec('COMMIT;');
      return result;
    } catch (error) {
      try { this.db.exec('ROLLBACK;'); } catch (_) {}
      throw error;
    }
  }

  get(ownerId, peerId) {
    const row = this.db.prepare(`
      SELECT * FROM relationship_edges WHERE owner_id = ? AND peer_id = ?
    `).get(String(ownerId || ''), String(peerId || ''));
    const edge = row ? {
      ownerId: row.owner_id,
      peerId: row.peer_id,
      pairKey: row.pair_key,
      friendState: row.friend_state,
      friendVersion: Number(row.friend_version || 0),
      blockState: row.block_state,
      blockVersion: Number(row.block_version || 0),
      updatedAt: row.updated_at
    } : {
      ownerId: String(ownerId || ''),
      peerId: String(peerId || ''),
      pairKey: this.pairKey(ownerId, peerId),
      friendState: 'none',
      friendVersion: 0,
      blockState: 'normal',
      blockVersion: 0,
      updatedAt: ''
    };
    return edge;
  }

  remember(_edge) {}

  pair(ownerId, peerId) {
    return {
      forward: this.get(ownerId, peerId),
      reverse: this.get(peerId, ownerId)
    };
  }

  listBlocked(ownerId) {
    return this.db.prepare(`
      SELECT peer_id, block_version, updated_at
      FROM relationship_edges
      WHERE owner_id = ? AND block_state = 'blocked'
      ORDER BY updated_at DESC
    `).all(String(ownerId || '')).map((row) => ({
      peerId: row.peer_id,
      blockVersion: Number(row.block_version || 0),
      updatedAt: row.updated_at
    }));
  }

  listFriendPeers(ownerId) {
    return this.db.prepare(`
      SELECT peer_id FROM relationship_edges
      WHERE owner_id = ? AND friend_state = 'friend'
    `).all(String(ownerId || '')).map((row) => row.peer_id);
  }

  createFriendRequest(id, fromId, toId, note) {
    const requestId = String(id || '');
    if (!requestId || !fromId || !toId || fromId === toId) {
      throw new Error('invalid friend request');
    }
    return this.transaction(() => {
      const nowValue = this.now();
      this.db.prepare(`
        INSERT INTO relationship_requests(
          id, from_id, to_id, state, note, created_at, updated_at
        ) VALUES(?, ?, ?, 'pending', ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          from_id = excluded.from_id,
          to_id = excluded.to_id,
          state = 'pending',
          note = excluded.note,
          updated_at = excluded.updated_at
      `).run(
        requestId,
        String(fromId),
        String(toId),
        String(note || '').slice(0, 60),
        nowValue,
        nowValue
      );
      this.setFriendStateLocked(
        fromId,
        toId,
        'pending',
        'request-pending:' + requestId
      );
      return this.db.prepare(`
        SELECT * FROM relationship_requests WHERE id = ?
      `).get(requestId);
    });
  }

  respondFriendRequest(id, actorId, accept) {
    const requestId = String(id || '');
    return this.transaction(() => {
      const row = this.db.prepare(`
        SELECT * FROM relationship_requests WHERE id = ?
      `).get(requestId);
      if (!row || row.to_id !== String(actorId || '')
          || row.state !== 'pending') {
        return null;
      }
      const state = accept ? 'accepted' : 'rejected';
      this.db.prepare(`
        UPDATE relationship_requests SET state = ?, updated_at = ? WHERE id = ?
      `).run(state, this.now(), requestId);
      if (accept) {
        this.setFriendStateLocked(row.from_id, row.to_id, 'friend',
          'request-accept-from:' + requestId);
        this.setFriendStateLocked(row.to_id, row.from_id, 'friend',
          'request-accept-to:' + requestId);
      } else {
        this.setFriendStateLocked(row.from_id, row.to_id, 'none',
          'request-reject:' + requestId);
      }
      return this.db.prepare(`
        SELECT * FROM relationship_requests WHERE id = ?
      `).get(requestId);
    });
  }

  listFriendRequests(userId, direction, state) {
    const field = direction === 'incoming' ? 'to_id' : 'from_id';
    return this.db.prepare(`
      SELECT * FROM relationship_requests
      WHERE ${field} = ? AND state = ?
      ORDER BY created_at DESC
      LIMIT 100
    `).all(String(userId || ''), String(state || 'pending'));
  }

  friendRequest(id) {
    return this.db.prepare(`
      SELECT * FROM relationship_requests WHERE id = ?
    `).get(String(id || '')) || null;
  }

  recentAcceptedRequests(userId, sinceIso) {
    return this.db.prepare(`
      SELECT * FROM relationship_requests
      WHERE state = 'accepted' AND (from_id = ? OR to_id = ?)
        AND updated_at >= ?
      ORDER BY updated_at DESC
      LIMIT 30
    `).all(String(userId || ''), String(userId || ''), String(sinceIso || ''));
  }

  changesAfter(ownerId, since, limit) {
    const cursor = Math.max(0, Number(since) || 0);
    const cap = Math.max(1, Math.min(500, Number(limit) || 200));
    const rows = this.db.prepare(`
      SELECT sequence, owner_id, peer_id, event_type, version, payload_json, created_at
      FROM relationship_outbox
      WHERE sequence > ? AND (owner_id = ? OR peer_id = ?)
      ORDER BY sequence ASC
      LIMIT ?
    `).all(cursor, String(ownerId || ''), String(ownerId || ''), cap);
    const changes = rows.map((row) => {
      let payload = {};
      try { payload = JSON.parse(row.payload_json); } catch (_) {}
      return Object.assign({
        sequence: Number(row.sequence),
        eventType: row.event_type,
        version: Number(row.version || 0),
        ownerId: row.owner_id,
        peerId: row.peer_id,
        at: row.created_at
      }, payload);
    });
    return {
      changes,
      cursor: changes.length ? changes[changes.length - 1].sequence : cursor,
      hasMore: rows.length >= cap
    };
  }

  outboxBatch(limit) {
    const cap = Math.max(1, Math.min(1000, Number(limit) || 200));
    return this.db.prepare(`
      SELECT sequence, pair_key, owner_id, peer_id, event_type,
             version, payload_json, created_at
      FROM relationship_outbox
      WHERE delivered_at = ''
      ORDER BY sequence ASC
      LIMIT ?
    `).all(cap).map((row) => {
      let payload = {};
      try { payload = JSON.parse(row.payload_json); } catch (_) {}
      return {
        sequence: Number(row.sequence),
        pairKey: row.pair_key,
        eventType: row.event_type,
        version: Number(row.version || 0),
        createdAt: row.created_at,
        edge: {
          ownerId: payload.ownerId || row.owner_id,
          peerId: payload.peerId || row.peer_id,
          friendState: payload.friendState || 'none',
          friendVersion: Number(payload.friendVersion || 0),
          blockState: payload.blockState || 'normal',
          blockVersion: Number(payload.blockVersion || 0),
          updatedAt: payload.updatedAt || row.created_at
        }
      };
    });
  }

  markOutboxDelivered(sequences) {
    const values = Array.from(new Set((sequences || []).map(Number)
      .filter((value) => Number.isSafeInteger(value) && value > 0)));
    if (!values.length) return 0;
    return this.transaction(() => {
      const statement = this.db.prepare(`
        UPDATE relationship_outbox
        SET delivered_at = ?
        WHERE sequence = ? AND delivered_at = ''
      `);
      const at = this.now();
      let changed = 0;
      values.forEach((sequence) => {
        changed += Number(statement.run(at, sequence).changes || 0);
      });
      return changed;
    });
  }

  applyReplicaEdge(input) {
    const edge = input || {};
    const ownerId = String(edge.ownerId || '');
    const peerId = String(edge.peerId || '');
    if (!ownerId || !peerId || ownerId === peerId) {
      throw new Error('invalid replica relationship edge');
    }
    const friendState = FRIEND_STATES.has(String(edge.friendState))
      ? String(edge.friendState) : 'none';
    const blockState = BLOCK_STATES.has(String(edge.blockState))
      ? String(edge.blockState) : 'normal';
    const friendVersion = Math.max(0, Number(edge.friendVersion) || 0);
    const blockVersion = Math.max(0, Number(edge.blockVersion) || 0);
    return this.transaction(() => {
      this.ensureEdge(ownerId, peerId);
      const before = this.get(ownerId, peerId);
      const applyFriend = friendVersion > before.friendVersion;
      const applyBlock = blockVersion > before.blockVersion;
      if (!applyFriend && !applyBlock) {
        return { applied: false, edge: before };
      }
      const nextFriendState = applyFriend ? friendState : before.friendState;
      const nextFriendVersion = applyFriend ? friendVersion : before.friendVersion;
      const nextBlockState = applyBlock ? blockState : before.blockState;
      const nextBlockVersion = applyBlock ? blockVersion : before.blockVersion;
      this.db.prepare(`
        UPDATE relationship_edges
        SET friend_state = ?, friend_version = ?,
            block_state = ?, block_version = ?, updated_at = ?
        WHERE owner_id = ? AND peer_id = ?
      `).run(
        nextFriendState,
        nextFriendVersion,
        nextBlockState,
        nextBlockVersion,
        String(edge.updatedAt || this.now()),
        ownerId,
        peerId
      );
      return { applied: true, edge: this.get(ownerId, peerId) };
    });
  }

  ensureEdge(ownerId, peerId) {
    const at = this.now();
    this.db.prepare(`
      INSERT INTO relationship_edges(
        owner_id, peer_id, pair_key, friend_state, friend_version,
        block_state, block_version, updated_at
      ) VALUES(?, ?, ?, 'none', 0, 'normal', 0, ?)
      ON CONFLICT(owner_id, peer_id) DO NOTHING
    `).run(String(ownerId), String(peerId), this.pairKey(ownerId, peerId), at);
  }

  operationResult(actorId, operationId) {
    if (!operationId) return null;
    const row = this.db.prepare(`
      SELECT result_json FROM relationship_operations
      WHERE actor_id = ? AND operation_id = ?
    `).get(String(actorId), String(operationId));
    if (!row) return null;
    try { return JSON.parse(row.result_json); } catch (_) { return {}; }
  }

  recordOperation(actorId, operationId, type, peerId, result) {
    if (!operationId) return;
    this.db.prepare(`
      INSERT INTO relationship_operations(
        actor_id, operation_id, operation_type, peer_id, result_json, created_at
      ) VALUES(?, ?, ?, ?, ?, ?)
    `).run(
      String(actorId),
      String(operationId),
      String(type),
      String(peerId),
      JSON.stringify(result || {}),
      this.now()
    );
  }

  appendOutbox(edge, eventType, previous) {
    const payload = {
      ownerId: edge.ownerId,
      peerId: edge.peerId,
      friendState: edge.friendState,
      friendVersion: edge.friendVersion,
      blockState: edge.blockState,
      blockVersion: edge.blockVersion
    };
    this.db.prepare(`
      INSERT INTO relationship_outbox(
        pair_key, owner_id, peer_id, event_type, version, payload_json, created_at
      ) VALUES(?, ?, ?, ?, ?, ?, ?)
    `).run(
      edge.pairKey,
      edge.ownerId,
      edge.peerId,
      String(eventType),
      Math.max(edge.friendVersion, edge.blockVersion),
      JSON.stringify(Object.assign({ previous }, payload)),
      this.now()
    );
  }

  setFriendState(ownerId, peerId, state, operationId) {
    const nextState = String(state || '');
    if (!FRIEND_STATES.has(nextState)) throw new Error('invalid friend state');
    const replay = this.operationResult(ownerId, operationId);
    if (replay) return replay;
    return this.transaction(() =>
      this.setFriendStateLocked(ownerId, peerId, nextState, operationId));
  }

  setFriendStateLocked(ownerId, peerId, nextState, operationId) {
    const replay = this.operationResult(ownerId, operationId);
    if (replay) return replay;
    this.ensureEdge(ownerId, peerId);
    const before = this.get(ownerId, peerId);
    this.db.prepare(`
      UPDATE relationship_edges
      SET friend_state = ?, friend_version = friend_version + 1, updated_at = ?
      WHERE owner_id = ? AND peer_id = ?
    `).run(nextState, this.now(), String(ownerId), String(peerId));
    const after = this.get(ownerId, peerId);
    this.remember(after);
    this.appendOutbox(after, 'friend.' + nextState, before);
    this.recordOperation(ownerId, operationId, 'friend.' + nextState, peerId, after);
    return after;
  }

  setBlockState(ownerId, peerId, state, operationId) {
    const nextState = String(state || '');
    if (!BLOCK_STATES.has(nextState)) throw new Error('invalid block state');
    const replay = this.operationResult(ownerId, operationId);
    if (replay) return replay;
    return this.transaction(() => {
      this.ensureEdge(ownerId, peerId);
      const before = this.get(ownerId, peerId);
      this.db.prepare(`
        UPDATE relationship_edges
        SET block_state = ?, block_version = block_version + 1, updated_at = ?
        WHERE owner_id = ? AND peer_id = ?
      `).run(nextState, this.now(), String(ownerId), String(peerId));
      const after = this.get(ownerId, peerId);
      this.remember(after);
      this.appendOutbox(after, 'block.' + nextState, before);
      this.recordOperation(ownerId, operationId, 'block.' + nextState, peerId, after);
      return after;
    });
  }

  seedFriendshipLocked(fromId, toId, pending) {
    const state = pending ? 'pending' : 'friend';
    this.ensureEdge(fromId, toId);
    this.ensureEdge(toId, fromId);
    this.db.prepare(`
      UPDATE relationship_edges
      SET friend_state = CASE WHEN friend_state = 'deleted' THEN friend_state ELSE ? END,
          friend_version = CASE WHEN friend_state = 'deleted' THEN friend_version ELSE MAX(friend_version, 1) END,
          updated_at = ?
      WHERE (owner_id = ? AND peer_id = ?) OR (owner_id = ? AND peer_id = ?)
    `).run(
      state,
      this.now(),
      String(fromId),
      String(toId),
      String(toId),
      String(fromId)
    );
    if (pending) {
      this.db.prepare(`
        UPDATE relationship_edges SET friend_state = 'none'
        WHERE owner_id = ? AND peer_id = ? AND friend_state = 'pending'
      `).run(String(toId), String(fromId));
    }
  }

  seedFriendship(fromId, toId, pending) {
    return this.transaction(() =>
      this.seedFriendshipLocked(fromId, toId, pending));
  }

  seedFriendships(friendships) {
    const rows = Array.isArray(friendships) ? friendships : [];
    if (!rows.length) return 0;
    return this.transaction(() => {
      let count = 0;
      rows.forEach((row) => {
        if (!row || !row.fromId || !row.toId) return;
        this.seedFriendshipLocked(row.fromId, row.toId, row.pending === true);
        count += 1;
      });
      return count;
    });
  }

  seedBlocked(ownerId, peerId) {
    this.ensureEdge(ownerId, peerId);
    this.db.prepare(`
      UPDATE relationship_edges
      SET block_state = 'blocked',
          block_version = MAX(block_version, 1),
          updated_at = ?
      WHERE owner_id = ? AND peer_id = ?
    `).run(this.now(), String(ownerId), String(peerId));
  }

  markMigrated(value) {
    this.db.prepare(`
      INSERT INTO relationship_meta(key, value) VALUES('legacy_migrated', ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value
    `).run(String(value || '1'));
  }

  migrated() {
    return !!this.db.prepare(`
      SELECT 1 FROM relationship_meta WHERE key = 'legacy_migrated'
    `).get();
  }

  close() {
    this.db.close();
  }
}

module.exports = {
  RelationshipStateStore,
  FRIEND_STATES,
  BLOCK_STATES
};
