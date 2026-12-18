# BitChat & Encrypted Public/Private Messaging Plan

Upgrade MeshBoard to function like BitChat:
1. **Public Board E2EE**: Public message boards (`#board-a` to `#board-z`) are encrypted with AES-256 derived default board keys so every app user can read/post seamlessly while keeping network packets 100% encrypted against outside sniffers.
2. **1-on-1 Encrypted DMs**: Private Direct Messages encrypted using pairwise secret keys derived from `sorted(authorId, recipientId)` — only sender and recipient can decrypt.
3. **Nearby Peer Radar**: Live visual radar screen listing connected nodes with 1-click DM shortcut.
4. **IRC-Style Slash Commands**: `/nick`, `/dm`, `/ping`, `/clear`, `/help`.
5. **Emergency Panic Wipe**: Instant emergency wipe of local messages, keys, and identity.
6. **Message Hop Trace**: Hop counter (`Hops: N`) tracking intermediate mesh relays.

---

## Proposed Data Model & Logic Changes

#### [MODIFY] [message.dart](file:///e:/anon%20message%20offline/lib/data/models/message.dart)
- Add `@HiveField(6) final String? recipientId` (null for board broadcasts, target node ID for DMs).
- Add `@HiveField(7) final int hops` (starts at 0, incremented by +1 on each relay).

#### [MODIFY] [encryption_service.dart](file:///e:/anon%20message%20offline/lib/services/encryption_service.dart)
- `encryptMessage(...)` & `decryptMessage(...)`:
  - For public boards: Uses derived AES-256 key (`#board-a:shared_public_salt`). Accessible to all app users.
  - For private DMs: Uses pairwise derived AES-256 key (`sorted(nodeA, nodeB)`). Only readable by recipient & author.

#### [NEW] [peer_radar_screen.dart](file:///e:/anon%20message%20offline/lib/presentation/peer_radar_screen.dart)
- Visual Peer Radar listing active connected mesh nodes, custom node aliases, and "Start DM" action.

#### [NEW] [dm_screen.dart](file:///e:/anon%20message%20offline/lib/presentation/dm_screen.dart)
- Private 1-on-1 DM conversation threads per peer node.

#### [MODIFY] [composer_bar.dart](file:///e:/anon%20message%20offline/lib/presentation/widgets/composer_bar.dart)
- BitChat slash commands parser (`/nick`, `/dm`, `/ping`, `/clear`, `/help`).

---

## Verification Plan

```bash
flutter analyze
flutter test
flutter build apk --release
```
