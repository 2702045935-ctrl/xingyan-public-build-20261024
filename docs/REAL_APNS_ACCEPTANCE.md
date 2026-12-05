# Real APNs Acceptance

Real-device APNs requires four items that are not stored in the repository:

1. Apple Developer Team ID.
2. APNs Auth Key ID.
3. APNs Auth Key `.p8` private key.
4. The target app's current production or sandbox device token.

Create a local file named `apns-real-device.json` (ignored by git):

```json
{
  "teamId": "SE4UL3VJW5",
  "keyId": "REPLACE_ME",
  "keyFile": "C:/secure/AuthKey_REPLACE_ME.p8",
  "bundleId": "com.chris.chatnative",
  "deviceToken": "REPLACE_WITH_64_HEX_TOKEN",
  "environment": "production",
  "title": "星言真机推送",
  "body": "如果你看到这条通知，APNs 真机链路已通过"
}
```

Validate without sending:

```bash
node server/tools/apns-real-device-test.js --dry-run
```

Send a real notification:

```bash
node server/tools/apns-real-device-test.js
```

HTTP `200` means APNs accepted the request for delivery. It does not prove that
the user enabled notifications or that the device displayed the banner; those
must be confirmed on the connected iPhone.

## Current readiness (2026-12-05)

- The iPhone is connected over USB and has production push entitlement.
- Team ID is `SE4UL3VJW5`.
- Both APNs production and sandbox endpoints are reachable over TCP 443.
- Build `2612051535` now writes `XingyanPushEnvironment=production`.
- Server contains 24 historical sandbox tokens but no production token yet.
- APNs is disabled and no Auth Key ID or `.p8` private key exists on the
  development machine or deployment hosts.
