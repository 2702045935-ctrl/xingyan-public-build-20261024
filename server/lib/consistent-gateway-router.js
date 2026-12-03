'use strict';

const crypto = require('crypto');

function hash32(value) {
  const digest = crypto.createHash('sha256').update(String(value)).digest();
  return digest.readUInt32BE(0);
}

function normalizeNode(node) {
  const id = String(node && node.id || '').trim();
  if (!id) throw new Error('gateway id is required');
  return {
    id,
    region: String(node.region || ''),
    zone: String(node.zone || ''),
    weight: Math.max(1, Math.min(100, Number(node.weight) || 1))
  };
}

class ConsistentGatewayRouter {
  constructor(options = {}) {
    this.virtualNodes = Math.max(
      16,
      Math.min(2048, Number(options.virtualNodes) || 160)
    );
    this.hash = typeof options.hash === 'function' ? options.hash : hash32;
    this.nodes = new Map();
    this.ring = [];
    if (Array.isArray(options.nodes)) this.replace(options.nodes);
  }

  add(node) {
    const next = normalizeNode(node);
    this.nodes.set(next.id, next);
    this.rebuild();
    return this;
  }

  remove(id) {
    const changed = this.nodes.delete(String(id || ''));
    if (changed) this.rebuild();
    return changed;
  }

  replace(nodes) {
    this.nodes.clear();
    for (const node of Array.isArray(nodes) ? nodes : []) {
      const next = normalizeNode(node);
      this.nodes.set(next.id, next);
    }
    this.rebuild();
    return this;
  }

  rebuild() {
    const points = [];
    for (const node of this.nodes.values()) {
      const count = this.virtualNodes * node.weight;
      for (let index = 0; index < count; index += 1) {
        points.push({
          hash: this.hash(node.id + '#' + index),
          id: node.id
        });
      }
    }
    points.sort((left, right) =>
      left.hash - right.hash || left.id.localeCompare(right.id));
    this.ring = points;
  }

  pick(key, replicas = 1) {
    if (!this.ring.length) return [];
    const wanted = Math.max(1, Math.min(this.nodes.size, Number(replicas) || 1));
    const startHash = this.hash(String(key || ''));
    let lower = 0;
    let upper = this.ring.length;
    while (lower < upper) {
      const middle = (lower + upper) >> 1;
      if (this.ring[middle].hash < startHash) lower = middle + 1;
      else upper = middle;
    }
    const selected = [];
    const seen = new Set();
    for (let offset = 0; offset < this.ring.length
        && selected.length < wanted; offset += 1) {
      const point = this.ring[(lower + offset) % this.ring.length];
      if (seen.has(point.id)) continue;
      seen.add(point.id);
      selected.push(point.id);
    }
    return selected;
  }

  distribution(keys) {
    const counts = new Map();
    for (const key of Array.isArray(keys) ? keys : []) {
      const id = this.pick(key, 1)[0];
      if (id) counts.set(id, (counts.get(id) || 0) + 1);
    }
    return counts;
  }

  movement(previous, keys) {
    if (!previous || typeof previous.pick !== 'function') return 1;
    const sample = Array.isArray(keys) ? keys : [];
    if (!sample.length) return 0;
    let moved = 0;
    for (const key of sample) {
      if (previous.pick(key, 1)[0] !== this.pick(key, 1)[0]) moved += 1;
    }
    return moved / sample.length;
  }
}

module.exports = {
  ConsistentGatewayRouter,
  hash32
};
