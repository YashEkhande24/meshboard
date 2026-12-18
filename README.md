# MeshBoard — Offline Anonymous P2P Mesh Messenger

MeshBoard is a decentralized, offline-first, anonymous peer-to-peer (P2P) mesh messaging application built with Flutter. Devices automatically discover nearby peers over Bluetooth and Wi-Fi Direct using the Google Nearby Connections API and relay encrypted messages via an Epidemic Routing protocol with $O(1)$ Hive database deduplication.

---

## Key Features

### 1. Public E2EE Boards (`#board-a` – `#board-z`)
- **Encrypted Broadcasts**: Messages posted to public boards are encrypted with AES-256 using a derived board key.
- **Zero-Setup Mesh**: Any MeshBoard user in range can read and broadcast on public boards out of the box, while outside packet sniffers on Bluetooth/Wi-Fi Direct only see ciphertext.

### 2. 1-on-1 Private Encrypted Direct Messages (DMs)
- **Pairwise AES-256 E2EE**: Private DMs are encrypted using a pairwise derived key (`sorted(authorId, recipientId)`), ensuring only the sender and intended recipient can decrypt the payload.
- **Zero-Knowledge Store-and-Forward**: Intermediate mesh nodes can relay encrypted DM packets without being able to read their contents.
- **Dedicated DM Threads**: Includes a private 1-on-1 conversation view (`lib/presentation/dm_screen.dart`).

### 3. Nearby Peer Radar
- **Live Node Discovery**: Displays active connected mesh peers, node aliases, and quick 1-tap "Start DM" actions (`lib/presentation/peer_radar_screen.dart`).

### 4. IRC-Style Slash Commands
Supported directly in the message composer (`lib/presentation/widgets/composer_bar.dart`):
- `/nick <name>` — Set your local node handle alias.
- `/dm <node_id> <msg>` or `/w <node_id> <msg>` — Send an encrypted private direct message.
- `/ping` — Broadcast a network ping packet across the mesh.
- `/clear` — Clear the current search/filter view.
- `/help` — Show the interactive slash command guide.

### 5. Hop Counter & Relay Tracing
- Every message card displays `Hops: N` so you can trace how many intermediate devices relayed the packet across the mesh.

### 6. Emergency Panic Wipe
- Quick-action button in Settings / AppBar to immediately wipe local message history, reset encryption keys, and regenerate a fresh anonymous node UUID.

---

## Architecture & Tech Stack

- **Framework**: Flutter (Dart SDK `^3.9.2`)
- **State Management**: `flutter_riverpod`
- **P2P Transport**: `nearby_connections` (Bluetooth + Wi-Fi Direct)
- **Local Storage & Deduplication**: `hive` / `hive_flutter`
- **Cryptography**: `encrypt` (AES-256) & `crypto` (SHA-256 key derivation)

```text
lib/
├── main.dart
├── data/
│   ├── models/message.dart
│   └── repositories/message_repository.dart
├── providers/providers.dart
├── services/
│   ├── encryption_service.dart
│   ├── identity_service.dart
│   ├── mesh_service.dart
│   └── permission_service.dart
└── presentation/
    ├── main_navigation_screen.dart
    ├── board_screen.dart
    ├── dashboard_screen.dart
    ├── dm_screen.dart
    ├── peer_radar_screen.dart
    ├── settings_screen.dart
    └── widgets/
        ├── channel_selector.dart
        ├── composer_bar.dart
        ├── message_card.dart
        └── status_indicator.dart
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`^3.9.2`)
- Android SDK (for Android builds; Nearby Connections requires Bluetooth & Location/Nearby Wi-Fi permissions)

### Run Locally
```bash
flutter pub get
flutter test
flutter run
```

### Build Release APK
```bash
flutter build apk --release
```
The compiled APK will be output to `build/app/outputs/flutter-apk/app-release.apk`.

---

## Releases

Pre-built Android release APKs are available on the [GitHub Releases](../../releases) page.
