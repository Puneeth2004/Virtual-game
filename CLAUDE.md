# CLAUDE.md — Friends PG

Friends PG is a mobile-first, 2D isometric virtual PG (paying-guest house) where faraway friends
live together online: each has a private bedroom, and they meet in shared common rooms.

## Stack

- Flutter + Flame (`^1.38.2`) for the game world
- `flutter_riverpod` for all app / backend / permission state
- Supabase (Auth, Postgres, Realtime Broadcast, Storage) — **stub** today (`lib/services/services.dart`)
- Firebase Cloud Messaging (push notifications) — **stub** today
- LiveKit (`livekit_client`) for voice — **stub** today
- `material_ui` (Flutter's Material library; `package:flutter/material.dart` is deprecated in Flutter 3.47+)

Backends are interfaces with stub implementations so the app runs with no keys or config files.
Swap a stub by overriding its provider in `lib/state/providers.dart`.

## Architecture rules (every task must obey these)

1. **Isometric projection.** 2:1 diamond grid, `tileWidth = 64.0`, `tileHeight = 32.0`
   (`lib/game/iso.dart`). Depth sort with the painter's algorithm:
   `priority = ((gridX + gridY) * 100).round()` (`depthPriority`). Moving avatars recompute it every frame.
2. **Building layout (4-sharing PG).** 4 private bedrooms (101–104), 1 common Sitting Room with a
   campfire and a **Wall of Memories** photo board, and 1 Play Room (Chess, Carrom, Scribble).
   The floor plan lives in `lib/game/pg_layout.dart`.
3. **Strict 3-layer social and privacy rules.**
   - **Layer 1, always-on speech bubbles.** The bottom quick-chat bar is always visible. Sending text
     spawns a comic speech bubble above the sender's avatar that follows them for 5 seconds.
   - **Layer 2, outside doorbell.** All bedrooms are locked by default. Visitors cannot cross the doorway
     until they ring the doorbell outside and the owner explicitly opens the door. The doorbell sends a
     push notification to the owner's phone. **Only the owner can open their door; doors auto-shut**
     a few seconds after opening. A visitor already inside can always walk out.
   - **Layer 3, in-room telephone.** Every bedroom has a telephone. The Telephone HUD button is hidden
     unless the player's avatar is physically inside a bedroom. Opening a door never enables the mic.
     Voice connects via LiveKit **only** after a player rings the telephone and the other player
     explicitly accepts.
4. **Sitting room voice** is a shared group call joined with a **"Join call"** button. Entering the room
   never joins automatically.
5. **Architecture boundary.** Flame components do rendering, isometric math, hitboxes and smooth
   60 FPS lerped movement only. Supabase, FCM, LiveKit and permission state live in Riverpod
   providers. The game reads/writes them through the `ProviderContainer` it is given.

## Product decisions

- Rooms can be decorated freely (no currency or unlock gates).
- Offline friends' avatars follow **one fixed daily schedule for everyone**: sleep, yoga, eat, work
  (`lib/game/schedule.dart`). Per-time-zone schedules are a future premium feature.

## Code map

```
lib/
  main.dart                      app entry, ProviderContainer, GameWidget + HUD overlay
  game/iso.dart                  grid <-> world math, depthPriority
  game/pg_layout.dart            floor plan, rooms, doors, props, BFS pathfinding
  game/schedule.dart             fixed offline-activity schedule
  game/friends_pg_game.dart      FlameGame + world: tap-to-walk, door rules, camera
  game/components/               floor, walls/doors, props, avatar + speech bubble
  state/providers.dart           Riverpod: services, doors, player location, voice
  services/services.dart         Auth / Realtime / Push / Voice interfaces + stubs
  ui/hud.dart                    chat bar, doorbell, telephone, Join call buttons
test/layout_test.dart            iso math, layout, door blocking, schedule
```

## Commands

```
flutter pub get
flutter run            # any device, or: flutter run -d chrome
flutter analyze
flutter test
```

## Conventions

- Placeholder art is drawn with Canvas; replace with sprites under `assets/` later.
- Keep `flutter analyze` clean and add tests for new rules in `test/`.
