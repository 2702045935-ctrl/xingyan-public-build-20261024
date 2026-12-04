# WeChat Full-Parity Master Gate

This document defines what "fully aligned" means for Xingyan. A surface is not
complete because it looks similar or because a static assertion passes.

## Completion Rules

A workstream is complete only when all four evidence levels pass:

1. **Structure**: source and interaction contract are covered by automated
   checks.
2. **Runtime**: server/client integration and error paths pass.
3. **Device**: same iPhone, same network, same data, direct A/B against WeChat.
4. **Production**: real provider, canary, rollback and operator drill pass.

The current repository can satisfy structure and runtime locally. Device and
production evidence require a connected phone and production maintenance
access.

## Required Workstreams

| Workstream | Structure/runtime | Device A/B | Production |
|---|---|---|---|
| Conversation list | covered by automated gates | pending | pending canary |
| Chat detail, composer, media and cards | covered by automated gates | pending | pending canary |
| Group chat and group management | covered by automated gates | pending | pending canary |
| Contacts and new friends | covered by automated gates | pending | pending canary |
| Moments and composer | covered by automated gates | pending | pending canary |
| Discover/World, QR, scan and search | covered by automated gates | pending | pending canary |
| Me, settings, privacy and security | covered by automated gates | pending | pending canary |
| Payments, transfers and red packets | automated reliability gates | pending | provider and canary pending |
| Calls and media quality | isolated integration gates | two-device A/B pending | TURN/operator drill pending |
| Files, camera, photo/video viewers | automated gates | pending | pending canary |
| Browser, music, games and mini-apps | automated gates | pending | runtime/canary pending |
| Notifications and APNs | isolated push gate | pending | Apple production credentials pending |
| Accessibility, localization and device matrix | partial automated coverage | pending | phone matrix pending |
| Platform failover and capacity | platform baseline passed | not applicable | production traffic failover pending |

## Current Platform Evidence

The platform baseline release gate is available at:

`diagnostics/platform-baseline-release-gate-20261204.json`

It records:

- `platformBaselineReady: true`
- `readyForControlledProductionCanary: true`
- `productionTrafficFailoverExecuted: false`
- `wechatProductParity: false`

## Immediate Blocker

No iPhone is currently visible to `pymobiledevice3`. Device A/B cannot be
claimed until a phone is connected and the reference/app screens are captured
under identical conditions.

## Required Device Protocol

For every workstream:

1. connect through `pymobiledevice3`, never i4Tools phone mirror;
2. record device model, iOS build, display scale and appearance;
3. use the same network and synthetic data;
4. capture WeChat state first, then Xingyan state;
5. verify layout anchors, typography hierarchy, hit targets, motion, dark/light,
   keyboard, accessibility labels and performance;
6. preserve screenshots and measurements in `diagnostics/`.

Until all workstreams have levels 1-4, the product must not be labeled
"fully aligned with WeChat".
