'use strict';

class ClusterPresenceDirectory {
  constructor(options = {}) {
    this.keyForTarget = typeof options.keyForTarget === 'function'
      ? options.keyForTarget
      : (target) => String(target && target.cellId || '')
        + ':' + Number(target && target.shardId || 0);
    this.isCurrentTarget = typeof options.isCurrentTarget === 'function'
      ? options.isCurrentTarget
      : () => true;
    this.requireInstanceMatch = options.requireInstanceMatch === true
      || typeof options.requireInstanceMatch === 'function'
      ? options.requireInstanceMatch
      : false;
    this.staleAfterMs = Math.max(
      1000,
      Number(options.staleAfterMs) || 10000
    );
    this.now = typeof options.now === 'function' ? options.now : Date.now;
    this.targets = new Map();
    this.instances = new Map();
    this.generations = new Map();
    this.online = new Map();
    this.revisions = new Map();
    this.snapshotAt = new Map();
  }

  instanceRequired() {
    return typeof this.requireInstanceMatch === 'function'
      ? this.requireInstanceMatch()
      : this.requireInstanceMatch === true;
  }

  key(target) {
    return String(this.keyForTarget(target) || '');
  }

  targetIsCurrent(target) {
    try {
      return target != null && this.isCurrentTarget(target) === true;
    } catch (_) {
      return false;
    }
  }

  targetMatchesInstance(target, instanceId) {
    if (!this.instanceRequired()) return true;
    return String(instanceId || '') === String(target.instanceId || '');
  }

  generation(target) {
    return String(target && target.instanceId || '')
      + ':' + Number(target && target.epoch || 0);
  }

  onlineSet(key) {
    if (!this.online.has(key)) this.online.set(key, new Set());
    return this.online.get(key);
  }

  revisionSet(key) {
    if (!this.revisions.has(key)) this.revisions.set(key, new Map());
    return this.revisions.get(key);
  }

  resetKey(key, instanceId, target) {
    const hadState = this.instances.has(key)
      || this.online.has(key)
      || this.revisions.has(key)
      || this.snapshotAt.has(key);
    this.instances.set(key, String(instanceId || ''));
    this.generations.set(key, this.generation(target));
    this.targets.set(key, target);
    this.online.set(key, new Set());
    this.revisions.set(key, new Map());
    this.snapshotAt.delete(key);
    return hadState;
  }

  prepare(target, instanceId, sourceEpoch) {
    if (!this.targetIsCurrent(target)) return null;
    if (!this.targetMatchesInstance(target, instanceId)) return null;
    if (Number(sourceEpoch) > 0
        && Number(target.epoch) > 0
        && Number(sourceEpoch) !== Number(target.epoch)) {
      return null;
    }
    const key = this.key(target);
    if (!key) return null;
    const current = this.generations.get(key);
    if (current !== this.generation(target)) {
      this.resetKey(key, instanceId, target);
    } else {
      this.targets.set(key, target);
    }
    return key;
  }

  applyEvent(target, instanceId, userId, online, revision, sourceEpoch) {
    const key = this.prepare(target, instanceId, sourceEpoch);
    if (!key) return false;
    const id = String(userId || '');
    if (!id) return false;
    const rev = Math.max(0, Number(revision) || 0);
    const revisions = this.revisionSet(key);
    if (rev && rev <= Number(revisions.get(id) || 0)) return false;
    const users = this.onlineSet(key);
    if (online === true) users.add(id);
    else users.delete(id);
    if (rev) revisions.set(id, rev);
    return true;
  }

  applySnapshot(target, instanceId, userIds, revision, sourceEpoch) {
    const key = this.prepare(target, instanceId, sourceEpoch);
    if (!key) return false;
    const rev = Math.max(0, Number(revision) || 0);
    const incoming = new Set(
      (Array.isArray(userIds) ? userIds : []).map(String).filter(Boolean)
    );
    const users = this.onlineSet(key);
    const revisions = this.revisionSet(key);
    for (const id of Array.from(users)) {
      if (incoming.has(id)) continue;
      if (Number(revisions.get(id) || 0) > rev) continue;
      users.delete(id);
      revisions.set(id, rev);
    }
    for (const id of incoming) {
      if (Number(revisions.get(id) || 0) > rev) continue;
      users.add(id);
      revisions.set(id, rev);
    }
    this.snapshotAt.set(key, this.now());
    return true;
  }

  removeKey(key) {
    const existed = this.targets.delete(key)
      || this.instances.delete(key)
      || this.generations.delete(key)
      || this.online.delete(key)
      || this.revisions.delete(key)
      || this.snapshotAt.delete(key);
    this.targets.delete(key);
    this.instances.delete(key);
    this.generations.delete(key);
    this.online.delete(key);
    this.revisions.delete(key);
    this.snapshotAt.delete(key);
    return existed;
  }

  reconcile(targets) {
    const next = new Map();
    for (const target of Array.isArray(targets) ? targets : []) {
      if (!this.targetIsCurrent(target)) continue;
      const key = this.key(target);
      if (!key) continue;
      next.set(key, target);
    }
    const removedKeys = [];
    const resetKeys = [];
    const addedKeys = [];
    for (const key of Array.from(this.targets.keys())) {
      if (next.has(key)) continue;
      this.removeKey(key);
      removedKeys.push(key);
    }
    next.forEach((target, key) => {
      const instanceId = String(target.instanceId || '');
      const currentGeneration = this.generations.get(key);
      if (currentGeneration == null) {
        this.instances.set(key, instanceId);
        this.generations.set(key, this.generation(target));
        this.targets.set(key, target);
        addedKeys.push(key);
        return;
      }
      if (currentGeneration !== this.generation(target)) {
        this.resetKey(key, instanceId, target);
        resetKeys.push(key);
        return;
      }
      this.targets.set(key, target);
    });
    return {
      addedKeys,
      resetKeys,
      removedKeys,
      targets: Array.from(this.targets.values())
    };
  }

  target(key) {
    return this.targets.get(String(key || '')) || null;
  }

  targetsForUser(userId) {
    const id = String(userId || '');
    if (!id) return [];
    const out = [];
    this.online.forEach((users, key) => {
      if (!users.has(id)) return;
      const target = this.targets.get(key);
      if (target) out.push(target);
    });
    return out;
  }

  presenceSet() {
    const out = new Set();
    this.online.forEach((users) => users.forEach((id) => out.add(id)));
    return out;
  }

  ready(excludeKeys = []) {
    const excluded = new Set((excludeKeys || []).map(String));
    const now = this.now();
    for (const key of this.targets.keys()) {
      if (excluded.has(key)) continue;
      if (now - Number(this.snapshotAt.get(key) || 0) >= this.staleAfterMs) {
        return false;
      }
    }
    return true;
  }

  stats() {
    let users = 0;
    this.online.forEach((set) => { users += set.size; });
    return {
      targets: this.targets.size,
      onlineUsers: users,
      ready: this.ready(),
      instances: Array.from(this.instances.entries())
        .map(([key, instanceId]) => ({
          key,
          instanceId,
          relayPort: Number(this.targets.get(key)?.relayPort) || 0
        }))
        .sort((left, right) => left.key.localeCompare(right.key))
    };
  }
}

module.exports = { ClusterPresenceDirectory };
