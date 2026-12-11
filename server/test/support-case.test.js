'use strict';

const assert = require('assert');
const {
  createSupportCase,
  normalizeSupportCase,
  addSupportUpdate,
  findKnowledgeAnswer
} = require('../lib/support-case');

const categories = [
  {
    title: '账号与登录',
    items: [
      {
        q: '收不到验证码怎么办',
        a: '检查手机号，等待 60 秒后重新获取。'
      }
    ]
  },
  {
    title: '支付与零钱',
    items: [
      {
        q: '转账失败会扣钱吗',
        a: '失败交易不会扣款，银行冻结金额会自动退回。'
      }
    ]
  }
];

const knowledge = findKnowledgeAnswer(categories, '我转账失败会扣钱吗');
assert.ok(knowledge);
assert.strictEqual(knowledge.category, '支付与零钱');

const at = '2026-12-11T08:00:00.000Z';
const selfService = createSupportCase({
  id: 'tk_test_1',
  userId: 'u1',
  category: '支付与零钱',
  content: '转账失败会扣钱吗'
}, { categories, now: at });
assert.strictEqual(selfService.status, 'self_service');
assert.strictEqual(selfService.teamId, 'payment');
assert.strictEqual(selfService.priority, 'urgent');
assert.strictEqual(selfService.updates.length, 2);
assert.ok(selfService.aiAnswer.includes('自动退回'));

const escalated = addSupportUpdate(
  selfService,
  'user',
  '需要人工核实',
  '2026-12-11T08:01:00.000Z'
);
assert.strictEqual(escalated.updates.length, 3);
assert.strictEqual(escalated.updates[2].actor, 'user');

const legacy = normalizeSupportCase({
  id: 'tk_legacy',
  userId: 'u2',
  category: '聊天',
  content: '消息一直发不出去',
  status: 'pending',
  createdAt: at
}, at);
assert.strictEqual(legacy.status, 'queued');
assert.strictEqual(legacy.teamId, 'messaging');
assert.ok(legacy.updates.length >= 1);
assert.ok(legacy.slaDueAt);

console.log('support-case: passed');
