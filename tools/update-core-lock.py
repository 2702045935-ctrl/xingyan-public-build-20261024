#!/usr/bin/env python3
import hashlib
import json
from pathlib import Path
import sys


ROOT = Path(__file__).resolve().parents[1]
LOCK = ROOT / "core.lock.json"


def main() -> None:
    if sys.argv[1:] == ["--check"]:
        data = json.loads(LOCK.read_text(encoding="utf-8"))
        changed = []
        for item in data["files"]:
            content = (ROOT / item["path"]).read_bytes()
            content = content.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
            if (
                len(content) != item["size"]
                or hashlib.sha256(content).hexdigest() != item["sha256"]
            ):
                changed.append(item["path"])
        if changed:
            raise SystemExit("core lock changed: " + ", ".join(changed))
        print("core lock: passed")
        return

    requested = set(sys.argv[1:])
    if not requested:
        raise SystemExit("usage: update-core-lock.py <repo-relative-path> [...]")

    data = json.loads(LOCK.read_text(encoding="utf-8"))
    found = set()
    for item in data["files"]:
        path = item["path"]
        if path not in requested:
            continue
        content = (ROOT / path).read_bytes()
        content = content.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
        item["size"] = len(content)
        item["sha256"] = hashlib.sha256(content).hexdigest()
        found.add(path)

    missing = sorted(requested - found)
    if missing:
        raise SystemExit("paths not present in core.lock.json: " + ", ".join(missing))

    LOCK.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print("updated:", ", ".join(sorted(found)))


if __name__ == "__main__":
    main()
