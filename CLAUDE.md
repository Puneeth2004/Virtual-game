# CLAUDE.md — Frnds PG

Frnds PG is a private, landscape-first Android hangout for up to four friends who live far apart,
recreating life in a college PG: each friend owns a bedroom, and the group meets in the sitting room
and playroom, rings doorbells, plays games, watches things together and leaves notes and photos.

## Stack

- Flutter + Flame (`^1.38.2`) for the game world
- `flutter_riverpod` for all app / backend / permission state
- Supabase (Auth, Postgres, Realtime Broadcast, Storage) — **stub** today (`lib/services/services.dart`)
- Firebase Cloud Messaging (push notifications) — **stub** today
- LiveKit (`livekit_client`) for voice — **stub** today
- `material_ui` (Flutter's Material library; `package:flutter/material.dart` is deprecated in Flutter 3.47+)

Backends are interfaces with stub implementations so the app runs with no keys or config files.
Swap a stub by overriding its provider in `lib/state/providers.dart`.

## Source of truth

Mahitha's first-release spec (Dec 2026) is the product definition. The phased build plan lives in the
project's "Frnds PG build plan" doc. Phase 0 (this code) matches the spec on a single device; later phases
add the shared backend. Free first release; premium later: call from anywhere, personalized offline
routines, group voting. The campfire idea is not committed.

## Architecture rules (every task must obey these)

1. **Isometric projection.** 2:1 diamond grid, `tileWidth = 64.0`, `tileHeight = 32.0`
   (`lib/game/iso.dart`). Depth sort with the painter's algorithm:
   `priority = ((gridX + gridY) * 100).round()` (`depthPriority`). Moving avatars recompute it every frame.
2. **Building (the blueprint).** One floor, main entrance at the bottom, a straight hallway up the middle.
   Left of the hallway: Sitting room, Bedroom A, Bedroom B. Right: Playroom, Bedroom C, Bedroom D.
   Sitting room and playroom have open entrances. All four bedroom doors face the hallway and show the
   owner's name. There are always four bedrooms; a three-player PG keeps one vacant. A bedroom's
   interior (floor, furniture, avatars) is hidden until you are inside it. Floor plan:
   `lib/game/pg_layout.dart`.
3. **Controls.** Landscape-first Android. Joystick on the left; one context action button on the right
   whose job depends on what you're near (claim room, ring doorbell, telephone, memory wall, TV, games).
   Camera follows the avatar; a minimap shows the whole building. Quick-chat bar always visible; a sent
   message shows as a speech bubble over the sender for 5 seconds.
4. **Move-in.** A player picks a display name and an available character preset (each preset reserved
   for one player), arrives at the main entrance, and claims a vacant bedroom. One owner per bedroom;
   the first confirmed claim wins; room choices are fixed for the first release.
5. **Bedroom privacy.**
   - Bedrooms are locked. Only the owner walks through their own door.
   - A visitor rings the doorbell; the owner gets a push notification and taps **Let in**. That pass is
     for that one guest, lasts at most **30 seconds**, and the door shuts as soon as they cross the
     threshold. The owner can **End visit**. A guest who leaves must ring again. A guest inside can
     always walk out.
   - Each bedroom has a telephone. Voice connects via LiveKit only after the other person explicitly
     accepts; each person controls their own mic; leaving the call keeps you in the room; ending the
     visit ends the room call. Speaking shows a talking animation.
   - Door notes: anyone can leave a short signed note on any door; writers remove their own, owners
     clear their door.
6. **Shared rooms and voice.** Sitting room: sofas, TV, sound system, memory wall; **Join voice** is a
   button (never automatic) and you can keep walking in the call. Playroom: Tic-tac-toe, Scribble,
   Number Guessing, and a shared telephone that starts a group call others choose to join; walking out
   of the playroom drops you from its call.
7. **Offline avatars.** Stay in their bedroom with an **Offline** label and follow one shared routine
   (sleep, yoga, eat, work) on **that player's local time** (`lib/game/schedule.dart`). A player who
   loses connection is frozen in place for 1 minute, then returns to their bedroom routine.
8. **Architecture boundary.** Flame components do rendering, isometric math, collision and smooth
   movement only. Supabase, FCM, LiveKit, membership and permission state live in Riverpod providers
   (`lib/state/providers.dart`). The game reads/writes them through the `ProviderContainer` it is given.

## Product decisions

- Rooms can be decorated freely (no currency or unlock gates).
- Isometric view kept. Art direction: Mahitha's style reference (`/mnt/project-files/reference/style-reference.png`
  in the project files): a warm, cozy illustrated cutaway with wood floors, papered walls, wooden doors with
  number plates, furnished rooms, rugs, plants and chibi characters with speech bubbles. The blueprint photo is
  `/mnt/project-files/reference/blueprint.jpg`.
- All art is drawn procedurally with Canvas through `IsoPen` (`lib/game/art/`), so there are no image assets
  yet. Back walls are tall, interior walls are half height, and the front edge is a low brick lip so rooms
  read as a cutaway. A closed bedroom shows a low shingled cover with a lock instead of its interior.

## Code map

```
lib/
  main.dart                      landscape lock, character picker, then GameWidget + HUD
  game/iso.dart                  grid <-> world math, depthPriority
  game/pg_layout.dart            blueprint floor plan, doors, props, reachability
  game/characters.dart           character presets
  game/schedule.dart             shared offline routine on local time
  game/friends_pg_game.dart      FlameGame + world: joystick movement, door rules, nearby actions
  game/art/                      IsoPen drawing kit, warm palette, chibi character painter
  game/components/               ground, floors, cutaway walls, roofs, doors, furniture, avatar + speech bubble
  state/providers.dart           Riverpod: services, me, residents, doors, location, voice
  services/services.dart         Auth / Realtime / Push / Voice interfaces + stubs
  ui/                            HUD (action button, door notes, voice bar), joystick, minimap, character picker
test/                            layout, schedule, claiming, doors, voice
```

## Commands

```
flutter pub get
flutter run            # Android device, or: flutter run -d chrome
flutter analyze
flutter test
```

## Conventions

- Keep new art in the same warm palette (`Palette`) and draw it through `IsoPen` in tile-local coordinates.
- Web builds opened with `?a11y` turn on the accessibility tree, which automated play-throughs use to find buttons.
- Keep `flutter analyze` clean and add tests for new rules in `test/`.
