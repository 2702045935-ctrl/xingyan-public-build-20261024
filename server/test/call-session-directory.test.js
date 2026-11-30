'use strict';

const assert = require('assert');
const { CallSessionDirectory } = require('../lib/call-session-directory');

let clock = 1000;
const directory = new CallSessionDirectory({
  ttlMs: 45000,
  now: () => clock
});

directory.update({
  action: 'register',
  userId: 'u_call',
  connectionId: 'phone-a',
  deviceId: 'device-a',
  port: 5299
});
directory.update({
  action: 'register',
  userId: 'u_call',
  connectionId: 'phone-b',
  deviceId: 'device-b',
  port: 5299
});
directory.update({
  action: 'register',
  userId: 'u_call',
  connectionId: 'tablet',
  deviceId: 'device-c',
  port: 5399
});
assert.deepEqual(directory.ports('u_call').sort(), [5299, 5399]);
assert.equal(directory.sessions('u_call').length, 3);

clock += 30000;
directory.update({
  action: 'heartbeat',
  userId: 'u_call',
  connectionId: 'phone-a',
  deviceId: 'device-a',
  port: 5299
});
clock += 20000;
assert.deepEqual(directory.ports('u_call'), [5299]);
assert.deepEqual(directory.sessions('u_call').map((row) => row.connectionId), ['phone-a']);

directory.update({
  action: 'unregister',
  userId: 'u_call',
  connectionId: 'phone-a'
});
assert.deepEqual(directory.ports('u_call'), []);
assert.deepEqual(directory.stats(), { users: 0, sessions: 0, ttlMs: 45000 });

console.log('call-session-directory: passed');
