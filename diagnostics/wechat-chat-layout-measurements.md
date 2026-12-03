# WeChat chat layout measurements

Measured from a USB screenshot on the connected iPhone 18,4 at 3x scale.

- Screenshot pixels: `1260 × 2736`
- Logical viewport: `420 × 912 pt`
- Chat page side inset: `16 pt`
- Incoming avatar column: `16 pt + 40 pt avatar + 9 pt gap`
- Incoming bubble body starts at: about `65 pt`
- Incoming text starts at: about `78 pt`
- Maximum incoming bubble body width: about `282 pt`
- One-line text bubble height: about `41 pt`
- Text horizontal padding: about `13 pt`
- Text vertical breathing: about `11–13 pt`
- Bubble corner radius: about `8 pt`
- Consecutive bubble gap: about `17 pt`
- Default wallpaper time label: plain text, no capsule frame
- Content top to time label: about `26 pt`
- Time text line height: about `13 pt`
- Time label to first bubble: about `20 pt`
- Last bubble to composer region: about `20 pt`

Derived implementation rules:

- Use one outer chat inset of `16 pt`.
- Use `9 pt` between avatar and bubble.
- Use `17 pt` between consecutive messages.
- Use `18 pt` when the sender changes.
- Use `20 pt` around system rows.
- Use `13 pt` horizontal and `11 pt` vertical text padding.
- Use an `8 pt` text-bubble corner radius.
- Keep page breathing continuous instead of adding individual row paddings.

The private screenshots used for measurement are not committed to the source tree.
