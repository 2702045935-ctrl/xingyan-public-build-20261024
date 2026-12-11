'use strict';

const assert = require('assert');
const {
  safeItem,
  titleKey
} = require('../lib/look-curated');
const { LookRankingKernel } = require('../lib/look-ranking');

function article(id, title, category, source, ageHours, hot) {
  return {
    id,
    title,
    summary: title + '，这是用于测试的公开资讯摘要。',
    source,
    url: 'https://news.qq.com/rain/a/' + id,
    cover: 'https://inews.gtimg.com/newsapp_bt/' + id + '.jpg',
    category,
    hot,
    publishedAt: Date.now() - ageHours * 3600000
  };
}

const unsafeCases = [
  '色情网站合集',
  '赌博下注技巧',
  '毒品交易路线',
  '血腥碎尸现场',
  '诈骗教程与洗钱课程',
  '工厂爆炸致3死33伤',
  '女子收420万彩礼后离婚'
];

unsafeCases.forEach((title, index) => {
  assert.strictEqual(
    safeItem(article('unsafe_' + index, title, '社会', '腾讯新闻', 1, 10)),
    null,
    'unsafe content must be rejected'
  );
});

assert.strictEqual(
  safeItem({
    ...article('bad_host', '正规标题但来源异常', '社会', '腾讯新闻', 1, 10),
    url: 'https://example.com/phishing'
  }),
  null,
  'non-allowlisted hosts must be rejected'
);

assert.strictEqual(
  titleKey('同一个标题！'),
  titleKey('同一个标题'),
  'title deduplication must ignore punctuation'
);

const rewritten = safeItem(
  article(
    'rewrite_1',
    '新一代国产芯片进入量产阶段并推动产业升级',
    '科技',
    '腾讯新闻',
    1,
    100
  )
);
assert.ok(rewritten);
assert.notStrictEqual(
  rewritten.title,
  '新一代国产芯片进入量产阶段并推动产业升级',
  'display copy must be editorially rewritten instead of using source text'
);
assert.ok(
  rewritten.title.includes('国产芯片')
    || rewritten.title.includes('科技'),
  'editorial copy should retain useful topic keywords'
);

const kernel = new LookRankingKernel();
const corpus = [
  article('tech_1', '新一代国产芯片进入量产阶段', '科技', '腾讯新闻', 1, 8000),
  article('tech_2', '人工智能模型提升手机端效率', '科技', '新浪新闻', 2, 6500),
  article('sports_1', '全国篮球联赛结束关键比赛', '体育', '百度热搜', 3, 9000),
  article('finance_1', '消费市场发布最新经济数据', '财经', '今日头条', 4, 7200),
  article('health_1', '医生介绍夏季健康饮食方法', '健康', '腾讯新闻', 5, 4000)
];

kernel.record('u1', [
  { itemId: 'tech_1', type: 'read', category: '科技', source: '腾讯新闻' },
  { itemId: 'tech_2', type: 'complete', category: '科技', source: '新浪新闻' }
]);
kernel.record('friend', [
  { itemId: 'sports_1', type: 'read', category: '体育', source: '百度热搜' }
]);

const ranked = kernel.rank('u1', corpus, {
  friendIds: ['friend'],
  limit: 5
});
assert.strictEqual(ranked.length, 5);
assert.ok(
  ranked.some((item) => item.reason === 'friend'),
  'friend activity must influence the recommendation reason'
);
assert.ok(
  ranked.findIndex((item) => item.id === 'tech_1')
    <= ranked.findIndex((item) => item.id === 'health_1'),
  'interest-affinity items must outrank unrelated older stories'
);

console.log('look-curated: passed');
