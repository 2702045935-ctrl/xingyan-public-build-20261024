'use strict';

const assert = require('assert');
const {
  sendFrame,
  MAX_BUFFERED_BYTES
} = require('../lib/ws');

let destroyed = false;
let writes = 0;
const slow = {
  destroyed: false,
  writableLength: MAX_BUFFERED_BYTES + 1,
  destroy() {
    destroyed = true;
    this.destroyed = true;
  },
  write() { writes += 1; }
};

assert.strictEqual(sendFrame(slow, Buffer.from('blocked')), false);
assert.strictEqual(destroyed, true);
assert.strictEqual(writes, 0);

const healthy = {
  destroyed: false,
  writableLength: Math.floor(MAX_BUFFERED_BYTES / 4),
  write() { writes += 1; }
};
assert.strictEqual(sendFrame(healthy, Buffer.from('ok')), true);
assert.strictEqual(writes, 1);

console.log('ws-backpressure: passed');
