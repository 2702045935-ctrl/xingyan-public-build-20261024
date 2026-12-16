'use strict';

const crypto = require('crypto');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');
const { parentPort, workerData } = require('worker_threads');

let database = null;
let secret = '';

function sleepSync(milliseconds) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, milliseconds);
}

function execRetry(sql, attempts) {
  const limit = Math.max(1, Number(attempts) || 80);
  let lastError = null;
  for (let attempt = 0; attempt < limit; attempt += 1) {
    try {
      database.exec(sql);
      return;
    } catch (error) {
      lastError = error;
      if (!/locked|busy/i.test(String(error && error.message || error))) throw error;
      sleepSync(Math.min(100, 5 + attempt * 2));
    }
  }
  throw lastError;
}

function writeRetry(work, attempts) {
  const limit = Math.max(1, Number(attempts) || 80);
  let lastError = null;
  for (let attempt = 0; attempt < limit; attempt += 1) {
    try {
      return work();
    } catch (error) {
      lastError = error;
      if (!/locked|busy/i.test(String(error && error.message || error))) throw error;
      sleepSync(Math.min(100, 5 + attempt * 2));
    }
  }
  throw lastError;
}

function piiKey() {
  return crypto.createHmac('sha256', secret).update('pii').digest();
}

function sealPii(value) {
  const text = String(value == null ? '' : value);
  if (!text) return '';
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', piiKey(), iv);
  const ciphertext = Buffer.concat([
    cipher.update(Buffer.from(text, 'utf8')),
    cipher.final()
  ]);
  return 'enc1:' + iv.toString('base64') + ':'
    + cipher.getAuthTag().toString('base64') + ':'
    + ciphertext.toString('base64');
}

function openPii(value) {
  const text = String(value == null ? '' : value);
  if (!text.startsWith('enc1:')) return text;
  const parts = text.slice(5).split(':');
  if (parts.length !== 3) return '';
  try {
    const decipher = crypto.createDecipheriv(
      'aes-256-gcm',
      piiKey(),
      Buffer.from(parts[0], 'base64')
    );
    decipher.setAuthTag(Buffer.from(parts[1], 'base64'));
    return Buffer.concat([
      decipher.update(Buffer.from(parts[2], 'base64')),
      decipher.final()
    ]).toString('utf8');
  } catch (_) {
    return '';
  }
}

function phoneLookup(value) {
  const phone = String(value || '').replace(/\D/g, '');
  if (!phone) return '';
  return crypto.createHmac('sha256', secret)
    .update('registration-phone:' + phone)
    .digest('hex');
}

function requestLookup(value) {
  const key = String(value || '');
  if (!key) return '';
  return crypto.createHmac('sha256', secret)
    .update('registration-request:' + key)
    .digest('hex');
}

function hashPassword(password, salt) {
  return crypto.scryptSync(String(password), salt, 64).toString('hex');
}

function makeId(prefix) {
  return prefix + '_' + crypto.randomBytes(8).toString('hex');
}

function initialize() {
  secret = String(workerData.secret || '');
  const databaseFile = path.join(workerData.dataDir, 'registration-authority.sqlite');
  database = new DatabaseSync(databaseFile);
  database.exec('PRAGMA busy_timeout = 15000;');
  execRetry('PRAGMA journal_mode = WAL;');
  execRetry('PRAGMA synchronous = NORMAL;');
  execRetry(`
    CREATE TABLE IF NOT EXISTS registered_accounts (
      id TEXT PRIMARY KEY,
      username TEXT NOT NULL,
      username_key TEXT NOT NULL UNIQUE,
      phone_key TEXT NOT NULL DEFAULT '',
      request_key TEXT NOT NULL DEFAULT '',
      user_json TEXT NOT NULL,
      created_at TEXT NOT NULL
    );
    CREATE UNIQUE INDEX IF NOT EXISTS registered_accounts_phone
      ON registered_accounts(phone_key)
      WHERE phone_key <> '';
    CREATE UNIQUE INDEX IF NOT EXISTS registered_accounts_request
      ON registered_accounts(request_key)
      WHERE request_key <> '';
    CREATE TABLE IF NOT EXISTS registration_requests (
      request_key TEXT PRIMARY KEY,
      kind TEXT NOT NULL,
      state TEXT NOT NULL,
      user_id TEXT NOT NULL DEFAULT '',
      error_code TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    CREATE INDEX IF NOT EXISTS registration_requests_state
      ON registration_requests(state, updated_at);
  `);
  writeRetry(() => {
    const cutoff = new Date(Date.now() - 30 * 24 * 3600 * 1000).toISOString();
    database.prepare(`
      DELETE FROM registration_requests
      WHERE state IN ('active', 'failed') AND updated_at < ?
    `).run(cutoff);
  });
}

function transaction(work) {
  execRetry('BEGIN IMMEDIATE;');
  try {
    const result = work();
    execRetry('COMMIT;');
    return result;
  } catch (error) {
    try { database.exec('ROLLBACK;'); } catch (_) {}
    throw error;
  }
}

function storedUser(row) {
  if (!row) return null;
  const user = JSON.parse(String(row.user_json || '{}'));
  user.phone = openPii(user.phone);
  return user;
}

function requestRow(requestKey) {
  const key = requestLookup(requestKey);
  if (!key) return null;
  return database.prepare(`
    SELECT * FROM registration_requests WHERE request_key = ?
  `).get(key);
}

function accountById(id) {
  if (!id) return null;
  return database.prepare(`
    SELECT * FROM registered_accounts WHERE id = ?
  `).get(id);
}

function setRequestState(requestKey, kind, state, userId, errorCode) {
  const key = requestLookup(requestKey);
  if (!key) throw new Error('registration request key is required');
  const at = new Date().toISOString();
  const statement = database.prepare(`
      INSERT INTO registration_requests(
        request_key, kind, state, user_id, error_code, created_at, updated_at
      ) VALUES(?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(request_key) DO UPDATE SET
        state = excluded.state,
        user_id = excluded.user_id,
        error_code = excluded.error_code,
        updated_at = excluded.updated_at
    `);
  writeRetry(() => statement.run(
    key, kind, state, String(userId || ''), String(errorCode || ''), at, at
  ));
  return at;
}

function replayState(row) {
  if (!row) return null;
  if (row.state === 'active') {
    const account = accountById(row.user_id);
    return {
      user: storedUser(account),
      replayed: true,
      requestState: 'active'
    };
  }
  if (row.state === 'failed') {
    const error = new Error(row.error_code || 'registration_failed');
    error.code = row.error_code || 'registration_failed';
    throw error;
  }
  return null;
}

function beginRegistration(requestKey, kind) {
  return transaction(() => {
    const row = requestRow(requestKey);
    const replay = replayState(row);
    if (replay) return { row, replay: true, result: replay };
    if (row && row.state === 'hashing') {
      const updatedAt = Date.parse(String(row.updated_at || ''));
      if (Number.isFinite(updatedAt) && Date.now() - updatedAt < 30_000) {
        return {
          row,
          replay: false,
          result: null,
          waiting: true
        };
      }
    }
    setRequestState(requestKey, kind, 'hashing', '', '');
    return { row: requestRow(requestKey), replay: false, result: null };
  });
}

function waitForRegistrationReplay(requestKey, timeoutMs) {
  const deadline = Date.now() + Math.max(1, Number(timeoutMs) || 15_000);
  while (Date.now() < deadline) {
    const replay = replayState(requestRow(requestKey));
    if (replay) return replay;
    sleepSync(15);
  }
  const error = new Error('registration request is still in flight');
  error.code = 'registration_in_flight';
  throw error;
}

function failRegistration(requestKey, kind, userId, error) {
  const code = String(error && error.code || 'registration_failed');
  try {
    database.exec('BEGIN IMMEDIATE;');
    setRequestState(requestKey, kind, 'failed', userId, code);
    database.exec('COMMIT;');
  } catch (_) {
    try { database.exec('ROLLBACK;'); } catch (_) {}
  }
}

function usernameTaken(username) {
  return !!database.prepare(`
    SELECT 1 FROM registered_accounts WHERE username_key = ?
  `).get(String(username || '').toLowerCase());
}

function phoneTaken(phone) {
  const key = phoneLookup(phone);
  if (!key) return false;
  return !!database.prepare(`
    SELECT 1 FROM registered_accounts WHERE phone_key = ?
  `).get(key);
}

function insertAccount(user, requestKey) {
  const stored = Object.assign({}, user, {
    phone: sealPii(user.phone || '')
  });
  database.prepare(`
    INSERT INTO registered_accounts(
      id, username, username_key, phone_key, request_key, user_json, created_at
    ) VALUES(?, ?, ?, ?, ?, ?, ?)
  `).run(
    user.id,
    user.username,
    String(user.username || '').toLowerCase(),
    phoneLookup(user.phone),
    requestLookup(requestKey),
    JSON.stringify(stored),
    user.createdAt
  );
  return user;
}

function registerLegacy(input) {
  const row = input || {};
  const requestKey = String(row.requestKey || '');
  if (!requestKey) {
    const error = new Error('registration request key is required');
    error.code = 'missing_request_key';
    throw error;
  }
  const begun = beginRegistration(requestKey, 'legacy');
  if (begun.replay) return begun.result;
  if (begun.waiting) {
    return waitForRegistrationReplay(requestKey, 15_000);
  }

  const salt = crypto.randomBytes(16).toString('hex');
  const passwordHash = hashPassword(row.password, salt);
  const appleSub = String(row.appleSub || '').trim();
  const appleEmail = String(row.appleEmail || '').trim().slice(0, 254);
  const user = {
    id: makeId('u'),
    username: String(row.username || ''),
    nickname: String(row.nickname || row.username || '').slice(0, 24),
    avatar: String(row.avatar || ''),
    bio: String(row.bio || ''),
    phone: String(row.phone || ''),
    gender: row.gender === 'male' || row.gender === 'female' ? row.gender : '',
    balance: 0,
    transferLimit: 20000,
    salt,
    passwordHash,
    favorites: [],
    tokenVersion: 0,
    phoneSession: 0,
    createdAt: new Date().toISOString()
  };
  if (appleSub) {
    user.appleSub = appleSub;
    user.authProvider = 'apple';
  }
  if (appleEmail) user.appleEmail = appleEmail;

  try {
    return transaction(() => {
      const replay = replayState(requestRow(requestKey));
      if (replay) return replay;
      if (usernameTaken(user.username)) {
        const error = new Error('username_taken');
        error.code = 'username_taken';
        throw error;
      }
      if (phoneTaken(user.phone)) {
        const error = new Error('phone_taken');
        error.code = 'phone_taken';
        throw error;
      }
      insertAccount(user, requestKey);
      setRequestState(requestKey, 'legacy', 'active', user.id, '');
      return { user, replayed: false, requestState: 'active' };
    });
  } catch (error) {
    failRegistration(requestKey, 'legacy', user.id, error);
    throw error;
  }
}

function makePhoneUsername(phone) {
  const base = 'xy' + String(phone || '').slice(-9);
  let username = base;
  while (usernameTaken(username)) {
    username = base + crypto.randomBytes(2).toString('hex');
  }
  return username;
}

function registerPhone(input) {
  const row = input || {};
  const requestKey = String(row.requestKey || '');
  if (!requestKey) {
    const error = new Error('registration request key is required');
    error.code = 'missing_request_key';
    throw error;
  }
  const begun = beginRegistration(requestKey, 'phone');
  if (begun.replay) {
    return Object.assign({ created: false }, begun.result);
  }
  if (begun.waiting) {
    return Object.assign(
      { created: false },
      waitForRegistrationReplay(requestKey, 15_000)
    );
  }

  try {
    return transaction(() => {
      const replay = replayState(requestRow(requestKey));
      if (replay) return Object.assign({ created: false }, replay);
      const phoneKey = phoneLookup(row.phone);
      const existing = phoneKey
        ? database.prepare(`
            SELECT * FROM registered_accounts WHERE phone_key = ?
          `).get(phoneKey)
        : null;
      if (existing) {
        setRequestState(requestKey, 'phone', 'active', existing.id, '');
        return { user: storedUser(existing), created: false, replayed: true };
      }

      const at = new Date().toISOString();
      const user = {
        id: makeId('u'),
        username: makePhoneUsername(row.phone),
        nickname: '星言用户' + String(row.phone || '').slice(-4),
        phone: String(row.phone || ''),
        phoneBoundAt: at,
        avatar: '',
        bio: '',
        gender: 'secret',
        balance: 0,
        transferLimit: 20000,
        favorites: [],
        tokenVersion: 0,
        phoneSession: 0,
        createdAt: at
      };
      if (row.device && (row.device.id || row.device.ip)) {
        user.devices = [row.device];
        user.deviceUpdatedAt = at;
      }
      insertAccount(user, requestKey);
      setRequestState(requestKey, 'phone', 'active', user.id, '');
      return { user, created: true, replayed: false, requestState: 'active' };
    });
  } catch (error) {
    failRegistration(requestKey, 'phone', '', error);
    throw error;
  }
}

function listUsers() {
  return database.prepare(`
    SELECT * FROM registered_accounts ORDER BY created_at ASC
  `).all().map(storedUser).filter(Boolean);
}

function replayLegacy(input) {
  const row = input || {};
  return replayState(requestRow(String(row.requestKey || '')));
}

function handle(message) {
  const operation = String(message.op || '');
  if (operation === 'register-legacy') return registerLegacy(message.payload);
  if (operation === 'register-phone') return registerPhone(message.payload);
  if (operation === 'replay-legacy') return replayLegacy(message.payload);
  if (operation === 'list-users') return listUsers();
  throw new Error('unknown registration operation: ' + operation);
}

try {
  initialize();
  parentPort.postMessage({ type: 'ready' });
} catch (error) {
  parentPort.postMessage({
    type: 'fatal',
    error: String(error && error.message || error)
  });
}

parentPort.on('message', (message) => {
  const id = message && message.id;
  try {
    const result = handle(message || {});
    parentPort.postMessage({ id, ok: true, result });
  } catch (error) {
    parentPort.postMessage({
      id,
      ok: false,
      code: String(error && error.code || 'registration_failed'),
      error: String(error && error.message || error)
    });
  }
});
