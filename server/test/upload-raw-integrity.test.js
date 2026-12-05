'use strict';

const assert = require('assert');
const crypto = require('crypto');
const fs = require('fs');
const net = require('net');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const SERVER_DIR = path.resolve(__dirname, '..');
const PASSWORD = 'UploadIntegrity1027!';

function freePort() {
  return new Promise((resolve, reject) => {
    const socket = net.createServer();
    socket.once('error', reject);
    socket.listen(0, '127.0.0.1', () => {
      const port = socket.address().port;
      socket.close(() => resolve(port));
    });
  });
}

async function waitForSealed(file, timeoutMs = 8000) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    if (fs.existsSync(file)) {
      const head = fs.readFileSync(file).subarray(0, 4);
      if (head.toString() === 'LUC1') return;
    }
    await new Promise((resolve) => setTimeout(resolve, 25));
  }
  throw new Error('后台封存超时：' + path.basename(file));
}

async function main() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chris-upload-integrity-'));
  const port = await freePort();
  const httpsPort = await freePort();
  const turnPort = await freePort();
  const base = 'http://127.0.0.1:' + port;
  const salt = crypto.randomBytes(16).toString('hex');
  const logs = [];
  let child;

  try {
    fs.writeFileSync(path.join(dataDir, 'users.json'), JSON.stringify({
      users: [{
        id: 'u_upload_integrity',
        username: 'upload_integrity',
        nickname: 'Upload integrity',
        phone: '',
        realName: '',
        gender: 'secret',
        balance: 0,
        transferLimit: 20000,
        salt,
        passwordHash: crypto.scryptSync(PASSWORD, salt, 64).toString('hex'),
        favorites: [],
        createdAt: new Date().toISOString(),
        tokenVersion: 0,
        phoneSession: 0
      }]
    }));
    fs.writeFileSync(path.join(dataDir, 'security.json'), JSON.stringify({ sliderLogin: 0 }));
    fs.writeFileSync(path.join(dataDir, 'ui.json'), JSON.stringify({ multiDevice: 1 }));

    child = spawn(process.execPath, ['server.js'], {
      cwd: SERVER_DIR,
      env: Object.assign({}, process.env, {
        DATA_DIR: dataDir,
        PORT: String(port),
        HTTPS_PORT: String(httpsPort),
        TURN_PORT: String(turnPort),
        ADMIN_PASSWORD: 'test-admin-password',
        CHRIS_LOCAL_ONLY: '1',
        SHARD_COUNT: '1'
      }),
      stdio: ['ignore', 'pipe', 'pipe'],
      windowsHide: true
    });
    child.stdout.on('data', (chunk) => logs.push(chunk.toString()));
    child.stderr.on('data', (chunk) => logs.push(chunk.toString()));
    for (let i = 0; i < 200; i += 1) {
      if (child.exitCode !== null) throw new Error('测试服务提前退出：\n' + logs.join(''));
      try {
        if ((await fetch(base + '/api/health')).ok) break;
      } catch (_) {
        // Wait for startup.
      }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }

    const login = await fetch(base + '/api/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-device-kind': 'phone' },
      body: JSON.stringify({ username: 'upload_integrity', password: PASSWORD })
    });
    assert.equal(login.status, 200, await login.text());
    const rawCookie = login.headers.getSetCookie
      ? login.headers.getSetCookie()[0]
      : login.headers.get('set-cookie') || '';
    const cookie = rawCookie.split(';')[0];

    const payload = crypto.randomBytes(256 * 1024);
    const upload = await fetch(base + '/api/upload/raw', {
      method: 'POST',
      headers: {
        Cookie: cookie,
        'Content-Type': 'application/octet-stream',
        'x-chris-compressed': '1'
      },
      body: payload
    });
    const uploaded = await upload.json();
    assert.equal(upload.status, 200, JSON.stringify(uploaded));
    const url = uploaded.data && uploaded.data.url;
    assert.ok(url && url.startsWith('/uploads/'), JSON.stringify(uploaded));
    assert.equal(uploaded.data.bytes, payload.length);

    const download = await fetch(base + url, { headers: { Cookie: cookie } });
    assert.equal(download.status, 200);
    const downloaded = Buffer.from(await download.arrayBuffer());
    assert.equal(downloaded.length, payload.length);
    assert.ok(downloaded.equals(payload), '上传后下载内容不一致');

    const storedName = path.basename(new URL(url, base).pathname);
    const storedFile = path.join(dataDir, 'uploads', storedName);
    await waitForSealed(storedFile);
    const stored = fs.readFileSync(storedFile);
    assert.equal(stored.subarray(0, 4).toString(), 'LUC1',
      '上传响应先返回，文件仍必须在后台原子封存');

    for (const megabytes of [5, 20]) {
      const benchmarkPayload = crypto.randomBytes(megabytes * 1024 * 1024);
      const startedAt = performance.now();
      const benchmarkUpload = await fetch(base + '/api/upload/raw', {
        method: 'POST',
        headers: {
          Cookie: cookie,
          'Content-Type': 'application/octet-stream',
          'x-chris-compressed': '1'
        },
        body: benchmarkPayload
      });
      const benchmarkMs = Math.round(performance.now() - startedAt);
      const benchmarkBody = await benchmarkUpload.json();
      assert.equal(benchmarkUpload.status, 200, JSON.stringify(benchmarkBody));
      assert.equal(benchmarkBody.data.bytes, benchmarkPayload.length);
      assert.ok(
        benchmarkMs < 2000,
        `${megabytes}MB 上传处理耗时 ${benchmarkMs}ms，未达到秒级门禁`
      );
      console.log(`upload-raw ${megabytes}MB: ${benchmarkMs}ms`);
      const benchmarkUrl = benchmarkBody.data.url;
      await waitForSealed(path.join(
        dataDir,
        'uploads',
        path.basename(new URL(benchmarkUrl, base).pathname)
      ));
    }

    const videoPayload = crypto.randomBytes(5 * 1024 * 1024);
    const videoStartedAt = performance.now();
    const videoUpload = await fetch(base + '/api/upload/raw', {
      method: 'POST',
      headers: {
        Cookie: cookie,
        'Content-Type': 'video/mp4',
        'x-chris-compressed': '1'
      },
      body: videoPayload
    });
    const videoMs = Math.round(performance.now() - videoStartedAt);
    const videoBody = await videoUpload.json();
    assert.equal(videoUpload.status, 200, JSON.stringify(videoBody));
    assert.equal(videoBody.data.bytes, videoPayload.length);
    assert.ok(videoMs < 2000,
      `客户端已压缩的 5MB 视频仍被服务器同步处理 ${videoMs}ms`);
    console.log(`upload-raw compressed-video 5MB: ${videoMs}ms`);
    await waitForSealed(path.join(
      dataDir,
      'uploads',
      path.basename(new URL(videoBody.data.url, base).pathname)
    ));

    assert.equal(
      fs.readdirSync(path.join(dataDir, 'uploads')).some(
        (name) => name.includes('.upload.tmp') || name.includes('.seal-')
      ),
      false,
      '后台封存完成后不应保留二段封存临时文件'
    );

    const empty = await fetch(base + '/api/upload/raw', {
      method: 'POST',
      headers: { Cookie: cookie, 'Content-Type': 'application/octet-stream' },
      body: Buffer.alloc(0)
    });
    assert.equal(empty.status, 422, await empty.text());
    console.log('upload-raw-integrity: passed');
  } finally {
    if (child && child.exitCode === null) child.kill();
    await new Promise((resolve) => setTimeout(resolve, 150));
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error.stack || error);
  process.exitCode = 1;
});
