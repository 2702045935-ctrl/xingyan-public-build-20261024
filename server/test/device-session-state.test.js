'use strict';

const assert = require('assert');
const {
  ACTIVE,
  REPLACED,
  REMOVED,
  REVOKED,
  deviceSessionActive,
  transitionDeviceSession
} = require('../lib/device-session-state');

function device(id, kind) {
  return {
    id,
    kind: kind || 'phone',
    device: 'browser',
    ip: '198.51.100.20',
    model: 'iPhone',
    os: '27'
  };
}

function login(user, id, kind, multiDevice, at) {
  return transitionDeviceSession(user, {
    type: 'login',
    device: device(id, kind),
    multiDevice: !!multiDevice,
    at
  });
}

const user = {
  id: 'u_device_state',
  phoneSession: 0,
  tokenVersion: 2,
  deviceSessions: []
};

let result = login(user, 'phone-a', 'phone', false, 1000);
assert.strictEqual(result.current.state, ACTIVE);
assert.strictEqual(result.session.phoneSession, 1);
assert.strictEqual(result.session.generation, 1);
const firstSession = result.session;
assert.strictEqual(deviceSessionActive(user, firstSession), true);

result = login(user, 'phone-b', 'phone', false, 2000);
assert.strictEqual(result.session.phoneSession, 2);
assert.strictEqual(deviceSessionActive(user, firstSession), false,
  'a new single-phone login must invalidate the replaced generation');
const secondSession = result.session;
assert.strictEqual(
  user.deviceSessions.find((row) => row.id === 'phone-a').state,
  REPLACED
);

result = login(user, 'tablet-a', 'tablet', false, 3000);
assert.strictEqual(result.session.phoneSession, 2,
  'tablets must not change the phone session generation');
assert.strictEqual(deviceSessionActive(user, secondSession), true);

result = login(user, 'phone-c', 'phone', true, 4000);
assert.strictEqual(result.session.phoneSession, 2,
  'multi-device mode must keep concurrent phone sessions valid');
assert.strictEqual(deviceSessionActive(user, secondSession), true);
const thirdSession = result.session;

result = transitionDeviceSession(user, {
  type: 'remove',
  device: device('phone-b'),
  at: 5000
});
assert.strictEqual(result.current.state, REMOVED);
assert.strictEqual(deviceSessionActive(user, secondSession), false,
  'removing a device must invalidate that device generation');
assert.strictEqual(deviceSessionActive(user, thirdSession), true);

result = transitionDeviceSession(user, {
  type: 'revoke-others',
  device: device('phone-c'),
  at: 6000
});
assert.strictEqual(deviceSessionActive(user, thirdSession), true);
assert.strictEqual(
  user.deviceSessions.find((row) => row.id === 'tablet-a').state,
  REVOKED,
  'logout-other-devices must revoke every other active device'
);

result = transitionDeviceSession(user, {
  type: 'logout',
  device: device('phone-c'),
  at: 7000
});
assert.strictEqual(result.current.state, REMOVED);
assert.strictEqual(deviceSessionActive(user, thirdSession), false);

console.log('device-session-state: passed');
