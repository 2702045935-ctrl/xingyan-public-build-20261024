'use strict';

const crypto = require('node:crypto');

const SUPPORT_TEAMS = Object.freeze([
  { id: 'account', title: '账号安全组', symbol: 'person.badge.shield.checkmark' },
  { id: 'payment', title: '支付风控组', symbol: 'creditcard.and.123' },
  { id: 'messaging', title: '消息与通话组', symbol: 'bubble.left.and.bubble.right' },
  { id: 'privacy', title: '隐私合规组', symbol: 'lock.shield' },
  { id: 'product', title: '产品体验组', symbol: 'slider.horizontal.3' }
]);

const TEAM_RULES = [
  ['payment', /支付|钱包|转账|红包|银行卡|提现|充值|扣款|退款|账单|余额/],
  ['account', /账号|登录|注册|验证码|密码|冻结|封禁|解封|实名|手机号/],
  ['messaging', /聊天|消息|语音|视频|通话|群聊|发送|接收|联网|连接中/],
  ['privacy', /隐私|拉黑|屏蔽|权限|聊天记录|设备|泄露|安全|举报/]
];

function textOf(value) {
  return String(value == null ? '' : value).trim();
}

function teamFor(category, content) {
  const text = textOf(category) + ' ' + textOf(content);
  for (const [team, pattern] of TEAM_RULES) {
    if (pattern.test(text)) {
      return SUPPORT_TEAMS.find((item) => item.id === team);
    }
  }
  return SUPPORT_TEAMS.find((item) => item.id === 'product');
}

function priorityFor(content) {
  const text = textOf(content);
  if (/被骗|盗号|盗刷|扣款|扣钱|支付失败|无法登录|冻结|封禁|泄露|紧急|救命/.test(text)) {
    return 'urgent';
  }
  if (/失败|打不开|闪退|收不到|发不出|一直|异常|错误/.test(text)) {
    return 'high';
  }
  return 'normal';
}

function slaMinutesFor(priority) {
  if (priority === 'urgent') return 10;
  if (priority === 'high') return 30;
  return 120;
}

function normalizeQuery(value) {
  return textOf(value).toLowerCase().replace(/\s+/g, '');
}

function commonBigrams(left, right) {
  const a = normalizeQuery(left);
  const b = normalizeQuery(right);
  if (a.length < 2 || b.length < 2) return 0;
  let hits = 0;
  const seen = new Set();
  for (let i = 0; i < a.length - 1; i += 1) {
    const token = a.slice(i, i + 2);
    if (seen.has(token)) continue;
    seen.add(token);
    if (b.includes(token)) hits += 1;
  }
  return hits;
}

function findKnowledgeAnswer(categories, content) {
  const query = normalizeQuery(content);
  if (query.length < 2) return null;
  let best = null;
  (Array.isArray(categories) ? categories : []).forEach((category) => {
    (Array.isArray(category.items) ? category.items : []).forEach((item) => {
      const question = textOf(item && item.q);
      const answer = textOf(item && item.a);
      if (!question || !answer) return;
      const direct = query.includes(normalizeQuery(question))
        || normalizeQuery(question).includes(query);
      const score = commonBigrams(content, question + ' ' + answer)
        + (direct ? 20 : 0);
      if (!best || score > best.score) {
        best = {
          category: textOf(category.title),
          question,
          answer,
          score
        };
      }
    });
  });
  return best && best.score >= 4 ? best : null;
}

function newUpdate(actor, text, createdAt) {
  return {
    id: 'upd_' + crypto.randomBytes(6).toString('hex'),
    actor,
    text: textOf(text),
    createdAt: String(createdAt || new Date().toISOString())
  };
}

function createSupportCase(input, options) {
  const opts = options || {};
  const now = String(opts.now || new Date().toISOString());
  const content = textOf(input && input.content);
  const category = textOf(input && input.category) || '其它问题';
  const team = teamFor(category, content);
  const priority = priorityFor(content);
  const knowledge = findKnowledgeAnswer(opts.categories, content);
  const slaDueAt = new Date(
    Date.parse(now) + slaMinutesFor(priority) * 60 * 1000
  ).toISOString();
  const updates = [newUpdate('user', content, now)];
  if (knowledge) {
    updates.push(newUpdate('assistant', knowledge.answer, now));
  }
  return {
    id: textOf(input && input.id) || ('tk_' + crypto.randomBytes(8).toString('hex')),
    userId: textOf(input && input.userId),
    username: textOf(input && input.username),
    nickname: textOf(input && input.nickname),
    category,
    title: textOf(input && input.title) || content.slice(0, 24),
    content,
    contact: textOf(input && input.contact),
    status: knowledge ? 'self_service' : 'queued',
    priority,
    teamId: team.id,
    teamName: team.title,
    slaMinutes: slaMinutesFor(priority),
    slaDueAt,
    aiAnswer: knowledge ? knowledge.answer : '',
    aiQuestion: knowledge ? knowledge.question : '',
    aiConfidence: knowledge ? Math.min(0.98, 0.62 + knowledge.score / 30) : 0,
    reply: '',
    updates,
    createdAt: now,
    updatedAt: now,
    repliedAt: '',
    doneAt: ''
  };
}

function normalizeSupportCase(ticket, fallbackNow) {
  const row = Object.assign({}, ticket || {});
  const at = String(row.createdAt || fallbackNow || new Date().toISOString());
  row.id = textOf(row.id);
  row.content = textOf(row.content);
  row.category = textOf(row.category) || '其它问题';
  row.status = textOf(row.status) || 'queued';
  if (row.status === 'pending') row.status = 'queued';
  if (row.status === 'replied' && row.doneAt) row.status = 'closed';
  if (row.status === 'done') row.status = 'closed';
  const team = SUPPORT_TEAMS.find((item) => item.id === row.teamId)
    || teamFor(row.category, row.content);
  row.teamId = team.id;
  row.teamName = textOf(row.teamName) || team.title;
  row.priority = ['urgent', 'high', 'normal'].includes(textOf(row.priority))
    ? textOf(row.priority)
    : priorityFor(row.content);
  row.slaMinutes = Number(row.slaMinutes) || slaMinutesFor(row.priority);
  row.createdAt = at;
  row.updatedAt = textOf(row.updatedAt) || textOf(row.repliedAt) || at;
  row.slaDueAt = textOf(row.slaDueAt)
    || new Date(Date.parse(at) + row.slaMinutes * 60 * 1000).toISOString();
  if (!Array.isArray(row.updates) || !row.updates.length) {
    row.updates = [newUpdate('user', row.content, at)];
    if (row.reply) {
      row.updates.push(newUpdate('agent', row.reply, row.repliedAt || at));
    }
  }
  return row;
}

function addSupportUpdate(ticket, actor, text, now) {
  const row = normalizeSupportCase(ticket, now);
  const update = newUpdate(actor, text, now);
  row.updates = row.updates.concat(update);
  row.updatedAt = update.createdAt;
  return row;
}

module.exports = {
  SUPPORT_TEAMS,
  createSupportCase,
  normalizeSupportCase,
  addSupportUpdate,
  findKnowledgeAnswer,
  teamFor,
  priorityFor
};
