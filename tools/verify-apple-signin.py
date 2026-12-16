#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APPLE = (ROOT / "Sources" / "AppleSignIn.swift").read_text(encoding="utf-8")
LOGIN = (ROOT / "Sources" / "HarmonyLoginView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
REGISTRATION = (
    ROOT / "server" / "lib" / "registration-authority-worker.js"
).read_text(encoding="utf-8")
ENTITLEMENTS = (ROOT / "CHRISChat.entitlements").read_text(encoding="utf-8")
BUILD = (ROOT / "mac-build.sh").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Apple Sign in verification failed: " + message)


require(
    "ASAuthorizationAppleIDProvider" in APPLE
    and "request.nonce = Self.sha256(rawNonce)" in APPLE
    and "private var authorizationController: ASAuthorizationController?"
    in APPLE
    and "authorizationController = controller" in APPLE
    and "authorizationController = nil" in APPLE
    and "credential.identityToken" in APPLE
    and "loginWithApple(" in APPLE
    and "startAppleLogin()" in LOGIN,
    "the client must use native AuthenticationServices with a hashed nonce",
)
require(
    "private static func authorizationError(_ error: Error) -> Error" in APPLE
    and "Sign in with Apple capability" in APPLE
    and "activationState == .foregroundActive" in APPLE
    and "windows.first(where: \\.isKeyWindow)" in APPLE,
    "Apple authorization must stay retained through the system sheet, "
    "anchor to the active foreground window and explain missing capability",
)
require(
    '"/api/auth/apple"' in API
    and '"identityToken": identityToken' in API
    and '"rawNonce": rawNonce' in API,
    "the client must send identityToken and raw nonce to the backend",
)
require(
    "APPLE_ISSUER + '/auth/keys'" in SERVER
    and "crypto.createPublicKey" in SERVER
    and "payload.iss !== APPLE_ISSUER" in SERVER
    and "audiences.includes(APPLE_BUNDLE_ID)" in SERVER
    and "payload.nonce !== nonceHex" in SERVER
    and "const PUBLIC_API = ['auth', " in SERVER
    and "row.appleSub === apple.sub" in SERVER
    and "user.appleSub = apple.sub" in SERVER
    and "appleSub: apple.sub" in SERVER
    and "user.appleSub = appleSub" in REGISTRATION
    and "user.authProvider = 'apple'" in REGISTRATION,
    "the server must verify Apple JWKS, issuer, audience, nonce and durable "
    "Apple sub binding across registrations",
)
require(
    "com.apple.developer.applesignin" in ENTITLEMENTS
    and "-framework AuthenticationServices" in BUILD
    and "-framework AuthenticationServices" in WORKFLOW,
    "the iOS build must link AuthenticationServices and ship the Apple entitlement",
)

print("apple-signin: passed")
