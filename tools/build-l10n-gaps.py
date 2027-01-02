#!/usr/bin/env python3
from __future__ import annotations

import json
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "Sources"
ENDPOINT = "https://translate.googleapis.com/translate_a/single"
ENTRY = re.compile(
    r'^\s*("(?:\\.|[^"\\])*")\s*:\s*("(?:\\.|[^"\\])*")\s*,?\s*$'
)
TR_KEY = re.compile(r'\bTr\(\s*"((?:\\.|[^"\\])*)"\s*\)')
HELPER_ZERO_KEY = re.compile(
    r'\b(?:festivalCopy|sendEffectCopy|aggregateCopy|nativeChatMenuText|'
    r'homeShortcutCopy)\(\s*"((?:\\.|[^"\\])*)"'
)
HELPER_LABELED_KEY = re.compile(
    r'\bsessionCopy\(\s*zh:\s*"((?:\\.|[^"\\])*)"'
)
HELPER_BARE_KEY = re.compile(
    r'\b(?:copy|localized)\(\s*"((?:\\.|[^"\\])*)"'
)
SWIFT_STRING = re.compile(r'"((?:\\.|[^"\\])*)"')
HAN = re.compile(r"[\u3400-\u9fff]")
UI_LITERAL_HINT = re.compile(
    r"(?:\b(?:Text|Button|Label|TextField|SecureField|app\.show|NavBar|"
    r"navigationTitle|alert|confirmationDialog|ProgressView|accessibilityLabel)"
    r"\s*\(|\b(?:title|body|message|subtitle|placeholder|status|phaseText|tip|"
    r"error|errorText|text)\s*[:=])"
)
PLACEHOLDER = re.compile(
    r"%(?:\d+\$)?(?:@|(?:ll|l|h)?[diu]|(?:\.\d+)?f|s)"
)
SEPARATOR = " ⟪ZXQ_LOCALIZATION_SEGMENT_7F3A⟫ "


EN_CURATED = {
    "对方正在输入": "Typing…",
    "正在输入": "Typing…",
    "正在连接": "Connecting…",
    "已连接": "Connected",
    "重连中": "Reconnecting…",
    "离线": "Offline",
    "正在建立实时消息通道": "Connecting to Messages…",
    "正在收取最新会话": "Checking for conversations…",
    "正在刷新会话与消息": "Refreshing conversations and messages…",
    "正在校准本机消息": "Syncing on-device messages…",
    "仅显示本机已保存会话": "Showing saved conversations on this device",
    "消息实时收取": "Live message delivery",
    "会话已是最新": "Conversations are up to date",
    "离线 · 本机消息": "Offline · On-device messages",
    "回到最新消息": "Jump to Latest",
    "跳到最早未读消息": "Jump to Oldest Unread",
    "未读消息": "Unread messages",
    "未读消息数": "Unread messages",
    "条未读通知": "unread notifications",
    "打开账户侧边栏": "Open account sidebar",
    "调整横屏左右分栏": "Adjust landscape split",
    "会话": "Chat",
    "当前账号": "Current account",
    "选择消息": "Select messages",
    "项已选择": "selected",
    "取消全选": "Deselect All",
    "全选": "Select All",
    "回应": "React",
    "添加回应": "Add Reaction",
    "查看名片": "View Contact Card",
    "星言身份": "Xingyan Identity",
    "星言号": "Xingyan ID",
    "星言号：": "Xingyan ID: ",
    "星言天气": "Xingyan Weather",
    "切换天气城市": "Change Weather Location",
    "重新定位": "Use Current Location",
    "最高": "High",
    "最低": "Low",
    "未来 10 天": "10-Day Forecast",
    "逐小时预报": "Hourly Forecast",
    "实时天气": "Live Weather",
    "选择城市": "Choose Location",
    "热门城市": "Popular Cities",
    "天气暂时拿不到": "Weather Unavailable",
    "查看天气和出行提醒": "Open Weather and Travel Guidance",
    "今日天气、温度与出行提醒": "Today’s weather, temperature and travel guidance",
    "更换壁纸": "Change Wallpaper",
    "壁纸": "Wallpaper",
    "壁纸预览": "Wallpaper Preview",
    "壁纸实时预览": "Live Wallpaper Preview",
    "实时预览": "Live Preview",
    "星言全景壁纸": "Xingyan Panorama Wallpaper",
    "星言全景壁纸，上下连续": "Xingyan Panorama Wallpaper, continuous vertically",
    "使用全局背景": "Use Global Background",
    "跟随全局背景": "Use Global Background",
    "跟随全局设置变化": "Follows the global setting",
    "跟随聊天背景设置自动变化": "Updates automatically with your chat background",
    "从相册选择": "Choose from Photos",
    "从相册": "From Photos",
    "选择一张照片作为聊天壁纸": "Choose a photo to use as your chat wallpaper",
    "颜色与自选": "Colors & Custom",
    "壁纸来源": "Wallpaper Sources",
    "壁纸效果": "Wallpaper Effects",
    "显示效果": "Display Effects",
    "自动背景": "Automatic Background",
    "原图无损 · 本机优先": "Original quality · Stored on this device first",
    "浅色与深色均保留壁纸原始画质。": "Keeps the wallpaper’s original image quality in Light and Dark Mode.",
    "预设色板与自定义色均会实时保存。": "Preset and custom colors are saved immediately.",
    "正在更新壁纸…": "Updating Wallpaper…",
    "实时预览 · 沉浸式延展": "Live Preview · Immersive Extension",
    "背景显示": "Background Display",
    "添加朋友": "Add Friends",
    "添加好友": "Add Friends",
    "发起群聊": "New Group",
    "好友申请已发送，请等待对方通过": "Friend request sent. Waiting for approval.",
    "已通过朋友验证，现在可以聊天了": "Friend request accepted. You can start chatting now.",
    "你们已成为朋友": "You’re Now Friends",
    "你们已成为朋友，现在可以开始聊天了": "You’re now friends and can start chatting.",
    "现在可以开始聊天了": "You can start chatting now.",
    "删除好友": "Delete Friend",
    "删除朋友": "Delete Friend",
    "删除": "Delete",
    "取消": "Cancel",
    "完成": "Done",
    "发送": "Send",
    "搜索": "Search",
    "搜索会话、联系人与消息": "Search chats, contacts, and messages",
    "内容与动态": "Content & Activity",
    "社交与互动": "Social & Interaction",
    "设置": "Settings",
    "更多": "More",
    "重试": "Try Again",
    "好": "OK",
    "好的": "OK",
    "确定": "OK",
    "返回": "Back",
    "关闭": "Close",
    "继续": "Continue",
    "正在加载": "Loading…",
    "加载中…": "Loading…",
    "请稍候…": "Please wait…",
    "网络连接失败": "No Network Connection",
    "连接失败": "Connection Failed",
    "保存失败": "Couldn’t Save",
    "操作失败": "Action Failed",
    "发送失败": "Message Not Sent",
    "上传失败，再试一次": "Upload failed. Try again.",
    "说话发送": "Talk to Send",
    "停顿后自动识别": "Recognizes automatically after a pause",
    "点击继续或停止": "Tap to continue or stop",
    "发送给": "Send to",
    "正在听，请自然说话": "Listening. Speak naturally.",
    "说“发送”确认，或点发送": "Say “Send” to confirm, or tap Send.",
    "正在听你的语音指令…": "Listening for your voice command…",
    "正在读回消息…": "Reading it back…",
    "插话": "Interrupt",
    "听到的内容": "Transcript",
    "语音确认": "Voice Confirm",
    "听到的话会实时显示在这里": "Your speech appears here in real time.",
    "还没有听到内容": "Nothing heard yet",
    "“发送” — 发出消息": "“Send” — send the message",
    "“取消” — 不发送": "“Cancel” — discard it",
    "重说": "Try Again",
    "改文字": "Edit Text",
    "重新说": "Speak Again",
    "停止聆听": "Stop Listening",
    "点击停止并确认": "Tap to stop and review",
    "听懂了，确认后发送": "Got it. Review and send.",
    "正在准备麦克风…": "Preparing microphone…",
    "正在识别…": "Recognizing…",
    "正在准备…": "Preparing…",
    "停止并确认": "Stop and Review",
    "没有听清，请再说一次": "Didn’t catch that. Please try again.",
    "轻点说话 · 长按语音": "Tap to talk · Hold for voice",
    "轻点说话发送": "Tap to talk and send",
    "长按可发送语音消息": "Hold to send a voice message",
    "轻点说话发送，按住切换到语音消息": "Tap to talk and send; hold for voice messages",
    "没给语音识别权限：设置 → 隐私 → 语音识别 里打开": "Speech Recognition permission is off. Enable it in Settings → Privacy → Speech Recognition.",
    "没给麦克风权限：设置 → 隐私 → 麦克风 里打开": "Microphone permission is off. Enable it in Settings → Privacy → Microphone.",
    "麦克风被别的 App 占着，等一下再点一次": "Another app is using the microphone. Try again in a moment.",
    "麦克风还没准备好，再点一次话筒": "The microphone isn’t ready. Tap the microphone again.",
    "麦克风打不开，等一下再试": "Couldn’t open the microphone. Try again shortly.",
    "语音被通话或系统打断，请重新说": "Speech was interrupted by a call or the system. Please try again.",
}


RU_CURATED = {
    "对方正在输入": "Печатает…",
    "正在输入": "Печатает…",
    "正在连接": "Подключение…",
    "已连接": "Подключено",
    "重连中": "Переподключение…",
    "离线": "Не в сети",
    "正在建立实时消息通道": "Подключение к сообщениям…",
    "正在收取最新会话": "Проверка новых чатов…",
    "正在刷新会话与消息": "Обновление чатов и сообщений…",
    "正在校准本机消息": "Синхронизация сообщений на устройстве…",
    "仅显示本机已保存会话": "Показаны чаты, сохранённые на этом устройстве",
    "消息实时收取": "Доставка сообщений в реальном времени",
    "会话已是最新": "Все чаты обновлены",
    "离线 · 本机消息": "Не в сети · Сообщения на устройстве",
    "回到最新消息": "К последним сообщениям",
    "跳到最早未读消息": "К первому непрочитанному",
    "未读消息": "Непрочитанные сообщения",
    "条未读通知": "непрочитанных уведомлений",
    "打开账户侧边栏": "Открыть боковую панель аккаунта",
    "调整横屏左右分栏": "Изменить ширину панелей",
    "当前账号": "Текущий аккаунт",
    "选择消息": "Выбрать сообщения",
    "项已选择": "выбрано",
    "取消全选": "Снять выбор",
    "全选": "Выбрать все",
    "回应": "Реакция",
    "添加回应": "Добавить реакцию",
    "查看名片": "Открыть карточку",
    "星言身份": "Профиль Синъянь",
    "星言号": "ID Синъянь",
    "星言号：": "ID Синъянь: ",
    "星言天气": "Погода Синъянь",
    "切换天气城市": "Изменить город",
    "重新定位": "Определить местоположение",
    "最高": "Макс.",
    "最低": "Мин.",
    "未来 10 天": "Прогноз на 10 дней",
    "逐小时预报": "Почасовой прогноз",
    "实时天气": "Погода сейчас",
    "选择城市": "Выбрать город",
    "热门城市": "Популярные города",
    "天气暂时拿不到": "Погода недоступна",
    "查看天气和出行提醒": "Открыть погоду и рекомендации",
    "今日天气、温度与出行提醒": "Погода, температура и рекомендации на сегодня",
    "更换壁纸": "Сменить обои",
    "壁纸": "Обои",
    "壁纸预览": "Предпросмотр обоев",
    "壁纸实时预览": "Предпросмотр обоев в реальном времени",
    "实时预览": "Предпросмотр",
    "星言全景壁纸": "Панорамные обои Синъянь",
    "星言全景壁纸，上下连续": "Панорамные обои Синъянь без разрывов по вертикали",
    "使用全局背景": "Общий фон",
    "跟随全局背景": "Общий фон",
    "跟随全局设置变化": "Следует общей настройке",
    "跟随聊天背景设置自动变化": "Меняется вместе с фоном чатов",
    "从相册选择": "Выбрать из медиатеки",
    "从相册": "Из медиатеки",
    "选择一张照片作为聊天壁纸": "Выберите фото для фона чата",
    "颜色与自选": "Цвета и свои",
    "壁纸来源": "Источники обоев",
    "壁纸效果": "Эффекты обоев",
    "显示效果": "Отображение",
    "自动背景": "Автоматический фон",
    "原图无损 · 本机优先": "Без потери качества · Сначала на устройстве",
    "浅色与深色均保留壁纸原始画质。": "В светлой и тёмной теме сохраняется исходное качество обоев.",
    "预设色板与自定义色均会实时保存。": "Готовые и пользовательские цвета сохраняются сразу.",
    "正在更新壁纸…": "Обновление обоев…",
    "实时预览 · 沉浸式延展": "Предпросмотр · Полноэкранное продолжение",
    "背景显示": "Отображение фона",
    "添加朋友": "Добавить друзей",
    "添加好友": "Добавить друзей",
    "发起群聊": "Новый групповой чат",
    "好友申请已发送，请等待对方通过": "Запрос отправлен. Ожидается подтверждение.",
    "已通过朋友验证，现在可以聊天了": "Запрос принят. Теперь можно общаться.",
    "你们已成为朋友": "Теперь вы друзья",
    "你们已成为朋友，现在可以开始聊天了": "Теперь вы друзья и можете начать общение.",
    "现在可以开始聊天了": "Теперь можно начать общение.",
    "删除好友": "Удалить из друзей",
    "删除朋友": "Удалить из друзей",
    "删除": "Удалить",
    "取消": "Отмена",
    "完成": "Готово",
    "发送": "Отправить",
    "搜索": "Поиск",
    "搜索会话、联系人与消息": "Поиск чатов, контактов и сообщений",
    "内容与动态": "Контент и активность",
    "社交与互动": "Общение",
    "设置": "Настройки",
    "更多": "Ещё",
    "重试": "Повторить",
    "好": "ОК",
    "好的": "ОК",
    "确定": "ОК",
    "返回": "Назад",
    "关闭": "Закрыть",
    "继续": "Продолжить",
    "正在加载": "Загрузка…",
    "加载中…": "Загрузка…",
    "请稍候…": "Подождите…",
    "网络连接失败": "Нет подключения к сети",
    "连接失败": "Ошибка подключения",
    "保存失败": "Не удалось сохранить",
    "操作失败": "Не удалось выполнить действие",
    "发送失败": "Сообщение не отправлено",
    "上传失败，再试一次": "Не удалось загрузить. Повторите попытку.",
    "说话发送": "Отправить голосом",
    "停顿后自动识别": "Распознавание после паузы",
    "点击继续或停止": "Нажмите, чтобы продолжить или остановить",
    "发送给": "Кому",
    "正在听，请自然说话": "Слушаю. Говорите естественно.",
    "说“发送”确认，或点发送": "Скажите «Отправить» или нажмите кнопку.",
    "正在听你的语音指令…": "Слушаю голосовую команду…",
    "正在读回消息…": "Зачитываю сообщение…",
    "插话": "Перебить",
    "听到的内容": "Распознанный текст",
    "语音确认": "Подтвердить голосом",
    "听到的话会实时显示在这里": "Ваша речь появится здесь в реальном времени.",
    "还没有听到内容": "Пока ничего не распознано",
    "“发送” — 发出消息": "«Отправить» — отправить сообщение",
    "“取消” — 不发送": "«Отмена» — не отправлять",
    "重说": "Повторить",
    "改文字": "Изменить текст",
    "重新说": "Говорите ещё раз",
    "停止聆听": "Остановить прослушивание",
    "点击停止并确认": "Нажмите, чтобы остановить и проверить",
    "听懂了，确认后发送": "Готово. Проверьте и отправьте.",
    "正在准备麦克风…": "Подготовка микрофона…",
    "正在识别…": "Распознавание…",
    "正在准备…": "Подготовка…",
    "停止并确认": "Остановить и проверить",
    "没有听清，请再说一次": "Не удалось расслышать. Повторите.",
    "轻点说话 · 长按语音": "Нажмите, чтобы говорить · Удерживайте для голоса",
    "轻点说话发送": "Нажмите, чтобы сказать и отправить",
    "长按可发送语音消息": "Удерживайте, чтобы отправить голосовое",
    "轻点说话发送，按住切换到语音消息": "Нажмите, чтобы сказать и отправить; удерживайте для голосовых сообщений",
    "没给语音识别权限：设置 → 隐私 → 语音识别 里打开": "Нет доступа к распознаванию речи. Включите его в Настройки → Конфиденциальность → Распознавание речи.",
    "没给麦克风权限：设置 → 隐私 → 麦克风 里打开": "Нет доступа к микрофону. Включите его в Настройки → Конфиденциальность → Микрофон.",
    "麦克风被别的 App 占着，等一下再点一次": "Микрофон занят другим приложением. Повторите позже.",
    "麦克风还没准备好，再点一次话筒": "Микрофон ещё не готов. Нажмите ещё раз.",
    "麦克风打不开，等一下再试": "Не удалось открыть микрофон. Повторите позже.",
    "语音被通话或系统打断，请重新说": "Распознавание прервал звонок или система. Повторите.",
}


def decode_swift(token: str) -> str:
    if len(token) < 2 or token[0] != '"' or token[-1] != '"':
        return token
    body = token[1:-1]
    out: list[str] = []
    index = 0
    escapes = {
        "n": "\n",
        "r": "\r",
        "t": "\t",
        "0": "\0",
        '"': '"',
        "\\": "\\",
        "$": "$",
    }
    while index < len(body):
        char = body[index]
        if char != "\\" or index + 1 >= len(body):
            out.append(char)
            index += 1
            continue
        nxt = body[index + 1]
        if nxt == "u" and index + 2 < len(body) and body[index + 2] == "{":
            end = body.find("}", index + 3)
            if end != -1:
                try:
                    out.append(chr(int(body[index + 3 : end], 16)))
                    index = end + 1
                    continue
                except ValueError:
                    pass
        out.append(escapes.get(nxt, nxt))
        index += 2
    return "".join(out)


def encode_swift(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def load_swift_dict(path: Path) -> dict[str, str]:
    result: dict[str, str] = {}
    if not path.is_file():
        return result
    for line in path.read_text(encoding="utf-8").splitlines():
        match = ENTRY.match(line)
        if not match:
            continue
        result[decode_swift(match.group(1))] = decode_swift(match.group(2))
    return result


def used_keys() -> list[str]:
    keys: set[str] = set()
    for path in sorted(SOURCES.rglob("*.swift")):
        if path.name.startswith("L10n"):
            continue
        text = path.read_text(encoding="utf-8")
        for match in TR_KEY.finditer(text):
            if "\\(" in match.group(1):
                continue
            key = decode_swift('"' + match.group(1) + '"')
            if key.strip():
                keys.add(key)
                if "朋友圈" in key:
                    keys.add(key.replace("朋友圈", "生活圈"))
        for pattern in (HELPER_ZERO_KEY, HELPER_LABELED_KEY, HELPER_BARE_KEY):
            for match in pattern.finditer(text):
                if "\\(" in match.group(1):
                    continue
                key = decode_swift('"' + match.group(1) + '"')
                if key.strip():
                    keys.add(key)
    return sorted(keys)


def static_han_keys() -> set[str]:
    """Collect direct Swift literals that can reach UI without Tr().

    Many legacy screens still pass Chinese literals straight to Text,
    app.show or alert helpers. Translating these as a fallback keeps the
    Japanese locale complete without changing message or server protocols.
    """
    keys: set[str] = set()
    for path in sorted(SOURCES.rglob("*.swift")):
        if path.name.startswith("L10n"):
            continue
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.lstrip().startswith("//"):
                continue
            if path.name != "API.swift" and not UI_LITERAL_HINT.search(line):
                continue
            for match in SWIFT_STRING.finditer(line):
                raw = match.group(1)
                if "\\(" in raw:
                    continue
                key = decode_swift('"' + raw + '"')
                if not HAN.search(key):
                    continue
                keys.add(key)
                if "朋友圈" in key:
                    keys.add(key.replace("朋友圈", "生活圈"))
    return keys


def protect(text: str) -> tuple[str, list[str], str, str]:
    leading = text[: len(text) - len(text.lstrip())]
    trailing = text[len(text.rstrip()) :]
    core = text.strip()
    tokens: list[str] = []

    def replace(match: re.Match[str]) -> str:
        tokens.append(match.group(0))
        return f"ZXQPLACEHOLDER{len(tokens) - 1}END"

    return PLACEHOLDER.sub(replace, core), tokens, leading, trailing


def restore(
    value: str,
    tokens: list[str],
    leading: str,
    trailing: str,
) -> str:
    result = value
    for index, token in enumerate(tokens):
        pattern = re.compile(
            rf"ZXQ\s*PLACEHOLDER\s*{index}\s*END",
            re.IGNORECASE,
        )
        result = pattern.sub(token, result)
    return leading + result.strip() + trailing


def translate(text: str, target: str) -> str:
    source_text, tokens, leading, trailing = protect(text)
    query = urllib.parse.urlencode(
        {
            "client": "gtx",
            "sl": "zh-CN",
            "tl": target,
            "dt": "t",
            "q": source_text,
        }
    )
    request = urllib.request.Request(
        ENDPOINT + "?" + query,
        headers={
            "User-Agent": (
                "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
                "AppleWebKit/605.1.15 Version/18.0 Safari/605.1.15"
            )
        },
    )
    for attempt in range(4):
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                payload = json.loads(response.read().decode("utf-8"))
            result = "".join(
                piece[0] for piece in payload[0] if piece and piece[0]
            )
            restored = restore(result, tokens, leading, trailing)
            return restored if restored.strip() else text
        except Exception:
            if attempt == 3:
                raise
            time.sleep(0.8 * (attempt + 1))
    return text


def translate_chunk_once(
    keys: list[str],
    target: str,
) -> dict[str, str] | None:
    protected: list[tuple[str, list[str], str, str]] = []
    for key in keys:
        protected.append(protect(key))
    source = SEPARATOR.join(item[0] for item in protected)
    query = urllib.parse.urlencode(
        {
            "client": "gtx",
            "sl": "zh-CN",
            "tl": target,
            "dt": "t",
            "q": source,
        }
    )
    request = urllib.request.Request(
        ENDPOINT + "?" + query,
        headers={
            "User-Agent": (
                "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
                "AppleWebKit/605.1.15 Version/18.0 Safari/605.1.15"
            )
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=25) as response:
            payload = json.loads(response.read().decode("utf-8"))
        translated = "".join(
            piece[0] for piece in payload[0] if piece and piece[0]
        )
        parts = re.split(
            r"\s*⟪\s*ZXQ[_\s-]*LOCALIZATION[_\s-]*SEGMENT[_\s-]*7F3A\s*⟫\s*",
            translated,
        )
        if len(parts) != len(keys) or any(not part.strip() for part in parts):
            return None
        return {
            key: restore(
                part,
                protected[index][1],
                protected[index][2],
                protected[index][3],
            )
            for index, (key, part) in enumerate(zip(keys, parts))
        }
    except Exception:
        return None


def translate_chunk(
    keys: list[str],
    target: str,
) -> dict[str, str]:
    if not keys:
        return {}
    direct = translate_chunk_once(keys, target)
    if direct is not None:
        return direct
    if len(keys) == 1:
        return {keys[0]: translate(keys[0], target)}
    midpoint = len(keys) // 2
    result = translate_chunk(keys[:midpoint], target)
    time.sleep(0.08)
    result.update(translate_chunk(keys[midpoint:], target))
    return result


def build_language(
    *,
    target: str,
    curated: dict[str, str],
    existing: dict[str, str],
    keys: list[str],
) -> dict[str, str]:
    pending = [
        key for key in keys
        if key not in curated and key not in existing
    ]
    print(
        f"{target}: translating {len(pending)} missing keys "
        f"(existing={len(existing)}, curated={len(curated)})",
        flush=True,
    )
    result: dict[str, str] = {
        key: curated[key] for key in keys if key in curated
    }
    chunk: list[str] = []
    size = 0
    batch = 0
    for key in pending:
        next_size = len(key) + len(SEPARATOR)
        if chunk and size + next_size > 2600:
            result.update(translate_chunk(chunk, target))
            batch += 1
            if batch % 10 == 0:
                print(
                    f"  {target}: {batch * 40}+ strings queued",
                    flush=True,
                )
            chunk = []
            size = 0
            time.sleep(0.18)
        chunk.append(key)
        size += next_size
    if chunk:
        result.update(translate_chunk(chunk, target))
    for key in pending:
        if not result.get(key, "").strip():
            result[key] = key
    return result


def write_dict(
    path: Path,
    enum_name: str,
    values: dict[str, str],
) -> None:
    sorted_keys = sorted(values)
    chunks = [
        sorted_keys[index : index + 900]
        for index in range(0, len(sorted_keys), 900)
    ] or [[]]
    lines = ["import Foundation", "", f"enum {enum_name} {{"]
    for index, chunk in enumerate(chunks):
        name = "dict" if len(chunks) == 1 else f"chunk{index}"
        if len(chunks) > 1:
            lines.append(f"    private static let {name}: [String: String] = [")
        else:
            lines.append(f"    static let {name}: [String: String] = [")
        for key in chunk:
            lines.append(
                f"        {encode_swift(key)}: {encode_swift(values[key])},"
            )
        lines.append("    ]")
        if len(chunks) > 1:
            lines.append("")
    if len(chunks) > 1:
        merged = "chunk0"
        for index in range(1, len(chunks)):
            merged += (
                f"\n            .merging(chunk{index}, "
                "uniquingKeysWith: { _, value in value })"
            )
        lines.extend(
            [
                "    static let dict: [String: String] = " + merged,
                "}",
                "",
            ]
        )
    else:
        lines.extend(["}", ""])
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    keys = used_keys()
    key_set = set(keys)
    japanese_keys = sorted(set(keys) | static_han_keys())
    japanese_key_set = set(japanese_keys)
    en_existing_gap = {
        key: value
        for key, value in load_swift_dict(SOURCES / "L10nEnglishGap.swift").items()
        if value.strip()
    }
    ru_existing_gap = {
        key: value
        for key, value in load_swift_dict(SOURCES / "L10nRussianGap.swift").items()
        if value.strip()
    }
    ja_existing_gap = {
        key: value
        for key, value in load_swift_dict(SOURCES / "L10nJapaneseGap.swift").items()
        if value.strip()
    }
    english = {
        **load_swift_dict(SOURCES / "L10n.swift"),
        **load_swift_dict(SOURCES / "L10nEnglishSupplement.swift"),
        **en_existing_gap,
    }
    russian = {
        **load_swift_dict(SOURCES / "L10nRussian.swift"),
        **ru_existing_gap,
    }
    japanese = {
        **load_swift_dict(SOURCES / "L10nJapanese.swift"),
        **ja_existing_gap,
    }
    en_gap = {
        key: value
        for key, value in {
            **en_existing_gap,
            **build_language(
                target="en",
                curated=EN_CURATED,
                existing=english,
                keys=keys,
            ),
        }.items()
        if key in key_set
    }
    write_dict(
        SOURCES / "L10nEnglishGap.swift",
        "L10nEnglishGap",
        en_gap,
    )
    print(f"English gap ready ({len(en_gap)})", flush=True)
    ru_gap = {
        key: value
        for key, value in {
            **ru_existing_gap,
            **build_language(
                target="ru",
                curated=RU_CURATED,
                existing=russian,
                keys=keys,
            ),
        }.items()
        if key in key_set
    }
    write_dict(
        SOURCES / "L10nRussianGap.swift",
        "L10nRussianGap",
        ru_gap,
    )
    print(f"Russian gap ready ({len(ru_gap)})", flush=True)
    ja_gap = {
        key: value
        for key, value in {
            **ja_existing_gap,
            **build_language(
                target="ja",
                curated={},
                existing=japanese,
                keys=japanese_keys,
            ),
        }.items()
        if key in japanese_key_set
    }
    write_dict(
        SOURCES / "L10nJapaneseGap.swift",
        "L10nJapaneseGap",
        ja_gap,
    )
    print(f"Japanese gap ready ({len(ja_gap)})", flush=True)
    print(
        f"Built localization gaps: "
        f"keys={len(keys)} JapaneseKeys={len(japanese_keys)} English={len(en_gap)} "
        f"Russian={len(ru_gap)} Japanese={len(ja_gap)}"
    )


if __name__ == "__main__":
    main()
