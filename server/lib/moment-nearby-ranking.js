'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const EVENT_WEIGHT = {
  impression: -0.018,
  open: 1.9,
  read: 3.6,
  complete: 4.8,
  like: 6.8,
  comment: 8.4,
  share: 8.0,
  unlike: -3.2,
  skip: -3.8,
  hide: -10.0,
  not_interested: -13.0
};

const MAX_EVENTS_PER_USER = 2400;
const MAX_USERS = 100000;
const AUTHOR_SUPPRESSION_MS = 7 * 24 * 3600 * 1000;

class MomentNearbyRankingKernel {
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
    if (!uid || !Array.isArray(events) || !events.length) {
      return { accepted: 0 };
    }
    const profile = this.users[uid] || emptyProfile();
    let accepted = 0;
    const nowMs = Date.now();

    for (const raw of events.slice(0, 100)) {
      const type = cleanLabel(raw && raw.type, 32);
      const baseWeight = EVENT_WEIGHT[type];
      const itemId = safeId(raw && (raw.itemId || raw.momentId));
      if (baseWeight === undefined) continue;

      const at = finiteNumber(raw && raw.at, nowMs);
      const dwellMs = clamp(finiteNumber(raw && raw.dwellMs, 0), 0, 120000);
      let weight = baseWeight;
      if (type === 'open' && dwellMs > 0) {
        weight += Math.min(3.4, dwellMs / 4200);
      }
      if (type === 'read' && dwellMs > 0) {
        weight += Math.min(2.2, dwellMs / 6000);
      }

      const authorId = safeId(raw && raw.authorId);
      const place = cleanLabel(raw && raw.place, 80);
      const media = cleanLabel(raw && raw.media, 24) || 'text';
      const completed = raw && raw.completed === true;

      if (itemId) {
        const item = profile.items[itemId] || {
          score: 0,
          impressions: 0,
          clicks: 0,
          lastAt: 0,
          lastServedAt: 0,
          suppressed: false
        };
        item.score = clamp(item.score * 0.94 + weight, -60, 100);
        item.lastAt = Math.max(item.lastAt, at);
        if (type === 'impression') {
          item.impressions = Math.min(400, item.impressions + 1);
          item.lastServedAt = Math.max(item.lastServedAt, at);
        } else if (type === 'open') {
          item.clicks = Math.min(200, item.clicks + 1);
        } else if (type === 'hide' || type === 'not_interested') {
          item.suppressed = true;
        } else if (type === 'like' || type === 'comment') {
          item.suppressed = false;
        }
        if (completed) item.score += 1.2;
        profile.items[itemId] = item;
      }

      if (authorId) {
        const author = profile.authors[authorId] || { score: 0, lastAt: 0 };
        author.score = clamp(author.score * 0.94 + weight * 0.72, -160, 180);
        author.lastAt = Math.max(author.lastAt, at);
        profile.authors[authorId] = author;
        if (type === 'hide' || type === 'not_interested') {
          profile.suppressedAuthors[authorId] = nowMs + AUTHOR_SUPPRESSION_MS;
        } else if (type === 'like' || type === 'comment') {
          delete profile.suppressedAuthors[authorId];
        }
      }

      if (place) {
        profile.places[place] = clamp(
          (profile.places[place] || 0) * 0.94 + weight * 0.34,
          -80,
          120
        );
      }
      profile.media[media] = clamp(
        (profile.media[media] || 0) * 0.95 + weight * 0.16,
        -40,
        80
      );

      profile.total += 1;
      profile.updatedAt = nowMs;
      accepted += 1;
      if (profile.total > MAX_EVENTS_PER_USER) trimProfile(profile);
    }

    this.users[uid] = profile;
    trimUsers(this.users);
    this.persist();
    return { accepted, profileCount: profile.total };
  }

  rank(userId, items, options = {}) {
    const uid = safeId(userId) || 'guest';
    const profile = this.users[uid] || emptyProfile();
    const friendIds = new Set(
      (options.friendIds || []).map(safeId).filter(Boolean)
    );
    const radiusKm = clamp(
      finiteNumber(options.radiusKm, 8),
      1,
      40
    );
    const limit = clamp(
      Math.round(finiteNumber(options.limit, 70)),
      1,
      100
    );
    const nowMs = finiteNumber(options.now, Date.now());
    const dayKey = new Date(nowMs).toISOString().slice(0, 10);
    const hasPersonalSignal = Object.keys(profile.authors).length > 0
      || Object.keys(profile.places).length > 0;

    const ranked = [];
    for (const item of Array.isArray(items) ? items : []) {
      const itemId = safeId(item && item.id);
      const authorId = safeId(item && item.authorId);
      if (!itemId || !authorId) continue;
      if (
        profile.suppressedAuthors[authorId]
        && Number(profile.suppressedAuthors[authorId]) > nowMs
      ) {
        continue;
      }
      const itemState = profile.items[itemId] || {};
      if (itemState.suppressed === true) continue;

      const distanceKm = Math.max(
        0,
        finiteNumber(item.distanceKm, radiusKm)
      );
      const distance = Math.exp(
        -distanceKm / Math.max(1.6, radiusKm * 0.34)
      );
      const createdAt = parseTime(item.createdAt);
      const ageHours = createdAt > 0
        ? Math.max(0, (nowMs - createdAt) / 3600000)
        : 36;
      const freshness = Math.exp(-ageHours / 34);
      const coldStartBoost = ageHours <= 8
        ? 1.14
        : (ageHours <= 36 ? 1.07 : 1);

      const likes = Math.max(0, Number(item.likesCount) || 0);
      const comments = Math.max(0, Number(item.commentsCount) || 0);
      const shares = Math.max(0, Number(item.sharesCount) || 0);
      const engagement = clamp(
        Math.log1p(likes + comments * 2.1 + shares * 2.7) / Math.log1p(42),
        0,
        1
      );

      const engagedUsers = new Set(
        [
          ...(Array.isArray(item.engagedUserIds) ? item.engagedUserIds : []),
          ...(Array.isArray(item.commenterIds) ? item.commenterIds : [])
        ].map(safeId).filter(Boolean)
      );
      let mutualCount = 0;
      for (const id of friendIds) {
        if (engagedUsers.has(id)) mutualCount += 1;
      }
      const friendAuthor = friendIds.has(authorId) ? 1 : 0;
      const social = clamp(
        mutualCount / 3 * 0.75 + friendAuthor * 0.38,
        0,
        1
      );

      const authorAffinity = clamp(
        (Number(profile.authors[authorId] && profile.authors[authorId].score)
          || 0) / 18,
        -1,
        1
      );
      const place = cleanLabel(item.location, 80);
      const placeAffinity = clamp(
        (Number(profile.places[place]) || 0) / 16,
        -1,
        1
      );
      const media = cleanLabel(item.mediaType, 24) || 'text';
      const mediaAffinity = clamp(
        (Number(profile.media[media]) || 0) / 12,
        -1,
        1
      );
      const itemAffinity = clamp(
        (Number(itemState.score) || 0) / 26,
        -1,
        1
      );
      const interest = clamp(
        0.44 * authorAffinity
          + 0.24 * placeAffinity
          + 0.12 * mediaAffinity
          + 0.20 * itemAffinity,
        0,
        1
      );

      const contentLength = Math.min(
        240,
        Math.max(0, Number(item.contentLength) || 0)
      );
      const quality = clamp(
        (item.hasVideo ? 0.74 : 0)
          + (item.imageCount > 0 ? 0.50 : 0)
          + Math.min(0.36, contentLength / 480),
        0,
        1
      );

      const impressions = Math.max(0, Number(itemState.impressions) || 0);
      const servedAgoHours = Number(itemState.lastServedAt) > 0
        ? Math.max(0, (nowMs - Number(itemState.lastServedAt)) / 3600000)
        : 24 * 10;
      const novelty = 1 / (1 + impressions * 0.14);
      const cooldown = servedAgoHours < 1.5 ? 0.76 : 1;

      const explore = hash01(
        `${uid}:${authorId}:${itemId}:${dayKey}`
      );
      const coldStartExplore = hasPersonalSignal ? 0.045 : 0.085;
      const distanceWeight = distance * 0.31;
      const freshWeight = freshness * 0.19;
      const interestWeight = interest * 0.15;
      const socialWeight = social * 0.14;
      const engagementWeight = engagement * 0.12;
      const qualityWeight = quality * 0.055;
      const exploreWeight = explore * coldStartExplore;

      const rawScore = (
        distanceWeight
        + freshWeight
        + interestWeight
        + socialWeight
        + engagementWeight
        + qualityWeight
        + exploreWeight
      ) * coldStartBoost;
      const score = rawScore * novelty * cooldown;

      let reason = 'explore';
      if (mutualCount > 0) reason = 'mutual';
      else if (distanceKm <= 1.2) reason = 'near';
      else if (authorAffinity > 0.35 || placeAffinity > 0.42) {
        reason = 'interest';
      } else if (ageHours <= 6) reason = 'fresh';
      else if (engagement >= 0.62) reason = 'trending';

      ranked.push({
        item,
        score,
        reason,
        distanceKm,
        channels: {
          distance: round3(distance),
          freshness: round3(freshness),
          interest: round3(interest),
          social: round3(social),
          engagement: round3(engagement),
          quality: round3(quality),
          exploration: round3(explore),
          novelty: round3(novelty)
        }
      });
    }

    ranked.sort((left, right) => {
      if (left.score !== right.score) return right.score - left.score;
      const timeDiff = parseTime(right.item.createdAt)
        - parseTime(left.item.createdAt);
      if (timeDiff !== 0) return timeDiff;
      return String(right.item.id).localeCompare(String(left.item.id));
    });
    return diversify(ranked, limit);
  }

  persist() {
    if (!this.file || this.pendingWrite) return;
    this.pendingWrite = setTimeout(() => {
      this.pendingWrite = null;
      try {
        fs.mkdirSync(path.dirname(this.file), { recursive: true });
        const temp = this.file + '.tmp-' + process.pid;
        fs.writeFileSync(temp, JSON.stringify({
          version: 2,
          updatedAt: Date.now(),
          users: this.users
        }));
        fs.renameSync(temp, this.file);
      } catch (_) {}
    }, 140);
    if (this.pendingWrite.unref) this.pendingWrite.unref();
  }
}

function diversify(rows, limit) {
  const remaining = rows.slice();
  const output = [];
  const authorCounts = new Map();
  const recentAuthors = [];
  const recentPlaces = [];
  const recentMedia = [];

  while (output.length < limit && remaining.length) {
    const explorationTurn = output.length > 0
      && output.length % 7 === 6;
    const windowSize = Math.min(
      explorationTurn ? 42 : 20,
      remaining.length
    );
    let bestIndex = 0;
    let bestAdjusted = -Infinity;
    const seenInOutput = new Set(
      output.map((row) => safeId(row.item.authorId))
    );

    for (let index = 0; index < windowSize; index += 1) {
      const row = remaining[index];
      const author = safeId(row.item.authorId);
      const place = cleanLabel(row.item.location, 80);
      const media = cleanLabel(row.item.mediaType, 24) || 'text';
      const totalForAuthor = authorCounts.get(author) || 0;
      if (output.length < Math.min(limit, 48) && totalForAuthor >= 2) {
        continue;
      }
      const authorRepeat = recentAuthors.filter(
        (value) => value === author
      ).length;
      const placeRepeat = recentPlaces.filter(
        (value) => value === place
      ).length;
      const mediaRepeat = recentMedia.filter(
        (value) => value === media
      ).length;
      let adjusted = row.score
        - authorRepeat * 0.105
        - placeRepeat * 0.036
        - mediaRepeat * 0.018;
      const protectedPage = output.length < Math.min(limit, 48);
      if (protectedPage && totalForAuthor >= 2) continue;
      if (explorationTurn && !seenInOutput.has(author)) {
        adjusted += 0.075;
      }
      if (adjusted > bestAdjusted) {
        bestAdjusted = adjusted;
        bestIndex = index;
      }
    }

    if (!Number.isFinite(bestAdjusted)) {
      if (output.length < Math.min(limit, 48)) break;
      bestIndex = 0;
    }

    const chosen = remaining.splice(bestIndex, 1)[0];
    const author = safeId(chosen.item.authorId);
    const place = cleanLabel(chosen.item.location, 80);
    const media = cleanLabel(chosen.item.mediaType, 24) || 'text';
    authorCounts.set(author, (authorCounts.get(author) || 0) + 1);
    recentAuthors.push(author);
    recentPlaces.push(place);
    recentMedia.push(media);
    if (recentAuthors.length > 4) recentAuthors.shift();
    if (recentPlaces.length > 5) recentPlaces.shift();
    if (recentMedia.length > 6) recentMedia.shift();
    output.push(Object.assign({}, chosen, {
      score: round4(chosen.score)
    }));
  }
  return output;
}

function emptyProfile() {
  return {
    authors: {},
    places: {},
    media: {},
    items: {},
    suppressedAuthors: {},
    total: 0,
    updatedAt: 0
  };
}

function trimProfile(profile) {
  const itemRows = Object.entries(profile.items || {})
    .sort((a, b) => Number(b[1].lastAt || 0) - Number(a[1].lastAt || 0))
    .slice(0, 900);
  profile.items = Object.fromEntries(itemRows);
  profile.authors = trimMap(profile.authors, 180, true);
  profile.places = trimMap(profile.places, 80, false);
  profile.media = trimMap(profile.media, 16, false);
  profile.total = Math.min(profile.total, MAX_EVENTS_PER_USER);
}

function trimUsers(users) {
  const rows = Object.entries(users);
  if (rows.length <= MAX_USERS) return;
  rows.sort(
    (a, b) => Number(b[1].updatedAt || 0)
      - Number(a[1].updatedAt || 0)
  );
  rows.slice(MAX_USERS).forEach(([id]) => delete users[id]);
}

function trimMap(value, limit, entries) {
  const rows = Object.entries(value || {});
  rows.sort((a, b) => {
    if (entries) {
      return Number(b[1].lastAt || 0) - Number(a[1].lastAt || 0);
    }
    return Math.abs(Number(b[1]) || 0) - Math.abs(Number(a[1]) || 0);
  });
  return Object.fromEntries(rows.slice(0, limit));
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

function finiteNumber(value, fallback) {
  const number = Number(value);
  return Number.isFinite(number) ? number : fallback;
}

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

function parseTime(value) {
  if (typeof value === 'number' && Number.isFinite(value)) return value;
  const parsed = Date.parse(String(value || ''));
  return Number.isFinite(parsed) ? parsed : 0;
}

function hash01(value) {
  const digest = crypto.createHash('sha256').update(String(value)).digest();
  return digest.readUInt32BE(0) / 0xffffffff;
}

function round3(value) {
  return Math.round((Number(value) || 0) * 1000) / 1000;
}

function round4(value) {
  return Math.round((Number(value) || 0) * 10000) / 10000;
}

module.exports = { MomentNearbyRankingKernel };
