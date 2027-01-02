#!/usr/bin/env python3
from __future__ import annotations

import importlib.util
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def load_builder():
    path = ROOT / "tools" / "build-l10n-gaps.py"
    spec = importlib.util.spec_from_file_location("build_l10n_gaps", path)
    if spec is None or spec.loader is None:
        raise SystemExit(f"Unable to load {path}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


BUILDER = load_builder()
TR_KEY = re.compile(r'\bTr\(\s*"((?:\\.|[^"\\])*)"\s*\)')
SWIFT_STRING = re.compile(r'"((?:\\.|[^"\\])*)"')
HAN = re.compile(r"[\u3400-\u9fff]")
UI_HINT = re.compile(
    r'\b(?:Text|Button|Label|TextField|SecureField|NavBar|'
    r'navigationTitle|alert|confirmationDialog|accessibilityLabel)\s*\('
)


MODULES = [
    (
        Path("Modules/MusicFeature"),
        "MusicFeatureJapanese",
        Path("Modules/MusicFeature/MusicFeatureJapanese.swift"),
    ),
    (
        Path("Modules/VideoFeature"),
        "VideoFeatureJapanese",
        Path("Modules/VideoFeature/VideoFeatureJapanese.swift"),
    ),
    (
        Path("Modules/MiniAppFeature"),
        "MiniAppFeatureJapanese",
        Path("Modules/MiniAppFeature/MiniAppFeatureJapanese.swift"),
    ),
    (
        Path("Modules/XingyanAssistantFeature"),
        "XingyanAssistantJapanese",
        Path(
            "Modules/XingyanAssistantFeature/"
            "XingyanAssistantJapanese.swift"
        ),
    ),
]


CURATED = {
    "小星助手": "小星アシスタント",
    "小星": "小星",
    "返回": "戻る",
    "完成": "完了",
    "取消": "キャンセル",
    "发送": "送信",
    "停止生成": "生成を停止",
    "复制": "コピー",
    "分享": "共有",
    "清除": "消去",
    "删除": "削除",
    "保存": "保存",
    "设置": "設定",
    "搜索": "検索",
    "更多": "その他",
    "重试": "再試行",
    "加载中…": "読み込み中…",
    "正在加载": "読み込み中…",
    "重新加载": "再読み込み",
    "重新生成": "再生成",
    "重新识别": "再認識",
    "听一听": "聴いてみる",
    "喜欢": "いいね",
    "正在听": "再生中",
    "首": "曲",
    "已转发给": "転送先",
    "播放": "再生",
    "暂停": "一時停止",
    "继续播放": "再生を再開",
    "上一首": "前の曲",
    "下一首": "次の曲",
    "收藏": "お気に入り",
    "已收藏": "お気に入り済み",
    "下载": "ダウンロード",
    "已下载": "ダウンロード済み",
    "推荐": "おすすめ",
    "热门": "人気",
    "最新": "最新",
    "关注": "フォロー",
    "已关注": "フォロー中",
    "评论": "コメント",
    "点赞": "いいね",
    "发布": "投稿",
    "拍摄": "撮影",
    "上传": "アップロード",
    "编辑": "編集",
    "草稿": "下書き",
    "画质": "画質",
    "播放中": "再生中",
    "暂无内容": "コンテンツはありません",
    "没有更多了": "これ以上ありません",
    "本地预览": "ローカルプレビュー",
    "准备就绪": "準備完了",
    "连接中": "接続中",
    "在线": "オンライン",
    "连接异常": "接続エラー",
    "对话记录": "会話履歴",
    "正在朗读": "読み上げ中",
    "朗读": "読み上げ",
    "历史对话": "会話履歴",
    "新对话": "新しい会話",
    "最近对话": "最近の会話",
    "常用能力": "よく使う機能",
    "试试这样问我": "質問例",
    "对话设置": "会話設定",
    "智能体广场": "エージェント一覧",
    "添加内容": "コンテンツを追加",
    "语音输入": "音声入力",
    "语音通话": "音声通話",
    "智能体": "エージェント",
    "即将接入": "近日対応",
    "拍照识字": "カメラで文字認識",
    "识别图片文字": "画像の文字を認識",
    "选择有文字的图片": "文字のある画像を選択",
    "系统朗读": "システムの読み上げ",
    "系统语音": "システム音声",
    "清空本机对话": "このデバイスの会話を消去",
    " 首": " 曲",
    "%d 首": "%d 曲",
    "正在导入 ": "インポート中 ",
    "正在播放": "再生中",
    "民谣": "フォーク",
    "嘻哈": "ヒップホップ",
    "国风": "中華ポップ",
    "电音": "エレクトロニック",
    "电子": "エレクトロニック",
    "纯音乐": "インストゥルメンタル",
    "听歌模式": "再生モード",
    "星言听一听": "星言ミュージック",
    "朋友正在听": "友だちが再生中",
    "未知歌手": "不明なアーティスト",
    "暂无歌词": "歌詞はありません",
    "朋友推荐还没有内容": "友だちのおすすめはまだありません",
    "推荐模式": "おすすめモード",
    "定时": "タイマー",
    "关闭定时": "タイマーをオフ",
    "已暂停": "一時停止中",
    "开始演唱": "歌い始める",
    "发布中": "公開中",
    "发布中…": "公開中…",
    "已转发给 ": "転送先 ",
    "条评论": "件のコメント",
    "位朋友": "人の友だち",
    "可以发布": "公開できます",
    "取消发布": "公開をキャンセル",
    "已取消关注": "フォロー解除済み",
    "视频号": "ビデオチャンネル",
    "来自星言的视频": "星言のビデオ",
    "查看作者主页": "作者のプロフィールを表示",
    "添加话题和好友，更容易被发现": "トピックと友だちを追加すると見つけてもらいやすくなります",
    "链接已复制，去「发现 → 朋友圈」粘贴就能发": "リンクをコピーしました。「ワールド → モーメンツ」に移動して貼り付けると投稿できます",
    "小程序": "ミニアプリ",
    "仅支持小程序内部页面": "ミニアプリ内のページのみ利用できます",
    "后台新增的小程序会自动归入对应类目，不用重新出包。": "管理画面で追加したミニアプリは自動的に分類されます。再ビルドは不要です。",
    "好友排名": "友だちランキング",
    "我的收藏": "お気に入り",
    "已分享": "共有済み",
    "已复制": "コピーしました",
    "取消收藏": "お気に入りから削除",
    "点开就能玩": "タップしてプレイ",
    "点开即可使用": "タップして利用",
    "正在准备": "準備中",
    "Hi，我是小星": "こんにちは、小星です",
    "和小星通话": "小星と通話",
    "小星 · 语音通话": "小星・音声通話",
    "小星正在准备": "小星が準備中",
    "小星正在准备回答": "小星が回答を準備中",
    "字": "文字",
    "已收到附件": "添付ファイルを受信しました",
    "拍摄的图片": "撮影した写真",
}


def module_keys(directory: Path) -> list[str]:
    keys: set[str] = set()
    for path in sorted(directory.glob("*.swift")):
        if path.name.endswith("Japanese.swift"):
            continue
        text = path.read_text(encoding="utf-8")
        for match in TR_KEY.finditer(text):
            if "\\(" in match.group(1):
                continue
            key = BUILDER.decode_swift('"' + match.group(1) + '"')
            if key.strip():
                keys.add(key)
        for line in text.splitlines():
            if line.lstrip().startswith("//") or not UI_HINT.search(line):
                continue
            for match in SWIFT_STRING.finditer(line):
                raw = match.group(1)
                if "\\(" in raw:
                    continue
                key = BUILDER.decode_swift('"' + raw + '"')
                if HAN.search(key):
                    keys.add(key)
    return sorted(keys)


def main() -> None:
    for directory, enum_name, output in MODULES:
        keys = module_keys(ROOT / directory)
        existing = {
            key: value
            for key, value in BUILDER.load_swift_dict(ROOT / output).items()
            if value.strip()
        }
        gap = BUILDER.build_language(
            target="ja",
            curated=CURATED,
            existing=existing,
            keys=keys,
        )
        key_set = set(keys)
        values = {
            key: value
            for key, value in {**existing, **gap}.items()
            if key in key_set
        }
        BUILDER.write_dict(ROOT / output, enum_name, values)
        print(
            f"{directory}: keys={len(keys)} values={len(values)}",
            flush=True,
        )


if __name__ == "__main__":
    main()
