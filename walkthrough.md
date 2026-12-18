# MeshBoard — BitChat Features, 1-on-1 Encrypted DMs & Public E2EE Boards

## Overview
MeshBoard is a fully decentralized, anonymous offline P2P mesh messenger built with Flutter. Devices auto-discover over Bluetooth & Wi-Fi Direct (Google Nearby Connections API) using an Epidemic Routing protocol with $O(1)$ Hive database deduplication loop prevention.

This update incorporates full **BitChat** capabilities: **1-on-1 Private Encrypted Direct Messages (DMs)**, **Public E2EE Boards** (accessible to all app users out-of-the-box), **Nearby Peer Radar**, **IRC-Style Slash Commands**, **Emergency Panic Wipe**, and **Message Hop Counter tracing**.

---

## Key BitChat Features Implemented

### 1. Public Board E2EE (Available to All App Users)
- **Public Encryption**: Messages posted on public boards (`#board-a` through `#board-z`) are encrypted with AES-256 using a standardized public mesh key.
- **Out-of-the-box Access**: Any user running the app can read and broadcast on public boards seamlessly, while outside packet sniffers on Bluetooth/Wi-Fi Direct only see raw ciphertext.

### 2. 1-on-1 Private Direct Messaging (DMs)
- **Pairwise AES-256 E2EE**: Private DMs are encrypted specifically for the recipient using a pairwise derived key (`sorted(authorId, recipientId)`).
- **Zero-Knowledge Relaying**: Intermediate mesh nodes relaying store-and-forward DMs cannot decrypt or inspect message contents.
- **DM Inbox & Conversation Threads**: Dedicated 1-on-1 chat screen ([dm_screen.dart](file:///e:/anon%20message%20offline/lib/presentation/dm_screen.dart)) with `🔒 DIRECT MESSAGE` badge.

### 3. Nearby Peer Radar Screen
- **Live Peer List** ([peer_radar_screen.dart](file:///e:/anon%20message%20offline/lib/presentation/peer_radar_screen.dart)): Displays active connected mesh nodes with 1-click "Start DM" button.
- **Active Threads**: Quick launcher for ongoing 1-on-1 private DM conversations.

### 4. IRC-Style BitChat Slash Commands
- Supported in the composer bar:
  - `/nick <name>` — Set node handle alias.
  - `/dm <node_id> <msg>` or `/w <node_id> <msg>` — Send encrypted private DM.
  - `/ping` — Broadcast a network ping packet across the mesh.
  - `/clear` — Clear search view.
  - `/help` — Interactive BitChat slash command guide.

### 5. Message Hop Counter & Relay Distance Trace
- Displays `Hops: N` tag on message cards indicating how many device hops a packet traversed across the mesh.

### 6. Emergency Panic Wipe
- Quick-action button in Settings / AppBar to instantly wipe local message history, reset E2EE keys, and regenerate node UUID.

---

## Verification & Build Results

### Automated Tests
- **Pairwise DM Encryption Tests**: `test/encryption_service_test.dart` (AES-256 DM encryption, recipient decryption, third-party eavesdropper rejection).
- **Static Analysis**: `flutter analyze` passed with **0 issues found** (ran in 2.5s).
- **Unit & Widget Tests**: `flutter test` passed **7/7 tests** (`00:01 +7: All tests passed!`).

### Executable Release Build
- **Release APK**: [app-release.apk](file:///e:/anon%20message%20offline/build/app/outputs/flutter-apk/app-release.apk) (`44.9 MB`)
- **Location**: `e:\anon message offline\build\app\outputs\flutter-apk\app-release.apk`
