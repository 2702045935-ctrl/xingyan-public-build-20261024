'use strict';

const crypto = require('crypto');
const fs = require('fs');
const http2 = require('http2');
const path = require('path');

function arg(name, fallback = '') {
  const prefix = '--' + name + '=';
  const row = process.argv.slice(2).find((item) => item.startsWith(prefix));
  return row ? row.slice(prefix.length) : fallback;
}

function fail(message) {
  throw new Error(message);
}

async function main() {
  const configFile = path.resolve(arg('config', 'apns-real-device.json'));
  if (!fs.existsSync(configFile)) fail(`missing APNs config: ${configFile}`);
  const config = JSON.parse(fs.readFileSync(configFile, 'utf8'));
  const teamId = String(config.teamId || '').trim();
  const keyId = String(config.keyId || '').trim();
  const bundleId = String(config.bundleId || '').trim();
  const keyFile = path.resolve(String(config.keyFile || ''));
  const deviceToken = String(config.deviceToken || '').replace(/\s+/g, '');
  const environment = String(config.environment || 'sandbox').toLowerCase();
  if (!/^[A-Z0-9]{10}$/.test(teamId)) fail('teamId must be 10 uppercase characters');
  if (!/^[A-Z0-9]{10}$/.test(keyId)) fail('keyId must be 10 uppercase characters');
  if (!bundleId) fail('bundleId is required');
  if (!fs.existsSync(keyFile)) fail(`APNs key not found: ${keyFile}`);
  const key = fs.readFileSync(keyFile, 'utf8');
  if (!key.includes('BEGIN PRIVATE KEY')) fail('APNs key must be a PKCS#8 .p8 key');
  if (!/^[a-f0-9]{64}$/i.test(deviceToken)) fail('deviceToken must be 64 hex characters');
  if (!['sandbox', 'production'].includes(environment)) {
    fail('environment must be sandbox or production');
  }
  const payload = {
    aps: {
      alert: {
        title: String(config.title || '星言真机推送'),
        body: String(config.body || 'APNs real-device acceptance')
      },
      sound: 'default'
    },
    kind: 'apns-acceptance',
    at: new Date().toISOString()
  };
  const b64 = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const header = b64({ alg: 'ES256', kid: keyId });
  const claims = b64({ iss: teamId, iat: Math.floor(Date.now() / 1000) });
  const signing = header + '.' + claims;
  const signature = crypto.sign('sha256', Buffer.from(signing), {
    key,
    dsaEncoding: 'ieee-p1363'
  }).toString('base64url');
  const jwt = signing + '.' + signature;
  const host = environment === 'sandbox'
    ? 'https://api.sandbox.push.apple.com'
    : 'https://api.push.apple.com';
  const result = {
    dryRun: process.argv.includes('--dry-run'),
    teamId,
    keyId,
    bundleId,
    environment,
    host,
    tokenSuffix: deviceToken.slice(-8),
    payload
  };
  if (result.dryRun) {
    console.log(JSON.stringify(Object.assign({ ok: true, reason: 'ready' }, result), null, 2));
    return;
  }
  const session = http2.connect(host);
  const response = await new Promise((resolve) => {
    let settled = false;
    const finish = (value) => {
      if (settled) return;
      settled = true;
      resolve(value);
    };
    const request = session.request({
      ':method': 'POST',
      ':path': '/3/device/' + deviceToken,
      authorization: 'bearer ' + jwt,
      'apns-topic': bundleId,
      'apns-push-type': 'alert',
      'apns-priority': '10',
      'apns-expiration': String(Math.floor(Date.now() / 1000) + 300),
      'apns-collapse-id': String(config.collapseId || 'xingyan-acceptance').slice(0, 64),
      'content-type': 'application/json'
    });
    let status = 0;
    let body = '';
    request.on('response', (headers) => {
      status = Number(headers[':status']) || 0;
    });
    request.setEncoding('utf8');
    request.on('data', (chunk) => { body += chunk; });
    request.on('end', () => finish({ status, body }));
    request.on('error', (error) => finish({ status: 0, body: error.message }));
    request.setTimeout(15000, () => {
      try { request.close(); } catch (_) {}
      finish({ status: 0, body: 'timeout' });
    });
    request.end(JSON.stringify(payload));
  });
  session.close();
  Object.assign(result, response);
  result.ok = response.status === 200;
  console.log(JSON.stringify(result, null, 2));
  if (!result.ok) process.exitCode = 2;
}

main().catch((error) => {
  console.error(error.message || error);
  process.exitCode = 1;
});
