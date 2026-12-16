'use strict';

const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');
const {
  RegistrationAuthority,
  registrationDatabaseFile
} = require('../lib/registration-authority');

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-registration-authority-'));
  let authority = new RegistrationAuthority({
    dataDir,
    secret: 'registration-test-secret',
    workers: 4
  });
  try {
    const sameRequest = Array.from({ length: 40 }, () => authority.call(
      'register-legacy',
      {
        username: 'state_replay',
        nickname: 'State replay',
        password: 'test123456',
        requestKey: 'same-state-request',
        appleSub: 'apple-sub-persisted',
        appleEmail: 'relay@privaterelay.appleid.com'
      }
    ));
    const replayResults = await Promise.all(sameRequest);
    assert.equal(new Set(replayResults.map((row) => row.user.id)).size, 1);

    const racingUsers = await Promise.allSettled(Array.from({ length: 20 }, (_, index) =>
      authority.call('register-legacy', {
        username: 'same_username',
        nickname: 'Race ' + index,
        password: 'test123456',
        requestKey: 'username-race-' + index
      })
    ));
    const succeeded = racingUsers.filter((row) => row.status === 'fulfilled');
    const rejected = racingUsers.filter((row) => row.status === 'rejected');
    assert.equal(succeeded.length, 1);
    assert.equal(rejected.length, 19);
    assert.ok(rejected.every((row) => row.reason.code === 'username_taken'));

    const samePhone = await Promise.all(Array.from({ length: 20 }, (_, index) =>
      authority.call('register-phone', {
        phone: '13800008888',
        requestKey: 'phone-race-' + index,
        device: { id: 'device-' + index, ip: '10.0.0.' + (index + 1), at: new Date().toISOString() }
      })
    ));
    assert.equal(new Set(samePhone.map((row) => row.user.id)).size, 1);
    assert.equal(samePhone.filter((row) => row.created).length, 1);

    await authority.close();
    authority = new RegistrationAuthority({
      dataDir,
      secret: 'registration-test-secret',
      workers: 2
    });
    const resumed = await authority.call('register-legacy', {
      username: 'state_replay',
      nickname: 'State replay',
      password: 'test123456',
      requestKey: 'same-state-request'
    });
    assert.equal(resumed.user.id, replayResults[0].user.id);
    assert.equal(resumed.user.appleSub, 'apple-sub-persisted');
    assert.equal(resumed.user.authProvider, 'apple');

    const database = new DatabaseSync(registrationDatabaseFile(dataDir), { readOnly: true });
    const active = database.prepare(`
      SELECT COUNT(*) AS count FROM registration_requests WHERE state = 'active'
    `).get().count;
    const failed = database.prepare(`
      SELECT COUNT(*) AS count FROM registration_requests WHERE state = 'failed'
    `).get().count;
    const accounts = database.prepare(`
      SELECT COUNT(*) AS count FROM registered_accounts
    `).get().count;
    database.close();
    assert.ok(active >= 3);
    assert.equal(failed, 19);
    assert.equal(accounts, 3);

    console.log(JSON.stringify({
      replayRequests: replayResults.length,
      replayAccounts: 1,
      restartReplay: true,
      usernameRaceSuccess: succeeded.length,
      usernameRaceFailed: rejected.length,
      phoneRaceAccounts: 1,
      activeStates: active,
      failedStates: failed
    }));
    console.log('registration-authority: passed');
  } finally {
    await authority.close();
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
