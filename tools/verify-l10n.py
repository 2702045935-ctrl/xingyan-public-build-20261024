from __future__ import annotations

import importlib.util
import json
import re
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "Sources"
ENTRY = re.compile(
    r'^\s*("(?:\\.|[^"\\])*")\s*:\s*("(?:\\.|[^"\\])*")\s*,?\s*$'
)
PLACEHOLDER = re.compile(
    r"%(?:\d+\$)?(?:@|(?:ll|l|h)?[diu]|(?:\.\d+)?f|s)"
)


def load_builder():
    path = ROOT / "tools" / "build-l10n-gaps.py"
    spec = importlib.util.spec_from_file_location("build_l10n_gaps", path)
    if spec is None or spec.loader is None:
        raise SystemExit(f"Unable to load {path}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def load_module_builder():
    path = ROOT / "tools" / "build-module-ja-l10n.py"
    spec = importlib.util.spec_from_file_location("build_module_ja_l10n", path)
    if spec is None or spec.loader is None:
        raise SystemExit(f"Unable to load {path}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def parse(path: Path, *, allow_empty: bool = False) -> list[tuple[str, str]]:
    if not path.is_file():
        raise SystemExit(f"Missing localization source: {path}")
    rows: list[tuple[str, str]] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        match = ENTRY.match(line)
        if match:
            rows.append((json.loads(match.group(1)), json.loads(match.group(2))))
    duplicates = [
        key for key, count in Counter(key for key, _ in rows).items()
        if count > 1
    ]
    if duplicates:
        raise SystemExit(f"{path}: duplicate keys: {duplicates[:20]}")
    empty = [key for key, value in rows if not value.strip()]
    if empty and not allow_empty:
        raise SystemExit(f"{path}: empty values: {empty[:20]}")
    return rows


def merge(*dicts: dict[str, str]) -> dict[str, str]:
    result: dict[str, str] = {}
    for item in dicts:
        result.update(item)
    return result


def placeholders(text: str) -> set[str]:
    return set(PLACEHOLDER.findall(text))


def check_placeholders(
    label: str,
    entries: dict[str, str],
    failures: list[str],
) -> None:
    for key, value in entries.items():
        source_tokens = placeholders(key)
        value_tokens = placeholders(value)
        if not source_tokens.issubset(value_tokens):
            failures.append(
                f"{label}: {key!r} lost placeholders "
                f"{sorted(source_tokens - value_tokens)} -> {value!r}"
            )


def main() -> None:
    builder = load_builder()
    module_builder = load_module_builder()
    en_base = dict(parse(SOURCES / "L10n.swift", allow_empty=True))
    en_supplement = dict(parse(SOURCES / "L10nEnglishSupplement.swift"))
    en_gap = dict(parse(SOURCES / "L10nEnglishGap.swift"))
    ru_base = dict(parse(SOURCES / "L10nRussian.swift"))
    ru_gap = dict(parse(SOURCES / "L10nRussianGap.swift"))
    ja_base = dict(parse(SOURCES / "L10nJapanese.swift"))
    ja_gap = dict(parse(SOURCES / "L10nJapaneseGap.swift"))

    english = merge(en_base, en_supplement, en_gap)
    russian = merge(ru_base, ru_gap)
    japanese = merge(ja_gap, ja_base)

    expected = {
        "备忘录": "Notes",
        "新建备忘录": "New note",
        "编辑备忘录": "Edit note",
        "小星": "Xiaoxing",
        "小星智能助手": "Xiaoxing Assistant",
        "听音乐": "Listen to Music",
    }
    mismatched = {
        key: english.get(key)
        for key, value in expected.items()
        if english.get(key) != value
    }
    if mismatched:
        raise SystemExit(f"Unexpected English labels: {mismatched}")

    used = set(builder.used_keys())
    japanese_required = sorted(used | builder.static_han_keys())

    en_missing = sorted(used - set(english))
    ru_missing = sorted(used - set(russian))
    ja_missing = sorted(set(japanese_required) - set(japanese))
    if en_missing:
        raise SystemExit(
            f"Missing English entries ({len(en_missing)}): {en_missing[:20]}"
        )
    if ru_missing:
        raise SystemExit(
            f"Missing Russian entries ({len(ru_missing)}): {ru_missing[:20]}"
        )
    if ja_missing:
        raise SystemExit(
            f"Missing Japanese entries ({len(ja_missing)}): {ja_missing[:20]}"
        )

    failures: list[str] = []
    check_placeholders("EnglishGap", en_gap, failures)
    check_placeholders("RussianGap", ru_gap, failures)
    check_placeholders("JapaneseBase", ja_base, failures)
    check_placeholders("JapaneseGap", ja_gap, failures)
    if failures:
        print("\n".join(failures[:30]))
        raise SystemExit(f"Localization placeholder errors: {len(failures)}")

    module_counts: list[str] = []
    for directory, _, output in module_builder.MODULES:
        entries = dict(parse(ROOT / output))
        required = set(module_builder.module_keys(ROOT / directory))
        missing = sorted(required - set(entries))
        if missing:
            raise SystemExit(
                f"Missing {output} entries ({len(missing)}): {missing[:20]}"
            )
        check_placeholders(output.name, entries, failures)
        module_counts.append(f"{directory.name}={len(entries)}")
    if failures:
        print("\n".join(failures[:30]))
        raise SystemExit(f"Module localization placeholder errors: {len(failures)}")

    print(
        "L10n OK: "
        f"English={len(english)}, Russian={len(russian)}, "
        f"Japanese={len(japanese)}, used={len(used)}, "
        f"japanese_required={len(japanese_required)}, "
        + ", ".join(module_counts)
    )


if __name__ == "__main__":
    main()
