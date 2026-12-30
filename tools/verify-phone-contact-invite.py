#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "PhoneContactsView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("phone-contact invite verification failed: " + message)


require(
    "import CryptoKit" in VIEW
    and "SHA256.hash(data: Data(normalized.utf8))" in VIEW
    and "uploadedPhoneHashes" not in VIEW
    and "API.shared.matchPhoneContacts(" in VIEW
    and "chunkSize = 1_000" in VIEW,
    "the complete phone book must be matched through normalized SHA-256 "
    "hashes in bounded chunks",
)
require(
    "CNContactFetchRequest(keysToFetch: keys)" in VIEW
    and "request.sortOrder = .userDefault" in VIEW
    and "CNContactFormatter.descriptorForRequiredKeys(for: .fullName)"
    in VIEW
    and "CNContactThumbnailImageDataKey" in VIEW
    and "contact.thumbnailImageData" in VIEW
    and "for: .CNContactStoreDidChange" in VIEW
    and "PhoneContactLoader.store.requestAccess(for: .contacts)" in VIEW
    and "private func reloadNativeContacts() async" in VIEW,
    "the phone contacts page must read the native Contacts store directly, "
    "including system sorting, thumbnails and insert/update notifications",
)
require(
    'parts[0] === \'contacts\' && parts[1] === \'match\'' in SERVER
    and "contactPhoneHash(openPii(user.phone))" in SERVER
    and "body.hashes.length > 10_000" in SERVER
    and "matches.push" in SERVER
    and "publicUserBrief(user, me.id, friends)" in SERVER,
    "the server must match phone hashes efficiently and never return phone numbers",
)
require(
    "private var registeredContacts:" in VIEW
    and "private var inviteContacts:" in VIEW
    and "private func openPhoneContact(_ contact: LocalPhoneContact)" in VIEW
    and "onOpenUser(user)" in VIEW
    and "prepareInvite(contact)" in VIEW
    and 'contact.friend ? Tr("好友") : Tr("添加")' in VIEW
    and "contact.invited ? Tr(\"已邀请\") : Tr(\"邀请\")" in VIEW
    and '"chris.phoneInvites." + (app.me?.id ?? "guest")' in VIEW,
    "registered and unregistered phone contacts must follow WhatsApp-style "
    "open, add and invite states",
)
require(
    "func matchPhoneContacts(hashes: [String])" in API
    and '"/api/contacts/match"' in API,
    "the client API must expose one batch contact matching contract",
)
require(
    "python3 tools/verify-phone-contact-invite.py" in WORKFLOW,
    "phone-contact invite regression must run in the iOS gate",
)

print("phone-contact-invite: passed")
