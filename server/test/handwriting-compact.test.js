const assert = require('assert');
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const serverPath = path.join(__dirname, '..', 'server.js');
const source = fs.readFileSync(serverPath, 'utf8');
const start = source.indexOf('function sanitizeHandwritingPayload(raw) {');
const end = source.indexOf('\nfunction deliverMessage(', start);
assert(start >= 0 && end > start, 'handwriting sanitizer must be present');

const context = vm.createContext({ Buffer });
vm.runInContext(
  source.slice(start, end) +
    '\nthis.sanitizeHandwritingPayload = sanitizeHandwritingPayload;',
  context
);

function uint16(value) {
  return [value & 0xFF, (value >> 8) & 0xFF];
}

function packedHandwriting(points) {
  const header = [
    1,
    0x11, 0x22, 0x33, 0xFF,
    ...uint16(55),
    ...uint16(0),
    ...uint16(points.length)
  ];
  const body = [];
  for (const [x, y, t] of points) {
    body.push(...uint16(x), ...uint16(y), ...uint16(t));
  }
  return JSON.stringify({
    version: 1,
    mode: 'handwriting',
    aspect: 1.25,
    background: '#FFFFFFFF',
    duration: 1.23,
    packed: Buffer.from(header.concat(body)).toString('base64')
  });
}

const valid = context.sanitizeHandwritingPayload(
  packedHandwriting([[100, 200, 10], [4095, 0, 120]])
);
assert(valid, 'compact handwriting should be accepted');
const clean = JSON.parse(valid);
assert.strictEqual(clean.mode, 'handwriting');
assert.strictEqual(clean.aspect, 1.25);
assert(clean.packed.length > 16);

const invalid = context.sanitizeHandwritingPayload(
  packedHandwriting([[4096, 200, 10]])
);
assert.strictEqual(invalid, '', 'out-of-range compact point must be rejected');

const standard = JSON.stringify({
  version: 1,
  mode: 'doodle',
  aspect: 1,
  background: '#FFFFFFFF',
  strokes: [{
    points: [{ x: 0.25, y: 0.75, t: 0.5 }],
    color: '#FF0000FF',
    width: 0.02,
    start: 0
  }],
  duration: 0.5
});
const regular = JSON.parse(context.sanitizeHandwritingPayload(standard));
assert.strictEqual(regular.mode, 'doodle');
assert.strictEqual(regular.strokes.length, 1);

console.log('handwriting-compact: passed');
