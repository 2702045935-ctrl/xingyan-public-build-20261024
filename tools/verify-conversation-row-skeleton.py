#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("conversation row skeleton failed: " + message)


require(
    "private enum ChatListVisual" in CHATS
    and "static var rowLeading: CGFloat { NativeChatRowMetrics.rowLeading }" in CHATS
    and "static var trailing: CGFloat { NativeChatRowMetrics.rowTrailing }" in CHATS
    and "static var avatarSize: CGFloat { NativeChatRowMetrics.avatarSize }" in CHATS
    and "static var avatarGap: CGFloat { NativeChatRowMetrics.avatarGap }" in CHATS
    and "static var dividerLeading: CGFloat { NativeChatRowMetrics.dividerLeading }" in CHATS
    and "static var minimumTimeWidth: CGFloat { NativeChatRowMetrics.timeRailWidth }" in CHATS,
    "SwiftUI and native built-in rows must consume one shared horizontal skeleton",
)
require(
    "NativeChatRowMetrics.swiftFont(" in CHATS
    and "static var previewFontSize: CGFloat { NativeChatRowMetrics.previewFontSize }" in CHATS
    and "static let previewFontSize: CGFloat = 15" in NATIVE
    and "previewLabel.numberOfLines = 1" in NATIVE,
    "all built-in conversation previews must restore the previous 15pt "
    "single-line token",
)
require(
    "private let rowLeading = NativeChatRowMetrics.rowLeading" in NATIVE
    and "private let rowTrailing = NativeChatRowMetrics.rowTrailing" in NATIVE
    and "private let avatarSize = NativeChatRowMetrics.avatarSize" in NATIVE
    and "private let avatarGap = NativeChatRowMetrics.avatarGap" in NATIVE
    and "private let dividerLeading = NativeChatRowMetrics.dividerLeading" in NATIVE
    and "static let rowLeading: CGFloat = 28" in NATIVE
    and "static let avatarSize: CGFloat = 50" in NATIVE
    and "static let avatarGap: CGFloat = 12" in NATIVE,
    "native conversation rows must consume the restored previous skeleton",
)
require(
    "tileContainer.layer.borderWidth = 0" in NATIVE
    and "layer.shadowOpacity = 0" in NATIVE
    and "private final class NativeGroupSphereOverlayView: UIView" in NATIVE
    and "sphereOverlay.isHidden = true" in NATIVE
    and "sphereOverlay.isHidden = false" not in NATIVE
    and "tileContainer.layer.allowsEdgeAntialiasing = true" in NATIVE
    and "$0.layer.allowsEdgeAntialiasing = true" in NATIVE
    and "$0.layer.minificationFilter = .trilinear" in NATIVE
    and "$0.layer.magnificationFilter = .trilinear" in NATIVE
    and "private let placeholderSurface = CAGradientLayer()" in NATIVE
    and "placeholderSurface.colors = dark" in NATIVE
    and "placeholderSurface.isHidden = showsMosaic" in NATIVE
    and "tileContainer.backgroundColor = .clear" in NATIVE
    and "private func applyPhotoFinish(" in NATIVE
    and "imageView.layer.borderWidth = 0.4" in NATIVE
    and "imageView.layer.borderWidth = 0.32" in NATIVE
    and "imageView.layer.borderWidth = 0.8" in NATIVE
    and "private let monogramLabel = UILabel()" in NATIVE
    and "monogramLabel.textAlignment = .center" in NATIVE
    and "monogramLabel.adjustsFontSizeToFitWidth = true" in NATIVE
    and "baseFont.fontDescriptor.withDesign(.rounded)" in NATIVE
    and "private func placeholderColor(_ dark: Bool)" in NATIVE
    and "let placeholder = placeholderColor(dark)" in NATIVE
    and "let placeholderInk = dark" in NATIVE
    and 'monogramLabel.text = group ? "" : monogramText(name)' in NATIVE
    and "private func monogramText(" in NATIVE
    and "fallbackIcon.isHidden = hasImage" in NATIVE
    and "|| hasMonogram" in NATIVE
    and "|| (isGroupAvatar && hasPlannedPhoto)" in NATIVE
    and "hasPlannedPhoto" in NATIVE
    and "monogramLabel.isHidden = hasImage || !hasMonogram" in NATIVE
    and "name: configuration.title" in NATIVE
    and "layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath" not in NATIVE,
    "conversation avatars must keep clean circular iMessage photographs "
    "with transparent antialiased edges, trilinear sampling and only a "
    "sub-pixel optical rim; missing photos use a quiet neutral tonal surface "
    "and rounded monogram or group glyph without gloss or contact shadow",
)

print("conversation-row-skeleton: passed")
