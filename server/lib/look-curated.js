'use strict';

const UNSAFE_TEXT = [
  /色情|黄片|裸聊|约炮|成人视频|成人网站/i,
  /赌博|博彩|下注|棋牌充值|时时彩|六合彩/i,
  /毒品|冰毒|海洛因|大麻交易|制毒/i,
  /血腥|碎尸|虐杀|自残视频|砍头/i,
  /诈骗教程|洗钱|套现课程|黑产|黑客接单/i,
  /致\d+死|伤亡|遇难|身亡|尸体|灭门|投毒|自杀|跳楼|失踪/i,
  /强奸|猥亵|性侵|偷拍裙底/i,
  /彩礼|离婚|婚后出轨|捉奸|明星恋情|网红八卦/i,
  /被警方带走|当街斗殴|街头冲突|床单一周不换/i,
  /测试数据|压力测试|lorem ipsum|广告位招租/i
];

const SAFE_PUBLISHERS = new Set([
  '人民日报', '人民网', '金台资讯', '新华社', '新华社新闻', '央视新闻',
  '中国新闻网', '中国新闻周刊', '第一财经', '澎湃新闻', '南方都市报',
  '红星新闻', '九派新闻', '极目新闻', '环球网', '环球时报',
  '腾讯新闻', '腾讯科技', '新浪新闻', '今日头条', '百度热搜',
  '财联社', '经济日报', '科技日报', '北京日报', '长安街知事',
  '新京报', '界面新闻', '北京网络举报', '梅斯医学MedSci'
]);

const SOURCE_ENDPOINTS = [
  {
    name: '腾讯新闻',
    host: 'news.qq.com',
    url: 'https://r.inews.qq.com/gw/event/hot_ranking_list?ids_hash=&offset=0&page_size=50',
    referer: 'https://news.qq.com/',
    parse(data) {
      const list = (((data || {}).idlist || [])[0] || {}).newslist || [];
      return list.map((item, index) => ({
        id: 'qq_' + String(item.id || index),
        title: text(item.title),
        summary: text(item.abstract || item.nlpAbstract),
        source: text(item.source || item.chlname) || '腾讯新闻',
        url: cleanURL(item.url || item.surl || item.short_url),
        cover: cleanImage(
          (item.thumbnails && item.thumbnails[0])
          || item.fimgUrl
          || item.bigImage
        ),
        hot: Math.max(0, Number(item.hotScore || item.readCount) || 0),
        publishedAt: timestamp(item.timestamp || item.publish_time)
      }));
    }
  },
  {
    name: '新浪新闻',
    host: 'news.sina.com.cn',
    url: 'https://feed.mix.sina.com.cn/api/roll/get?pageid=153&lid=2509&k=&num=50&page=1',
    referer: 'https://news.sina.com.cn/',
    parse(data) {
      const list = (((data || {}).result || {}).data) || [];
      return list.map((item, index) => {
        const images = Array.isArray(item.images) ? item.images : [];
        const image = images[0] && (images[0].u || images[0].url);
        return {
          id: 'sina_' + String(item.docid || item.oid || index),
          title: text(item.title),
          summary: text(item.intro || item.summary || item.wapsummary),
          source: text(item.media_name) || '新浪新闻',
          url: cleanURL(item.wapurl || item.url),
          cover: cleanImage(image || (item.img && item.img.u)),
          hot: Math.max(0, Number(item.comment_total || item.hot) || 0),
          publishedAt: timestamp(Number(item.ctime || 0) * 1000)
        };
      });
    }
  },
  {
    name: '今日头条',
    host: 'toutiao.com',
    url: 'https://www.toutiao.com/hot-event/hot-board/?origin=toutiao_pc',
    referer: 'https://www.toutiao.com/',
    parse(data) {
      const list = ((data || {}).data || []).slice(0, 50);
      return list.map((item, index) => {
        const id = String(item.ClusterIdStr || item.ClusterId || index);
        const image = item.Image && (
          item.Image.url
          || ((item.Image.url_list || [])[0] || {}).url
        );
        return {
          id: 'toutiao_' + id,
          title: text(item.Title),
          summary: '',
          source: '今日头条',
          url: cleanURL(item.Url) || ('https://www.toutiao.com/trending/' + id + '/'),
          cover: cleanImage(image),
          hot: Math.max(0, Number(item.HotValue) || 0),
          publishedAt: 0
        };
      });
    }
  },
  {
    name: '百度热搜',
    host: 'baidu.com',
    url: 'https://top.baidu.com/api/board?platform=wise&tab=realtime',
    referer: 'https://top.baidu.com/board',
    parse(data) {
      const list = [];
      ((((data || {}).data || {}).cards) || []).forEach((card) => {
        (card.content || []).forEach((group) => {
          (group.content || []).forEach((item) => list.push(item));
        });
      });
      return list.slice(0, 50).map((item, index) => ({
        id: 'baidu_' + text(item.url || index).slice(-28),
        title: text(item.word),
        summary: text(item.desc),
        source: '百度热搜',
        url: cleanURL(item.url),
        cover: cleanImage(item.img || item.cover),
        hot: Math.max(0, Number(item.hotScore) || 0),
        publishedAt: 0
      }));
    }
  }
];

const HOST_SUFFIXES = [
  'qq.com',
  'sina.com.cn',
  'toutiao.com',
  'baidu.com',
  'bilibili.com'
];

function text(value) {
  return String(value || '')
    .replace(/<[^>]*>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/gi, "'")
    .replace(/\s+/g, ' ')
    .trim();
}

function cleanURL(value) {
  const raw = text(value);
  if (!raw) return '';
  try {
    const url = new URL(raw.startsWith('//') ? 'https:' + raw : raw);
    if (url.protocol !== 'https:' && url.protocol !== 'http:') return '';
    if (!HOST_SUFFIXES.some((suffix) => {
      const host = url.hostname.toLowerCase();
      return host === suffix || host.endsWith('.' + suffix);
    })) return '';
    return url.toString();
  } catch (_) {
    return '';
  }
}

function cleanImage(value) {
  const raw = text(value);
  if (!raw) return '';
  try {
    const url = new URL(raw.startsWith('//') ? 'https:' + raw : raw);
    if (url.protocol !== 'https:' && url.protocol !== 'http:') return '';
    return url.toString();
  } catch (_) {
    return '';
  }
}

function timestamp(value) {
  const number = Number(value) || 0;
  if (!number) return 0;
  return number < 1e12 ? number * 1000 : number;
}

function categoryOf(title, summary) {
  const value = title + ' ' + summary;
  if (/科技|芯片|手机|电脑|人工智能|AI|机器人|互联网|软件|卫星|航天/i.test(value)) return '科技';
  if (/财经|股票|基金|银行|经济|楼市|房价|汽车|消费|公司|利润/i.test(value)) return '财经';
  if (/体育|足球|篮球|比赛|冠军|奥运|乒乓|球员|联赛/i.test(value)) return '体育';
  if (/电影|电视剧|综艺|歌手|演员|音乐|票房|演唱会/i.test(value)) return '娱乐';
  if (/健康|医院|疾病|医生|药品|睡眠|饮食|运动|养生/i.test(value)) return '健康';
  if (/教育|学校|高考|大学|老师|学生|考试|课程/i.test(value)) return '教育';
  if (/国际|美国|欧洲|日本|韩国|俄罗斯|英国|法国|全球/i.test(value)) return '国际';
  return '社会';
}

function safeItem(item) {
  const title = text(item && item.title);
  const summary = text(item && item.summary).slice(0, 180);
  const url = cleanURL(item && item.url);
  if (title.length < 6 || title.length > 120 || !url) return null;
  const full = title + ' ' + summary;
  if (UNSAFE_TEXT.some((pattern) => pattern.test(full))) return null;
  if (/^(广告|推广|专题|直播回放)[:：\s]/.test(title)) return null;
  const source = text(item.source) || '看点中国';
  if (!SAFE_PUBLISHERS.has(source)) return null;
  return {
    id: text(item.id) || ('look_' + Buffer.from(url).toString('base64url').slice(0, 24)),
    title,
    summary,
    source,
    url,
    cover: cleanImage(item.cover),
    category: categoryOf(title, summary),
    hot: Math.max(0, Number(item.hot) || 0),
    publishedAt: Math.max(0, Number(item.publishedAt) || 0)
  };
}

async function fetchSource(source) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 12000);
  try {
    const response = await fetch(source.url, {
      headers: {
        'User-Agent': 'Mozilla/5.0 XingyanLook/1.0',
        Referer: source.referer
      },
      signal: controller.signal
    });
    if (!response.ok) return [];
    const data = await response.json();
    return source.parse(data).map(safeItem).filter(Boolean);
  } catch (_) {
    return [];
  } finally {
    clearTimeout(timer);
  }
}

function titleKey(title) {
  return title
    .toLowerCase()
    .replace(/[\s，。！？、；：“”‘’（）()【】\[\]—\-·]/g, '');
}

async function buildLookCurated(options = {}) {
  const limit = Math.max(20, Math.min(100, Number(options.limit) || 100));
  const batches = await Promise.all(SOURCE_ENDPOINTS.map(fetchSource));
  const seen = new Set();
  const queues = batches.map((rows) => rows.slice());
  const output = [];

  // Round-robin keeps one source from dominating the first screen.
  while (output.length < limit && queues.some((queue) => queue.length)) {
    for (const queue of queues) {
      while (queue.length) {
        const item = queue.shift();
        const key = titleKey(item.title);
        if (!key || seen.has(key)) continue;
        seen.add(key);
        output.push(item);
        break;
      }
      if (output.length >= limit) break;
    }
  }

  return {
    version: 1,
    generatedAt: Date.now(),
    sources: SOURCE_ENDPOINTS.map((source) => source.name),
    policy: 'mainstream-public-news-only',
    items: output
  };
}

module.exports = {
  buildLookCurated,
  safeItem,
  titleKey
};
