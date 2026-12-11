'use strict';

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const EVENT_WEIGHT = {
  impression: -0.025,
  click: 1.8,
  read: 4.2,
  complete: 5.2,
  like: 6.5,
  share: 7.0,
  skip: -2.8,
  hide: -9.0
};

const MAX_EVENTS_PER_USER = 1200;
const MAX_USERS = 100000;

class LookRankingKernel {
  constructor(options = {}) {
    this.file = options.file || '';
    this.users = {};
    this.pendingWrite = null;
    this.load();
  }

  load() {
    if (!this.file) return;
    try {
      const parsed = JSON.parse(fs.readFileSync(this.file, 'utf8'));
      if (parsed && parsed.users && typeof parsed.users === 'object') {
        this.users = parsed.users;
      }
    } catch (_) {}
  }

  record(userId, events) {
    const uid = safeId(userId);
    if (!uid || !Array.isArray(events) || !events.length) return { accepted: 0 };
    const profile = this.users[uid] || {
      categories: {},
      sources: {},
      items: {},
      total: 0,
      updatedAt: 0
    };
    let accepted = 0;
    for (const raw of events.slice(0, 100)) {
      const type = String(raw && raw.type || '');
      const weight = EVENT_WEIGHT[type];
      const itemId = safeId(raw && raw.itemId);
      if (weight === undefined || !itemId) continue;
      const category = cleanLabel(raw.category, 24);
      const source = cleanLabel(raw.source, 48);
      const at = Number(raw.at) || Date.now();
      const item = profile.items[itemId] || { score: 0, lastAt: 0 };
      item.score = clamp(item.score * 0.94 + weight, -40, 80);
      item.lastAt = at;
      profile.items[itemId] = item;
      if (category) {
        profile.categories[category] = clamp(
          (profile.categories[category] || 0) * 0.93 + weight,
          -120,
          180
        );
      }
      if (source) {
        profile.sources[source] = clamp(
          (profile.sources[source] || 0) * 0.94 + weight * 0.55,
          -90,
          140
        );
      }
      profile.total += 1;
      profile.updatedAt = Date.now();
      accepted += 1;
      if (profile.total > MAX_EVENTS_PER_USER) {
        trimProfile(profile);
      }
    }
    this.users[uid] = profile;
    trimUsers(this.users);
    this.persist();
    return { accepted, profileCount: profile.total };
  }

  rank(userId, items, options = {}) {
    const uid = safeId(userId) || 'guest';
    const profile = this.users[uid] || {
      categories: {},
      sources: {},
      items: {},
      total: 0
    };
    const friendIds = new Set((options.friendIds || []).map(safeId).filter(Boolean));
    const friendItems = this.friendSignals(friendIds);
    const preferredCategory = cleanLabel(options.category, 24);
    const limit = Math.max(1, Math.min(100, Number(options.limit) || 100));
    const now = Date.now();
    const scored = (items || []).map((item, index) => {
      const itemId = safeId(item.id);
      if (!itemId) return null;
      const category = cleanLabel(item.category, 24);
      const source = cleanLabel(item.source, 48);
      const own = profile.items[itemId] || { score: 0, lastAt: 0 };
      const friends = friendItems.get(itemId) || { score: 0, friends: 0 };
      const ageHours = item.publishedAt > 0
        ? Math.max(0, (now - Number(item.publishedAt)) / 3600000)
        : 8;
      const freshness = Math.exp(-ageHours / 30);
      const hot = Math.log1p(Math.max(0, Number(item.hot) || 0)) / 12;
      const summaryQuality = item.summary ? Math.min(1, item.summary.length / 80) : 0;
      const coverQuality = item.cover ? 0.35 : 0;
      const interest = (profile.categories[category] || 0) * 0.25
        + (profile.sources[source] || 0) * 0.10;
      const priorInterest = own.score > 0 ? own.score * 0.55 : 0;
      const social = friends.score * 1.45 + Math.min(6, friends.friends) * 2.2;
      const exposurePenalty = own.score < 0 ? -own.score * 0.55 : 0;
      const preferred = preferredCategory && category === preferredCategory
        ? 1.1
        : 0;
      const exploration = hash01(uid + ':' + itemId) * 1.8;
      const serverOrder = Math.max(0, 1.2 - index * 0.006);
      const score = 4.0 + freshness * 3.8 + hot + summaryQuality + coverQuality
        + interest + priorInterest + social + preferred + exploration
        + serverOrder - exposurePenalty;
      return {
        item,
        score,
        friendCount: friends.friends,
        interest: interest > 1.2,
        reason: friends.friends > 0
          ? 'friend'
          : (interest > 1.2 ? 'interest' : 'trending')
      };
    }).filter(Boolean);

    scored.sort((left, right) => {
      if (left.score !== right.score) return right.score - left.score;
      return String(right.item.publishedAt || 0)
        .localeCompare(String(left.item.publishedAt || 0));
    });

    return diversify(scored, limit).map((row) => Object.assign({}, row.item, {
      rankScore: Number(row.score.toFixed(3)),
      reason: row.reason,
      friendsCount: row.friendCount
    }));
  }

  friendSignals(friendIds) {
    const out = new Map();
    for (const uid of friendIds) {
      const profile = this.users[uid];
      if (!profile || !profile.items) continue;
      for (const [itemId, item] of Object.entries(profile.items)) {
        if (!item || Number(item.score || 0) < 0.8) continue;
        const current = out.get(itemId) || { score: 0, friends: 0 };
        current.score += Math.max(0, Math.min(8, Number(item.score) || 0));
        current.friends += 1;
        out.set(itemId, current);
      }
    }
    return out;
  }

  persist() {
    if (!this.file || this.pendingWrite) return;
    this.pendingWrite = setTimeout(() => {
      this.pendingWrite = null;
      try {
        fs.mkdirSync(path.dirname(this.file), { recursive: true });
        const temp = this.file + '.tmp-' + process.pid;
        fs.writeFileSync(temp, JSON.stringify({
          version: 1,
          updatedAt: Date.now(),
          users: this.users
        }));
        fs.renameSync(temp, this.file);
      } catch (_) {}
    }, 120);
    if (this.pendingWrite.unref) this.pendingWrite.unref();
  }
}

function diversify(rows, limit) {
  const output = [];
  const remaining = rows.slice();
  const recentSources = [];
  const recentCategories = [];
  while (output.length < limit && remaining.length) {
    const window = remaining.slice(0, Math.min(18, remaining.length));
    let bestIndex = 0;
    let bestScore = -Infinity;
    for (let index = 0; index < window.length; index += 1) {
      const row = window[index];
      const sourceRepeats = recentSources.filter(
        (value) => value === row.item.source
      ).length;
      const categoryRepeats = recentCategories.filter(
        (value) => value === row.item.category
      ).length;
      const adjusted = row.score
        - sourceRepeats * 2.4
        - categoryRepeats * 1.15;
      if (adjusted > bestScore) {
        bestScore = adjusted;
        bestIndex = index;
      }
    }
    const chosen = remaining.splice(bestIndex, 1)[0];
    output.push(chosen);
    recentSources.push(chosen.item.source);
    recentCategories.push(chosen.item.category);
    if (recentSources.length > 4) recentSources.shift();
    if (recentCategories.length > 6) recentCategories.shift();
  }
  return output;
}

function trimProfile(profile) {
  const rows = Object.entries(profile.items || {})
    .sort((a, b) => Number(b[1].lastAt || 0) - Number(a[1].lastAt || 0))
    .slice(0, 700);
  profile.items = Object.fromEntries(rows);
  profile.categories = trimMap(profile.categories, 24);
  profile.sources = trimMap(profile.sources, 24);
  profile.total = Math.min(profile.total, MAX_EVENTS_PER_USER);
}

function trimUsers(users) {
  const rows = Object.entries(users);
  if (rows.length <= MAX_USERS) return;
  rows.sort((a, b) => Number(b[1].updatedAt || 0) - Number(a[1].updatedAt || 0));
  rows.slice(MAX_USERS).forEach(([id]) => delete users[id]);
}

function trimMap(value, limit) {
  return Object.fromEntries(
    Object.entries(value || {})
      .sort((a, b) => Math.abs(Number(b[1]) || 0) - Math.abs(Number(a[1]) || 0))
      .slice(0, limit)
  );
}

function safeId(value) {
  return String(value || '').trim().slice(0, 96);
}

function cleanLabel(value, max) {
  return String(value || '')
    .replace(/[\u0000-\u001f<>]/g, '')
    .trim()
    .slice(0, max);
}

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

function hash01(value) {
  const digest = crypto.createHash('sha256').update(String(value)).digest();
  return digest.readUInt32BE(0) / 0xffffffff;
}

module.exports = { LookRankingKernel };
