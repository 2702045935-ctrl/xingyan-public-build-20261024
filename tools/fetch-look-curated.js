#!/usr/bin/env node
'use strict';

const fs = require('fs');
const path = require('path');
const { buildLookCurated } = require('../server/lib/look-curated');

const FORBIDDEN = [
  /色情|黄片|裸聊|约炮|成人视频|成人网站/i,
  /赌博|博彩|下注|时时彩|六合彩/i,
  /毒品|冰毒|海洛因|制毒/i,
  /血腥|碎尸|虐杀|砍头/i,
  /诈骗教程|洗钱|黑产|黑客接单/i,
  /强奸|猥亵|性侵|偷拍裙底/i,
  /明星恋情|网红八卦|捉奸/i,
  /测试数据|压力测试|lorem ipsum|广告位招租/i
];

function validate(data) {
  if (!Array.isArray(data.items) || data.items.length !== 100) {
    throw new Error('内容数量不足 100 条');
  }
  const ids = new Set();
  for (const item of data.items) {
    if (!item.id || ids.has(item.id)) {
      throw new Error('内容 ID 重复或为空');
    }
    ids.add(item.id);
    if (!item.title || !item.summary || !item.url) {
      throw new Error('内容字段不完整');
    }
    if (item.sourceTitle || item.sourceKey) {
      throw new Error('来源原文标题泄漏');
    }
    const copy = String(item.title) + ' ' + String(item.summary);
    if (FORBIDDEN.some((pattern) => pattern.test(copy))) {
      throw new Error('检测到敏感异常内容');
    }
    const parsed = new URL(item.url);
    if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') {
      throw new Error('检测到异常外链');
    }
  }
}

async function main() {
  const root = path.resolve(__dirname, '..');
  const output = process.argv[2]
    ? path.resolve(process.argv[2])
    : path.join(root, 'server', 'data', 'look-curated.json');
  const data = await buildLookCurated({ limit: 100 });
  validate(data);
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
