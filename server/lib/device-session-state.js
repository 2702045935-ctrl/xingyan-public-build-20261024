'use strict';

const ACTIVE = 'active';
const REPLACED = 'replaced';
const REMOVED = 'removed';
const REVOKED = 'revoked';
const STATES = new Set([ACTIVE, REPLACED, REMOVED, REVOKED]);

function text(value, limit) {
  return String(value == null ? '' : value).trim().slice(0, limit || 200);
}

function deviceKey(device) {
  const id = text(device && (device.id || device.deviceId), 80);
  if (id) return 'id:' + id;
  return 'fp:' + text(device && device.ip, 80) + '|' + text(device && device.device, 80);
}

function normalizeDevice(device, at) {
  const source = device && typeof device === 'object' ? device : {};
  return {
    key: deviceKey(source),
    id: text(source.id || source.deviceId, 80),
    ip: text(source.ip, 80),
    device: text(source.device, 80),
    model: text(source.model, 80),
    deviceMachine: text(source.deviceMachine, 80),
    os: text(source.os, 40),
    kind: ['phone', 'tablet', 'desktop'].includes(source.kind) ? source.kind : 'phone',
    name: text(source.name, 80),
    province: text(source.province, 40),
    state: ACTIVE,
    generation: 1,
    addedAt: at || Date.now(),
    updatedAt: at || Date.now(),
    lastSeenAt: at || Date.now()
  };
}

function cloneSession(session) {
  return {
    key: session.key,
    id: session.id,
    ip: session.ip,
    device: session.device,
    model: session.model,
    deviceMachine: session.deviceMachine,
    os: session.os,
    kind: session.kind,
    name: session.name,
    province: session.province,
    state: STATES.has(session.state) ? session.state : ACTIVE,
    generation: Math.max(1, Number(session.generation) || 1),
    addedAt: Number(session.addedAt) || Number(session.updatedAt) || Date.now(),
    updatedAt: Number(session.updatedAt) || Date.now(),
    lastSeenAt: Number(session.lastSeenAt) || Number(session.updatedAt) || Date.now()
  };
}

function normalizeList(user) {
  const seen = new Set();
  const output = [];
  for (const row of Array.isArray(user.deviceSessions) ? user.deviceSessions : []) {
    const session = cloneSession(row);
    if (!session.key || seen.has(session.key)) continue;
    seen.add(session.key);
    output.push(session);
  }
  return output;
}

function sessionFor(user, key) {
  return (Array.isArray(user.deviceSessions) ? user.deviceSessions : [])
    .find((row) => row.key === key) || null;
}

function transitionDeviceSession(user, event) {
  if (!user || typeof user !== 'object') throw new Error('user is required');
  const type = text(event && event.type, 40);
  const at = Number(event && event.at) || Date.now();
  const record = normalizeDevice(event && event.device, at);
  const list = normalizeList(user);
  user.deviceSessions = list;
  let current = sessionFor(user, record.key);
  const beforePhoneSession = Math.max(0, Number(user.phoneSession) || 0);

  if (type === 'login') {
    if (!current) {
      current = record;
      list.push(current);
    } else {
      Object.assign(current, record, {
        addedAt: current.addedAt || at,
        generation: current.generation + 1,
        updatedAt: at,
        lastSeenAt: at
      });
    }
    current.state = ACTIVE;
    if (current.kind === 'phone' && event.multiDevice !== true) {
      user.phoneSession = beforePhoneSession + 1;
      list.forEach((row) => {
        if (row.key === current.key || row.kind !== 'phone' || row.state !== ACTIVE) return;
        row.state = REPLACED;
        row.generation += 1;
        row.updatedAt = at;
      });
    }
  } else if (type === 'touch') {
    if (!current) {
      current = record;
      list.push(current);
    }
    if (current.state === ACTIVE) current.lastSeenAt = at;
  } else if (type === 'logout' || type === 'remove') {
    if (current) {
      current.state = type === 'logout' ? REMOVED : REMOVED;
      current.generation += 1;
      current.updatedAt = at;
    }
  } else if (type === 'revoke') {
    if (current) {
      current.state = REVOKED;
      current.generation += 1;
      current.updatedAt = at;
    }
  } else if (type === 'revoke-others') {
    list.forEach((row) => {
      if (row.key === record.key || row.state !== ACTIVE) return;
      row.state = REVOKED;
      row.generation += 1;
      row.updatedAt = at;
    });
  } else {
    throw new Error('unknown device session event');
  }

  const result = current ? cloneSession(current) : null;
  user.deviceSessions = list
    .sort((a, b) => Number(b.lastSeenAt) - Number(a.lastSeenAt))
    .slice(0, 20);
  user.deviceUpdatedAt = new Date(at).toISOString();
  return {
    user,
    current: result,
    replaced: list
      .filter((row) => row.state === REPLACED)
      .map((row) => row.id || row.key),
    session: result ? {
      deviceKey: result.key,
      deviceId: result.id,
      generation: result.generation,
      phoneSession: Math.max(0, Number(user.phoneSession) || 0),
      tokenVersion: Math.max(0, Number(user.tokenVersion) || 0)
    } : null
  };
}

function deviceSessionActive(user, session) {
  if (!session || !session.deviceKey) return true;
  const rows = Array.isArray(user && user.deviceSessions) ? user.deviceSessions : [];
  if (!rows.length) return true;
  const row = rows.find((item) => item.key === session.deviceKey);
  if (!row) return false;
  return row.state === ACTIVE
    && Math.max(1, Number(row.generation) || 1)
      === Math.max(1, Number(session.generation) || 1);
}

module.exports = {
  ACTIVE,
  REPLACED,
  REMOVED,
  REVOKED,
  deviceKey,
  deviceSessionActive,
  transitionDeviceSession
};
