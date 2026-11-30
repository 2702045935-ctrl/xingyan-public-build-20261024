'use strict';

const fs = require('fs');
const http = require('http');
const path = require('path');
const { RegistrationAuthority } = require('./lib/registration-authority');

const DATA_DIR = process.env.DATA_DIR
  ? path.resolve(process.env.DATA_DIR)
  : path.join(__dirname, 'data');
const PORT = Number(process.env.REGISTRATION_PORT) || 5190;
const HOST = process.env.REGISTRATION_HOST || '127.0.0.1';
const ACCESS_KEY = String(process.env.REGISTRATION_AUTHORITY_KEY || '');
const MAX_BODY = 1024 * 1024;

function readSecret() {
  const file = path.join(DATA_DIR, 'secret.key');
  try {
    return fs.readFileSync(file, 'utf8').trim();
  } catch (_) {
    throw new Error('registration service requires data/secret.key');
  }
}

function sendJson(response, status, payload) {
  const body = Buffer.from(JSON.stringify(payload), 'utf8');
  response.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': body.length,
    'Cache-Control': 'no-store'
  });
  response.end(body);
}

function readJsonBody(request) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    request.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY) {
        reject(new Error('request_too_large'));
        request.destroy();
        return;
      }
      chunks.push(chunk);
    });
    request.on('end', () => {
      try {
        resolve(chunks.length ? JSON.parse(Buffer.concat(chunks).toString('utf8')) : {});
      } catch (_) {
        reject(new Error('invalid_json'));
      }
    });
    request.on('error', reject);
  });
}

async function main() {
  const authority = new RegistrationAuthority({
    dataDir: DATA_DIR,
    secret: readSecret(),
    workers: Number(process.env.REGISTRATION_WORKERS) || undefined
  });

  const server = http.createServer(async (request, response) => {
    try {
      const url = new URL(request.url, 'http://127.0.0.1');
      if (request.method === 'GET' && url.pathname === '/health') {
        return sendJson(response, 200, {
          ok: true,
          service: 'registration-authority',
          workers: authority.workerCount,
          time: new Date().toISOString()
        });
      }
      if (ACCESS_KEY
          && String(request.headers['x-registration-key'] || '') !== ACCESS_KEY) {
        return sendJson(response, 401, {
          ok: false,
          code: 'unauthorized',
          error: 'registration service key mismatch'
        });
      }
      const match = /^\/v1\/(register-legacy|register-phone|list-users)$/.exec(url.pathname);
      if (request.method !== 'POST' || !match) {
        return sendJson(response, 404, {
          ok: false,
          code: 'not_found',
          error: 'not found'
        });
      }
      const payload = await readJsonBody(request);
      const result = await authority.call(match[1], payload);
      return sendJson(response, 200, { ok: true, result });
    } catch (error) {
      const code = String(error && error.code || error && error.message || 'registration_failed');
      const status = code === 'request_too_large' ? 413
        : code === 'invalid_json' ? 400
          : code.endsWith('_taken') ? 409
            : 503;
      return sendJson(response, status, {
        ok: false,
        code,
        error: String(error && error.message || error)
      });
    }
  });

  server.listen(PORT, HOST, () => {
    console.log('[注册服务] listening on ' + HOST + ':' + PORT
      + ' workers=' + authority.workerCount);
  });

  const shutdown = async () => {
    server.close();
    await authority.close();
    process.exit(0);
  };
  process.once('SIGTERM', shutdown);
  process.once('SIGINT', shutdown);
}

main().catch((error) => {
  console.error('[注册服务] 启动失败：' + String(error && error.stack || error));
  process.exitCode = 1;
});
