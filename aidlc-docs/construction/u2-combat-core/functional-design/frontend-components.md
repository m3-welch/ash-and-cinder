# U2 Movement and Combat Core: Front-End Components

U2's front end draws the fight with shapes made in code, plus placeholder sounds (the art arrives from U3). Everything here only reads `WorldState` and `SimEvent`s; it never changes the simulation (BR-FX-06). The U1 shell (title, join, pause) and the debug join for up to 4 players are reused as they are.

## Scene Tree (additions to U1)

```
GameViewport (SubViewport 384x216)
+-- WorldRoot (Node2D)
|   +-- CameraView (Node2D)          # offsets the world by the sim camera x, whole pixels, plus shake
|       +-- FloorLayer               # floor band, blood floor marks (records in a fixed array)
|       +-- ShadowLayer              # one shadow per fighter, on the floor at its depth
|       +-- FighterLayer             # WorldView: one shape node per fighter, sorted by depth
|       +-- FxLayer                  # FxView: sparks and blood bursts (records in fixed arrays)
|       +-- HitboxOverlay            # playtest builds only; toggled with F4
+-- HudNative (CanvasLayer)
|   +-- PlayerGauges x4              # placeholder health and 3-segment meter per joined player
+-- FlashLayer (CanvasLayer)         # full-screen flash, scaled by the flash setting
AudioView (Node)                     # placeholder sound players (pooled)
```

Text alternative: the game viewport holds WorldRoot, a native-resolution HUD layer and a flash layer. WorldRoot contains CameraView, which holds, from back to front: the floor with blood marks, shadows, fighters, effects, and the hitbox overlay. AudioView sits beside the viewport.

## Components

| Component | Reads | Behaviour |
|---|---|---|
| **WorldView** (VIEW-01, basic) | Fighters each frame | One drawing node for the whole fighter layer (NFR Design Q3) draws every fighter. The stand-in is a 20 x 44 px rectangle with a notch on its facing side and a P1 to P4 label (not colour alone). Its outline changes with the state: thicker in an attack's active frames, dashed while invulnerable, lying flat when knocked down. Dummies are grey with a mode letter (S, B, A). Draw order: depth ascending, then id (BR-MOV-04). Positions are drawn at whole pixels, at `x`, `z − y` |
| **Shadows** | Fighter x and z | An ellipse on the floor at the fighter's depth, shrinking slightly with height, so a jumping fighter's position is clear (US-05) |
| **FxView** (VIEW-02) | `HitLanded`, `HitBlocked`, `HitParried`, `ArmourAbsorbed`, `SuperStarted`; blood, shake and flash settings | Hit spark at the hit point (bigger for heavy hits; a different shape for blocked, parried and armour hits). Blood per BR-FX-01: FULL is a burst of 12 drops and a floor mark fading over 4 seconds; REDUCED is 5 smaller drops and no mark; OFF is none. Effects are records in fixed arrays (32 sparks, 128 drops, 16 floor marks), drawn by one node per layer (NFR Design Q3); the oldest is reused when an array is full |
| **Hit-stop (view side)** | Fighter `hitstop` | Fighters in hit-stop hold their pose and shake 1 px from side to side (whole pixels), so the freeze reads as impact. The freeze length itself comes from the simulation (BR-HIT-08) |
| **Screen shake** | `HitLanded` (heavy or launch), `SuperStarted`; shake setting | Heavy hit or launch: 2 px for 6 frames; super: 4 px for 12 frames; scaled by the setting and rounded down to whole pixels; 0 turns it off (BR-FX-02) |
| **FlashLayer** | `SuperStarted`, `HitParried`; flash setting | Super start: white at 30 % opacity for 4 frames; parry: 20 % for 2 frames; opacity scaled by the setting; 0 turns it off (BR-FX-03) |
| **CameraView** (VIEW-03, follow) | `WorldState.camera_x` | Offsets the world so the camera x is centred, at whole pixels, with no smoothing (US-39). Shake is added on top |
| **AudioView** (VIEW-04, basic) | All U2 events; volume settings | Placeholder sounds: light hit, heavy hit, block, parry, armour thud, whiff, grab, throw, landing thud, dodge, super start, team attack, not ready. Each hit type has its own sound, so hits stay readable with every visual effect off (BR-FX-04). A fixed pool of 12 players; when it's full, the oldest sound stops |
| **PlayerGauges** | Fighter health and meter; `SuperNotReady`, `TeamAttackUnavailable` | A health bar and a meter of 3 segments per joined player, in the screen corners. A full segment is drawn solid and a filling one as an outline, so it doesn't rely on colour. On "not ready" the meter shakes and the not-ready sound plays (US-11). Assists are never shown (US-36). The final HUD art comes later |
| **HitboxOverlay** (playtest only) | Active hitboxes, hurtboxes, depth tolerance | Hitboxes as red outlines, hurtboxes as blue, and the ±8 px depth band as a faint line under each fighter. Toggled with F4 |

## Debug Controls (playtest builds only)

| Key | Pad | Action |
|---|---|---|
| F4 | Back + Y | Show or hide the hitbox overlay |
| F5 | Back + X | Cycle the player's stand-in defence mode: block, parry, super armour (Q12). The keyboard key changes the keyboard player; the pad combo changes that pad's player |
| F6 | Back + B | Cycle every dummy's mode: stand, block, attack (Q13) |
| F7 | Back + RB | Spawn or remove a dummy (up to 4) |

The U1 keys (F3 overlay, F8 bug report, F9 frame times) are unchanged. Debug controls are mapped in `InputService`'s debug path, separate from the gameplay actions, and are left out of the `Linux Release` export.

## Interaction Flows

1. **Start**: from the U1 join screen, 1 to 4 players join and confirm. The test floor appears with each player's stand-in and two dummies in stand mode.
2. **Fight**: players walk, jump, attack, grab, dodge and defend; the gauges fill as hits land.
3. **Super**: with a full segment, SUPER flashes the screen (if allowed), and the meter drops by a segment. Without one, the meter shakes and the not-ready sound plays.
4. **Team attack**: with 2 or more players at 2 segments, any of them presses TEAM and every eligible player joins. Otherwise the not-ready feedback plays.
5. **Tuning**: F4 shows boxes; F5 and F6 switch defence and dummy modes, so every rule in the playtest gate can be tried without restarting.

## Validation

- Every new player-facing word (the dummy mode letters and any notices) comes from translation keys (BR-SET-05).
- The view reads settings at the moment of each effect, so a change applies from the next hit (BR-FX-01).
- No view component writes to `WorldState`; a test checks the state hash is identical with every effect setting at 0 and at 100 (BR-FX-06).
