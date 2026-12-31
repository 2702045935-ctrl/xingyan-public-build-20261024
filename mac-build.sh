set -e
cd "$(dirname "$0")"

APP="Payload/CHRISChat.app"
DIST="dist"
mkdir -p "$DIST"

echo "=== 0) 选 Xcode ==="
if ! xcodebuild -version >/dev/null 2>&1; then
  echo "Xcode 还没设成命令行默认，切一下（可能要输一次 Mac 开机密码）："
  sudo xcode-select -s /Applications/Xcode.app 2>/dev/null || true
fi
xcodebuild -version || true
if ! SDK="$(xcrun --sdk iphoneos --show-sdk-path 2>/dev/null)" || [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
  echo
  echo "❌ 这台 Mac 上找不到 iOS SDK —— 说明还没装 Xcode。"
  echo "   去 App Store 搜 Xcode 装上（约 10GB），装完再跑一次这个脚本。"
  exit 1
fi
echo "SDK = $SDK"

echo "=== 1) WebRTC（通话用，第一次要下 ~90MB）==="
if [ ! -d WebRTCKit/WebRTC.xcframework ]; then
  rm -rf WebRTCKit && mkdir -p WebRTCKit
  if ! curl -L --fail --retry 2 --connect-timeout 15 --max-time 240 -o /tmp/webrtc.zip \
      https://aa.x8iu.com/webrtc/WebRTC-M153.xcframework.zip; then
    curl -L --fail --retry 5 --connect-timeout 15 --max-time 900 -o /tmp/webrtc.zip \
      https://github.com/stasel/WebRTC/releases/download/153.0.0/WebRTC-M153.xcframework.zip
  fi
  unzip -q /tmp/webrtc.zip -d WebRTCKit
fi
ls WebRTCKit/WebRTC.xcframework/ios-arm64/WebRTC.framework >/dev/null

echo "=== 2) 版本号 / 时间（写进 Info.plist，关于页会显示）==="
PREV="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' Info.plist 2>/dev/null || echo 0)"
if [ -n "$1" ]; then BUILDNO="$1"; else BUILDNO=$((PREV + 1)); fi
BUILDDATE="$(TZ=Asia/Shanghai date '+%m-%d %H:%M')"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILDNO" Info.plist || true
/usr/libexec/PlistBuddy -c "Add :BuildDate string $BUILDDATE" Info.plist \
  || /usr/libexec/PlistBuddy -c "Set :BuildDate $BUILDDATE" Info.plist || true
echo "版本 $BUILDNO · $BUILDDATE"

echo "=== 3) 拼 App 目录 ==="
rm -rf Payload && mkdir -p "$APP/Frameworks"
cp Info.plist "$APP/Info.plist"
cp AppIcon60x60@2x.png AppIcon60x60@3x.png "$APP/" 2>/dev/null || true
[ -f moments-cover.jpg ] && cp moments-cover.jpg "$APP/"
[ -d levelicons ] && cp levelicons/*.png "$APP/" 2>/dev/null || true

rm -rf Assets.xcassets
mkdir -p Assets.xcassets/LaunchBg.colorset
mkdir -p Assets.xcassets/LaunchLogo.imageset
cat > Assets.xcassets/Contents.json <<'JSON'
{ "info": { "version": 1, "author": "xcode" } }
JSON
cat > Assets.xcassets/LaunchBg.colorset/Contents.json <<'JSON'
{
  "colors": [
    {
      "idiom": "universal",
      "color": {
        "color-space": "srgb",
        "components": { "red": "0.000", "green": "0.000", "blue": "0.000", "alpha": "1.000" }
      }
    }
  ],
  "info": { "version": 1, "author": "xcode" }
}
JSON
cp LaunchLogo.png Assets.xcassets/LaunchLogo.imageset/LaunchLogo.png
cp LaunchLogo@2x.png Assets.xcassets/LaunchLogo.imageset/LaunchLogo@2x.png
cp LaunchLogo@3x.png Assets.xcassets/LaunchLogo.imageset/LaunchLogo@3x.png
cat > Assets.xcassets/LaunchLogo.imageset/Contents.json <<'JSON'
{
  "images": [
    { "filename": "LaunchLogo.png", "idiom": "universal", "scale": "1x" },
    { "filename": "LaunchLogo@2x.png", "idiom": "universal", "scale": "2x" },
    { "filename": "LaunchLogo@3x.png", "idiom": "universal", "scale": "3x" }
  ],
  "info": { "version": 1, "author": "xcode" }
}
JSON
bash tools/prepare-liquid-icon.sh .
xcrun actool AppIcon.icon Assets.xcassets --compile "$APP" --platform iphoneos \
  --target-device iphone --minimum-deployment-target 16.0 \
  --app-icon AppIcon --include-all-app-icons \
  --notices --warnings --errors \
  --enable-on-demand-resources NO --development-region en \
  --output-partial-info-plist /tmp/XingyanAppIconInfo.plist \
  --output-format human-readable-text
test -f "$APP/Assets.car"

if [ -f Sources/VoiceOrb.metal ]; then
  if xcrun -sdk iphoneos metal -c Sources/VoiceOrb.metal -o /tmp/VoiceOrb.air 2>/dev/null; then
    xcrun -sdk iphoneos metallib /tmp/VoiceOrb.air -o "$APP/default.metallib" 2>/dev/null || true
  fi
fi
if [ ! -f "$APP/default.metallib" ]; then
  echo "（这台 Xcode 没装 Metal Toolchain，取现成的 default.metallib）"
  curl -fsSL --max-time 60 -o "$APP/default.metallib" https://aa.x8iu.com/mac/default.metallib || true
fi
ls -lh "$APP/default.metallib" 2>/dev/null || echo "（没有 metallib，语音球会退回低配画法，不影响出包）"

cp -R WebRTCKit/WebRTC.xcframework/ios-arm64/WebRTC.framework "$APP/Frameworks/WebRTC.framework"

echo "=== 4) 编译原生 App（十几分钟，第一次最慢）==="
mkdir -p /tmp/XingyanMallCore
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -emit-module \
  -emit-library -static \
  -module-name XingyanMallCore \
  -emit-module-path /tmp/XingyanMallCore/XingyanMallCore.swiftmodule \
  -o /tmp/XingyanMallCore/libXingyanMallCore.a \
  Modules/MallModule/MallModule.swift
mkdir -p /tmp/XingyanModules
for module_spec in \
  "XingyanPerformanceCore:Modules/PerformanceModule/PerformanceModule.swift" \
  "XingyanMusicLyricsCore:Modules/MusicLyricsModule/MusicLyricsModule.swift" \
  "XingyanNearbyCore:Modules/NearbyModule/NearbyModule.swift"
do
  module_name="${module_spec%%:*}"
  module_source="${module_spec#*:}"
  xcrun --sdk iphoneos swiftc \
    -sdk "$SDK" \
    -target arm64-apple-ios16.0 \
    -swift-version 5 \
    -parse-as-library \
    -O \
    -emit-module \
    -emit-library -static \
    -module-name "$module_name" \
    -emit-module-path "/tmp/XingyanModules/$module_name.swiftmodule" \
    -o "/tmp/XingyanModules/lib$module_name.a" \
    "$module_source"
done
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -emit-module \
  -emit-library -static \
  -module-name XingyanStreamingCore \
  -emit-module-path /tmp/XingyanModules/XingyanStreamingCore.swiftmodule \
  -o /tmp/XingyanModules/libXingyanStreamingCore.a \
  Modules/StreamingCore/*.swift \
  -framework Foundation -framework AVFoundation
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -emit-module \
  -emit-library -static \
  -module-name XingyanMusicFeature \
  -emit-module-path /tmp/XingyanModules/XingyanMusicFeature.swiftmodule \
  -o /tmp/XingyanModules/libXingyanMusicFeature.a \
  -I /tmp/XingyanModules \
  Modules/MusicFeature/*.swift \
  -lXingyanMusicLyricsCore \
  -lXingyanStreamingCore \
  -framework SwiftUI -framework UIKit -framework Foundation \
  -framework AVFoundation -framework MediaPlayer -framework PhotosUI \
  -framework Speech -framework CoreImage
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -emit-module \
  -emit-library -static \
  -module-name XingyanVideoFeature \
  -emit-module-path /tmp/XingyanModules/XingyanVideoFeature.swiftmodule \
  -o /tmp/XingyanModules/libXingyanVideoFeature.a \
  -I /tmp/XingyanModules \
  -L /tmp/XingyanModules \
  Modules/VideoFeature/*.swift \
  -lXingyanStreamingCore \
  -framework SwiftUI -framework UIKit -framework Foundation \
  -framework AVFoundation -framework AVKit -framework Network \
  -framework PhotosUI -framework CoreGraphics
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -emit-module \
  -emit-library -static \
  -module-name XingyanMiniAppFeature \
  -emit-module-path /tmp/XingyanModules/XingyanMiniAppFeature.swiftmodule \
  -o /tmp/XingyanModules/libXingyanMiniAppFeature.a \
  Modules/MiniAppFeature/*.swift \
  -framework SwiftUI -framework UIKit -framework Foundation -framework WebKit \
  -framework CryptoKit -framework JavaScriptCore
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -emit-module \
  -emit-library -static \
  -module-name XingyanAssistantFeature \
  -emit-module-path /tmp/XingyanModules/XingyanAssistantFeature.swiftmodule \
  -o /tmp/XingyanModules/libXingyanAssistantFeature.a \
  Modules/XingyanAssistantFeature/*.swift \
  -framework SwiftUI -framework UIKit -framework Foundation \
  -framework PhotosUI -framework UniformTypeIdentifiers \
  -framework PDFKit -framework Vision -framework Speech \
  -framework AVFoundation
xcrun --sdk iphoneos swiftc \
  -sdk "$SDK" \
  -target arm64-apple-ios16.0 \
  -swift-version 5 \
  -parse-as-library \
  -O \
  -whole-module-optimization \
  -F "$SDK/System/Library/Frameworks" \
  -F WebRTCKit/WebRTC.xcframework/ios-arm64 \
  -I /tmp/XingyanMallCore -I /tmp/XingyanModules \
  -L /tmp/XingyanMallCore -L /tmp/XingyanModules \
  -o "$APP/CHRIS" \
  Sources/*.swift \
  -lXingyanMallCore \
  -lXingyanPerformanceCore \
  -lXingyanMusicLyricsCore \
  -lXingyanMusicFeature \
  -lXingyanStreamingCore \
  -lXingyanVideoFeature \
  -lXingyanMiniAppFeature \
  -lXingyanAssistantFeature \
  -lXingyanNearbyCore \
  -framework SwiftUI -framework UIKit -framework Foundation \
  -framework LocalAuthentication -framework AVFoundation \
  -framework AuthenticationServices \
  -framework WebRTC \
  -framework AudioToolbox -framework CoreTelephony -framework CoreMedia \
  -framework MediaPlayer -framework MessageUI -framework CarPlay \
  -framework PhotosUI -framework UniformTypeIdentifiers -framework Speech \
  -framework AVKit -framework Network -framework PDFKit -framework Vision \
  -framework LinkPresentation \
  -framework CoreVideo -framework VideoToolbox -framework MetalKit -framework Metal \
  -framework Accelerate -framework SystemConfiguration -framework ReplayKit \
  -framework CoreGraphics -framework QuartzCore -framework OpenGLES \
  -framework Security -framework CryptoKit -framework JavaScriptCore \
  -Xlinker -dead_strip \
  -lz -lsqlite3 -lc++ \
  -Xlinker -rpath -Xlinker @executable_path/Frameworks 2>&1 | tee /tmp/mac-build.log

if grep -q "error:" /tmp/mac-build.log; then
  echo "==== 编译错误 ===="
  grep -E "error:" /tmp/mac-build.log | head -40
  exit 1
fi

echo "=== 5) 瘦身 + 打包 ==="
for NAME in WebRTC; do
  rm -rf "$APP/Frameworks/$NAME.framework/Headers" \
         "$APP/Frameworks/$NAME.framework/Modules" \
         "$APP/Frameworks/$NAME.framework/PrivateHeaders"
  [ -f "$APP/Frameworks/$NAME.framework/$NAME" ] && strip -x -S "$APP/Frameworks/$NAME.framework/$NAME" || true
done
strip -x -S "$APP/CHRIS" || true

OUT="$DIST/星言-unsigned.ipa"
rm -f "$OUT"
zip -qry "$OUT" Payload
ls -lh "$OUT"
echo "SHA256: $(shasum -a 256 "$OUT" | awk '{print $1}')"
echo
echo "本地这一份：$(pwd)/$OUT（未签名，用爱思助手自己签）"

UPLOAD_KEY="xy-mac-4f12cded"
if [ -n "$UPLOAD_KEY" ] && [ -f "$OUT" ]; then
  echo "=== 6) 回传到服务器（aa.x8iu.com）… ==="
  curl -sS --max-time 600 -X POST --data-binary "@$OUT" \
    -H "Content-Type: application/octet-stream" \
    "https://aa.x8iu.com/api/mac-build/$UPLOAD_KEY" || true
  echo
  echo "（上面那行 JSON 里 ok:true 就说明服务器收到了）"
fi
