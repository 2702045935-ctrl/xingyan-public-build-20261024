'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { Worker } = require('worker_threads');
const { DatabaseSync } = require('node:sqlite');

const WORKER_FILE = path.join(__dirname, 'registration-authority-worker.js');

function registrationDatabaseFile(dataDir) {
  return path.join(dataDir, 'registration-authority.sqlite');
}

function readRegistrationUsersSync(dataDir) {
  const file = registrationDatabaseFile(dataDir);
  if (!fs.existsSync(file)) return [];
  const database = new DatabaseSync(file, { readOnly: true });
  try {
    return database.prepare(`
      SELECT user_json FROM registered_accounts ORDER BY created_at ASC
    `).all().map((row) => {
      try { return JSON.parse(String(row.user_json || '{}')); } catch (_) { return null; }
    }).filter(Boolean);
  } catch (_) {
    return [];
  } finally {
    database.close();
  }
}

class RegistrationAuthority {
  constructor(options) {
    const opts = options || {};
    this.dataDir = path.resolve(String(opts.dataDir || ''));
    this.secret = String(opts.secret || '');
    if (!this.dataDir || !this.secret) throw new Error('registration authority config is incomplete');
    const requestedWorkers = Number(opts.workers || process.env.REGISTRATION_WORKERS || 0);
    this.workerCount = Math.max(1, Math.min(8,
      requestedWorkers || Math.min(4, Math.max(1, os.cpus().length - 1))));
    this.nextTaskId = 1;
    this.nextWorker = 0;
    this.slots = [];
    this.closed = false;
    for (let index = 0; index < this.workerCount; index += 1) {
      this.slots.push(this.createSlot(index));
    }
  }

  createSlot(index) {
    const slot = {
      index,
      worker: null,
      ready: false,
      readyPromise: null,
      readyResolve: null,
      readyReject: null,
      active: 0,
      pending: new Map()
    };
    this.spawnSlot(slot);
    return slot;
  }

  spawnSlot(slot) {
    const worker = new Worker(WORKER_FILE, {
      workerData: { dataDir: this.dataDir, secret: this.secret }
    });
    slot.worker = worker;
    slot.ready = false;
    slot.readyPromise = new Promise((resolve, reject) => {
      slot.readyResolve = resolve;
      slot.readyReject = reject;
    });
    worker.on('message', (message) => {
      if (message && message.type === 'ready') {
        slot.ready = true;
        if (slot.readyResolve) slot.readyResolve();
        return;
      }
      if (message && message.type === 'fatal') {
        this.rejectSlot(slot, new Error(message.error || 'registration worker failed'));
        return;
      }
      const pending = slot.pending.get(message && message.id);
      if (!pending) return;
      slot.pending.delete(message.id);
      slot.active = Math.max(0, slot.active - 1);
      if (message.ok) pending.resolve(message.result);
      else {
        const error = new Error(message.error || 'registration failed');
        error.code = message.code || 'registration_failed';
        pending.reject(error);
      }
    });
    worker.on('error', (error) => this.rejectSlot(slot, error));
    worker.on('exit', (code) => {
      if (this.closed) return;
      this.rejectSlot(slot, new Error('registration worker exited: ' + code));
      this.spawnSlot(slot);
    });
  }

  rejectSlot(slot, error) {
    if (!slot.ready && slot.readyReject) slot.readyReject(error);
    slot.pending.forEach((pending) => pending.reject(error));
    slot.pending.clear();
    slot.active = 0;
    slot.ready = false;
  }

  async call(operation, payload) {
    if (this.closed) throw new Error('registration authority is closed');
    const slot = this.slots[this.nextWorker++ % this.slots.length];
    if (!slot || !slot.worker) throw new Error('registration worker unavailable');
    if (!slot.ready) await slot.readyPromise;
    const id = this.nextTaskId++;
    const message = new Promise((resolve, reject) => {
      slot.pending.set(id, { resolve, reject });
      slot.active += 1;
    });
    slot.worker.postMessage({ id, op: operation, payload: payload || {} });
    return message;
  }

  async close() {
    this.closed = true;
    await Promise.all(this.slots.map((slot) => slot.worker ? slot.worker.terminate() : null));
    this.slots = [];
  }
}

class RemoteRegistrationAuthority {
  constructor(options) {
    const opts = options || {};
    this.baseUrl = String(opts.baseUrl || '').replace(/\/+$/, '');
    this.key = String(opts.key || '');
    if (!this.baseUrl) throw new Error('registration authority URL is required');
  }

  async call(operation, payload) {
    const response = await fetch(
      this.baseUrl + '/v1/' + encodeURIComponent(operation),
      {
        method: 'POST',
        headers: Object.assign(
          { 'Content-Type': 'application/json' },
          this.key ? { 'x-registration-key': this.key } : {}
        ),
        body: JSON.stringify(payload || {}),
        signal: AbortSignal.timeout(30000)
      }
    );
    const body = await response.json().catch(() => ({}));
    if (response.ok && body.ok === true) return body.result;
    const error = new Error(body.error || ('registration service HTTP ' + response.status));
    error.code = body.code || 'registration_failed';
    throw error;
  }

  async close() {}
}

module.exports = {
  RegistrationAuthority,
  RemoteRegistrationAuthority,
  readRegistrationUsersSync,
  registrationDatabaseFile
};
