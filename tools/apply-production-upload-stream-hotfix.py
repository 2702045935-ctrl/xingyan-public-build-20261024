#!/usr/bin/env python3
from __future__ import annotations

import argparse
import shutil
from datetime import datetime, timezone
from pathlib import Path


DEFAULT_SERVER = Path("/opt/xingyan-dual-cell/release-r1/server.js")
MARKER = "XINGYAN_UPLOAD_STREAM_HOTFIX_20261129"

OLD_WRITE = """    let size = 0, tooBig = false;
    const ws2 = fs.createWriteStream(outPath);
    await new Promise((resolve) => {
      let ended = false;
      let finished = false;
      let settled = false;
      const done = () => {
        if (settled || !ended || !finished) return;
        settled = true;
        resolve();
      };
      req.on('data', (chunk) => {
        size += chunk.length;
        if (size > RAW_UPLOAD_MAX) {
          tooBig = true;
          ended = true;
          finished = true;
          try { ws2.destroy(); } catch (err) { }
          req.destroy();
          done();
        }
      });
      req.on('end', () => { ended = true; done(); });
      req.on('error', () => { ended = true; finished = true; done(); });
      ws2.on('finish', () => { finished = true; done(); });
      ws2.on('error', () => { ended = true; finished = true; done(); });
      req.pipe(ws2);
    });
"""

NEW_WRITE = """    /* XINGYAN_UPLOAD_STREAM_HOTFIX_20261129: already-compressed chat videos are encrypted while their
       request bytes arrive, so upload completion no longer waits for a second
       whole-file copy/encryption pass. */
    const video = ctype.indexOf('video/') === 0;
    const streamSealedVideo = video && clientSaidCompressed && !probationUpload;
    const stagingPath = streamSealedVideo ? outPath + '.upload.tmp' : outPath;
    const streamIV = streamSealedVideo ? crypto.randomBytes(16) : null;
    const streamCipher = streamIV
      ? crypto.createCipheriv('aes-256-ctr', uploadFileKey(name), streamIV)
      : null;
    let size = 0, tooBig = false;
    const ws2 = fs.createWriteStream(stagingPath);
    await new Promise((resolve, reject) => {
      let done = false;
      const finish = (error) => {
        if (done) return;
        done = true;
        if (error) reject(error);
        else resolve();
      };
      req.on('data', (chunk) => {
        size += chunk.length;
        if (size > RAW_UPLOAD_MAX) {
          tooBig = true;
          try { ws2.destroy(); } catch (err) { }
          try { if (streamCipher) streamCipher.destroy(); } catch (err) { }
          req.destroy();
          finish();
        }
      });
      req.on('error', finish);
      if (streamCipher) streamCipher.on('error', finish);
      ws2.on('error', finish);
      ws2.on('finish', () => finish());
      if (streamCipher) {
        ws2.write(Buffer.concat([UPLOAD_MAGIC, streamIV]));
        req.pipe(streamCipher).pipe(ws2);
      } else {
        req.pipe(ws2);
      }
    });
    if (streamSealedVideo) fs.renameSync(stagingPath, outPath);
"""

OLD_TOO_BIG = (
    "    if (tooBig) { try { fs.unlinkSync(outPath); } catch (err) { } "
    "return fail(res, 413, '文件超过 100MB'); }\n"
    "    if (!size) { try { fs.unlinkSync(outPath); } catch (err) { } "
    "return fail(res, 422, '没有收到文件'); }\n"
)

NEW_TOO_BIG = """    if (tooBig) {
      try { fs.unlinkSync(stagingPath); } catch (err) { }
      try { fs.unlinkSync(outPath); } catch (err) { }
      return fail(res, 413, '文件超过 100MB');
    }
    if (!size) {
      try { fs.unlinkSync(stagingPath); } catch (err) { }
      try { fs.unlinkSync(outPath); } catch (err) { }
      return fail(res, 422, '没有收到文件');
    }
"""

OLD_TRANSCODE = """    const videoTooBig = ctype.indexOf('video/') === 0 && size > 2 * 1024 * 1024 &&
      (!clientCompressed || size > 3 * 1024 * 1024 || videoBitrateOf(outPath) > 1600000);
"""

NEW_TRANSCODE = """    const videoTooBig = video && !clientCompressed && size > 2 * 1024 * 1024;
"""

OLD_SEAL = """    /* 上传目录里的东西一律加密落盘（以前这个口是直接写明文，重启才补加密） */
    try {
      await sealUploadInPlaceStream(name);
    } catch (err) {
      try { fs.unlinkSync(path.join(UPLOAD_DIR, name)); } catch (err2) { }
      return fail(res, 500, '文件保存失败');
    }
"""

NEW_SEAL = """    /* 上传目录里的东西一律加密落盘。压缩视频已在收流阶段完成加密。 */
    if (!streamSealedVideo) {
      try {
        await sealUploadInPlaceStream(name);
      } catch (err) {
        try { fs.unlinkSync(path.join(UPLOAD_DIR, name)); } catch (err2) { }
        return fail(res, 500, '文件保存失败');
      }
    }
"""


def replace_once(text: str, old: str, new: str, label: str) -> str:
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected exactly one match, found {count}")
    return text.replace(old, new, 1)


def patched(text: str) -> bool:
    return MARKER in text and "if (!streamSealedVideo)" in text


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--file", default=str(DEFAULT_SERVER))
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()

    path = Path(args.file)
    original = path.read_text(encoding="utf-8")
    if patched(original):
        print("production upload stream hotfix: already applied")
        return

    updated = replace_once(original, OLD_WRITE, NEW_WRITE, "stream write")
    updated = replace_once(updated, OLD_TOO_BIG, NEW_TOO_BIG, "upload cleanup")
    updated = replace_once(updated, OLD_TRANSCODE, NEW_TRANSCODE, "video transcode gate")
    updated = replace_once(updated, OLD_SEAL, NEW_SEAL, "final seal")

    if not args.apply:
        print("production upload stream hotfix: patch matches")
        return

    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    backup_dir = path.parent.parent / "release-backups" / f"upload-stream-{stamp}"
    backup_dir.mkdir(parents=True, exist_ok=False)
    backup = backup_dir / path.name
    shutil.copy2(path, backup)

    temporary = path.with_suffix(path.suffix + ".upload-stream.tmp")
    temporary.write_text(updated, encoding="utf-8")
    temporary.chmod(path.stat().st_mode)
    temporary.replace(path)
    print(f"production upload stream hotfix: applied; backup={backup}")


if __name__ == "__main__":
    main()
