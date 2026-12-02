# 表情资源按需加载

为避免 IPA 把完整表情仓库全部打包，客户端只内置一份完整的版本化目录：

- `emoji/packs-v2.json`
- `emoji/covers/*.png` 五张分类封面

该目录同时包含 5 个新表情包和 22 个保留的旧表情包，运行时不再拼接多套
线上目录。内置资源约 0.5MB。完整表情包仍保存在 `server/public/emoji/`，
用户浏览或使用某个表情时按需下载。

`emoji/packs.json` 只供旧客户端使用，新客户端不会读取它。修改新目录后运行：

```bash
python3 tools/build-sticker-catalog-v2.py
python3 tools/build-sticker-catalog-v2.py --check
```

下载器会逐个验证资源是可解码图片且非空，全部成功后才把表情包加入“我的
表情”；失败不会安装半套目录，也不会留下空白分类。

## 本地缓存

网络素材保存在系统 `Caches/StickerAssets`，不参与 iCloud 备份：

- 内存缓存保证当前会话滚动性能。
- 磁盘缓存保证第二次打开不再请求网络。
- 缓存超过 200MB 时自动淘汰最旧文件，直到约 160MB。
- 本地文件 URL 不重复写入磁盘缓存。

## 结果

旧版完整打包表情资源约增加 126MB。改为按需加载后，预计 IPA 从约 155MB
回到约 22MB。

首次打开新表情包需要网络；下载完成后保持离线可用。GIF 仍使用原生
`UIImageView` 动画，并统一渲染到 128×128 透明方形画布。
