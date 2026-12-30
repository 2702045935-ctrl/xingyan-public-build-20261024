#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
BOTTOM = (ROOT / "Sources" / "BottomSheetSystem.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment cover design verification failed: " + message)


start = DISCOVER.index("private func coverView(_ extra: CGFloat)")
end = DISCOVER.index("private func dayLabel", start)
cover = DISCOVER[start:end]

require(
    "size: L.coverAvatar" in cover
    and "radius: 8" in cover
    and ".padding(.trailing, 16)" in cover
    and ".offset(y: 21)" in cover
    and ".padding(.bottom, 24)" in cover,
    "cover identity must match the 11/20 lower-right placement",
)
require(
    ".frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)"
    in cover
    and ".frame(width: 88, height: 32)" in cover
    and ".frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)"
    in cover,
    "profile identity and cover edit control must match their 11/20 edges",
)
require(
    ".fill(Color.dyn(0xFFFFFF, 0x000000).opacity(0.62))" in cover
    and "RoundedRectangle(cornerRadius: 6, style: .continuous)" in cover
    and "Color.black.opacity(0.62)" in cover,
    "the signature and edit control must use the 11/20 material",
)
require(
    "let visualHeight = L.coverH + extra" in cover
    and "topOverdraw" not in cover
    and "bottomOverdraw" not in cover
    and "momentProfileFooterHeight" not in cover,
    "cover artwork must restore the 11/20 single-layer height and crop",
)
shelf_start = DISCOVER.index("private var personalAlbumShelf")
shelf_end = DISCOVER.index("private func coverView", shelf_start)
shelf = DISCOVER[shelf_start:shelf_end]
require(
    ".background(C.momentsBg)" in shelf
    and ".overlay(alignment: .top)" not in shelf
    and "stacked edges" in shelf,
    "the cover, personal shelf and feed must share one continuous page "
    "surface without stacked card edges or inverted arcs",
)
require(
    'Text(Tr("生活圈"))' not in cover
    and "Color.black.opacity(0.22)" in cover
    and "Color.black.opacity(0.36)" in cover,
    "the 11/20 cover must not add a duplicate large-title overlay or heavier falloff",
)
require(
    "struct MomentFeedHeaderRoot<Content: View>: View" in NATIVE
    and "content\n        }\n        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)"
        "\n        .ignoresSafeArea(edges: .top)" in NATIVE
    and "UIHostingController(\n            rootView: MomentFeedHeaderRoot(content: header(0))"
        in NATIVE
    and "headerHost.rootView = MomentFeedHeaderRoot(content: header(extra))" in NATIVE
    and "topOverdraw" not in cover
    and "bottomOverdraw" not in cover,
    "the existing single cover view must extend through the top safe area without splicing",
)
require(
    "struct BottomChoiceSheet: View" in BOTTOM
    and "var showsIcons: Bool = true" in BOTTOM
    and "if showsIcons {" in BOTTOM
    and "sheet(item: $coverSheet)" in DISCOVER
    and "private func queueCoverSheet" in DISCOVER
    and "case .crop(let img):" in DISCOVER
    and "BottomChoiceSheet(" in DISCOVER
    and "showsIcons: false" in DISCOVER
    and ".height(BottomChoiceSheet.preferredHeight(itemCount: 4))" in DISCOVER
    and ".presentationDetents([.fraction(0.78), .large])" in DISCOVER
    and "confirmationDialog(Tr(\"更换相册封面\")" not in DISCOVER,
    "cover source selection and crop confirmation must rise from the bottom like WeChat",
)
require(
    "case video" in DISCOVER
    and "case videoCamera" in DISCOVER
    and "MomentPicker(limit: 1)" in DISCOVER
    and "selectCoverVideo(url)" in DISCOVER
    and "skipServerTranscode: true" in DISCOVER
    and "private struct MomentCoverVideoView: View" in DISCOVER
    and "AVPlayer(url: url)" in DISCOVER
    and "player.playImmediately(atRate: 1)" in DISCOVER
    and "forName: .AVPlayerItemDidPlayToEndTime" in DISCOVER
    and "UIApplication.didReceiveMemoryWarningNotification" in DISCOVER
    and "momentCoverVideo" in DISCOVER,
    "Moments covers must support original local video playback before background upload",
)
require(
    "let playsAudio: Bool" in DISCOVER
    and "playsAudio: coverLocked" in DISCOVER
    and "player?.isMuted = !playsAudio" in DISCOVER
    and "if active {\n                player?.playImmediately(atRate: 1)" in DISCOVER,
    "expanded Moments covers must play original audio while thumbnails "
    "remain muted, and collapse must mute immediately",
)
require(
    "MomentCoverPlayerLayerView(\n                    url: resolvedURL,\n                    active: active,\n                    playsAudio: playsAudio\n                )"
    in DISCOVER
    and "coverPoster\n                .opacity(videoReady ? 0 : 1)" in DISCOVER
    and "layerObservation = host.playerLayer.observe(" in DISCOVER
    and "itemObservation = player.currentItem?.observe(" in DISCOVER
    and "layer.isReadyForDisplay" in DISCOVER
    and "player.currentItem?.status == .readyToPlay" in DISCOVER
    and "player.automaticallyWaitsToMinimizeStalling = false" in DISCOVER
    and "FileManager.default.fileExists(atPath: coverVideoOverride)"
    in DISCOVER
    and "if coverVideoOverride == remote {\n"
        "                    clearCoverVideoOverride()\n"
        "                }" in DISCOVER,
    "covered video playback must own one native AVPlayer per visible row, "
    "reveal once the layer has a ready frame, loop through the end "
    "notification, and hand remote playback back to the fresh profile URL",
)
require(
    "private actor MomentCoverVideoCache" in DISCOVER
    and "API.shared.downloadAssetToDisk(" in DISCOVER
    and "API.directUploadBases + API.legacyMediaReadBases" in DISCOVER
    and "LocalStore.localURL(clean)" in DISCOVER
    and "let staged = await stageCoverVideo(url)" in DISCOVER
    and "var uploadURL = staged ?? url" in DISCOVER
    and "resolvedURL = resolved" in DISCOVER
    and "player.playImmediately(atRate: 1)" in DISCOVER
    and "momentCoverPlaybackRevision &+= 1" in DISCOVER
    and DISCOVER.count("(momentCoverPlaybackRevision)") >= 2
    and "let fresh = try? await API.shared.me()" in DISCOVER,
    "cover playback must stage picked media, resolve remote media origins "
    "through the pinned download path, start immediately, and "
    "rebuild playback after refresh or return",
)
require(
    ".interpolation(.high)" in DISCOVER
    and ".antialiased(true)" in DISCOVER
    and "maxSide: 2560" in DISCOVER
    and "maximumSize = CGSize(width: 1440, height: 2200)" in DISCOVER
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)" in DISCOVER,
    "cover photos and videos must use high-quality fill, a full-bleed player "
    "surface, and a stable first frame",
)
require(
    "let depthBlurView = NativeMomentViewportBlurView()" in NATIVE
    and "let depthBlurMask: CAGradientLayer" in NATIVE
    and "func layoutDepthBlur(in table: UITableView, pull: CGFloat)" in NATIVE
    and "let expansion = max(0, headerHeight - baseHeaderHeight)\n                + max(0, pull)"
    in NATIVE
    and "height: 64" in NATIVE
    and "depthBlurView.isHidden = alpha < 0.01" in NATIVE
    and "table.bringSubviewToFront(depthBlurView)" in NATIVE
    and "UIBlurEffect(style: dark" in NATIVE,
    "an expanded cover must blur only the feed beneath its moving boundary",
)
require(
    DISCOVER.count(".highPriorityGesture(\n") >= 1
    and DISCOVER.count("TapGesture().onEnded { coverSheet = .source }") >= 1
    and ".zIndex(4)" in cover,
    "the empty cover picker must win hit testing without changing the 11/20 edit button",
)
require(
    'Text(Tr("把这一刻留作封面"))' in cover
    and "Color.black.opacity(0.58)" not in cover
    and 'XDesign.Radius.sheet' not in cover,
    "an account without a Moments cover must use a soft integrated prompt "
    "instead of a hard dark rounded card",
)
require(
    'Tr("新的一天从第一条动态开始")' in DISCOVER
    and "private final class NativeMomentEmptyFooterView: UIView" in NATIVE
    and "var emptyStateText: String? = nil" in NATIVE
    and "func updateEmptyStateFooter(" in NATIVE
    and "label.textColor = .secondaryLabel" in NATIVE
    and "table.tableFooterView = footer" in NATIVE,
    "a new account with no Moments must receive one quiet native text hint "
    "below the cover rather than an empty feed or a hard card",
)
require(
    "python3 tools/verify-moment-cover-design.py" in WORKFLOW,
    "moment cover design regression must run in the iOS gate",
)

print("moment-cover-design: passed")
