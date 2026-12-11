#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');
const { buildLookCurated } = require('../server/lib/look-curated');

async function main() {
  const root = path.resolve(__dirname, '..');
  const output = process.argv[2]
    ? path.resolve(process.argv[2])
    : path.join(root, 'server', 'data', 'look-curated.json');
  const data = await buildLookCurated({ limit: 100 });
  if (!data.items.length) {
    throw new Error('没有拿到符合安全规则的内容');
  }
  fs.mkdirSync(path.dirname(output), { recursive: true });
  const temp = output + '.tmp-' + process.pid;
  fs.writeFileSync(temp, JSON.stringify(data, null, 2));
  fs.renameSync(temp, output);
  console.log(JSON.stringify({
    ok: true,
    output,
    count: data.items.length,
    sources: data.sources,
    generatedAt: data.generatedAt
  }, null, 2));
}

main().catch((error) => {
  console.error(error.message || String(error));
  process.exit(1);
});
