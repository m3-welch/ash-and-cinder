# U1 Foundation: Business Rules

Each rule has an ID, the rule itself, its source, and how it is checked: **T** = automated test, **P** = property-based test (property number from the business logic model), **R** = review or playtest.

## Tick Loop and Flow

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-LOOP-01 | The simulation advances only through `GameSession`, exactly one tick per physics step at 60 per second. | NFR-PRF-02 | T |
| BR-LOOP-02 | At most 4 catch-up ticks run per rendered frame; beyond that the game slows down rather than falling further behind. | NFR-PRF-01 | T |
| BR-FLOW-01 | The simulation never ticks outside `PLAYING`. | US-40 | T |
| BR-FLOW-02 | Losing window focus, or the Steam Deck suspending the app, enters `PAUSED`. | US-40 | T, R |
| BR-FLOW-03 | After a disconnect pause, play resumes only by an explicit Resume, and only when no slot is `DISCONNECTED`. | Q5 | T |

## Input

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-INP-01 | At most 4 slots; each device belongs to at most one slot; each slot has at most one device. | FR-COP-01 | T, P7 |
| BR-INP-02 | At most one slot may use the keyboard. | Q4 | T |
| BR-INP-03 | Movement is quantised to 8 directions after a radial dead zone; `dir_x` and `dir_z` are each in {-1, 0, 1}. | Determinism | T |
| BR-INP-04 | `pressed` = held now and not held last tick; `released` = the opposite. Only hold-instead-of-mash may add extra `pressed` pulses. | US-15 | P8 |
| BR-INP-05 | Rebinding to an input already used by another action in the same set swaps the two bindings; every action always has exactly one binding. | US-31 | P7 |
| BR-INP-06 | Bindings and settings for each slot apply only to that slot's device. | US-31, Clarification 1 | T |
| BR-INP-07 | Start (pad) and Esc (keyboard) always pause, and cannot be rebound away. Menu actions are separate from gameplay actions. | US-31 (no lockout) | T |
| BR-INP-08 | Hold-instead-of-mash adds `pressed` pulses for `LIGHT` only, only while held, at most one every `mash_interval` ticks. | US-35 | P9 |
| BR-INP-09 | Defaults: gamepad and Deck as in domain-entities §4 (Q3); keyboard as in §4 (Q4). Everything except fixed bindings can be rebound. | Q3, Q4, US-30 | T, R |
| BR-INP-10 | The Steam Deck's built-in controls work with no setup, as a standard gamepad (through Steam Input). | US-30 | R (Deck) |

## Settings

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-SET-01 | Every setting has a type, a default and a set of allowed values; invalid values are refused and leave the setting unchanged. | NFR-ACC | P6 |
| BR-SET-02 | Per-player settings (bindings, hold-instead-of-mash, simplified combos, assists) belong to player slots P1 to P4, whichever controller joins the slot. | Clarification 1 | T |
| BR-SET-03 | Presentation settings (audio, video, subtitles, shake, flash, colour mode, blood) apply immediately and never affect the simulation. | NFR-MNT-02 | T |
| BR-SET-04 | Rule settings (friendly fire, hit-stop strength, per-slot assists) reach the simulation only through `set_rules` and `set_player_assists`, and take effect on the next tick. | NFR-MNT-02, US-33, US-36 | T |
| BR-SET-05 | All player-facing text comes from translation keys; no literal player-facing strings in code or scenes (checked in CI). | NFR-L10N-01 | T (CI scan) |

## Saving

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-SAVE-01 | The profile is one file, `user://profile.save`, in the envelope format (magic, `format_version`, checksum, data). | FR-SAV-01 | T |
| BR-SAVE-02 | `data` is canonical JSON (sorted keys); `checksum` is SHA-256 of that text. | US-41 | P1 |
| BR-SAVE-03 | Writes go to a temporary file, which is then renamed over the profile; a crash never leaves a half-written profile. | US-41 | T |
| BR-SAVE-04 | `decode(encode(p)) == p` for every valid profile. | PBT-02 | P1 |
| BR-SAVE-05 | Saves are debounced: at most one write per second during rapid setting changes, plus a final write on quit. | Steam Deck storage | T |
| BR-SAVE-06 | A missing profile loads defaults with no notice. | US-41 | T |
| BR-SAVE-07 | A damaged profile (bad JSON, magic or checksum) is copied to `profile.save.damaged` (overwriting any earlier copy), defaults are loaded, and a notice is shown at the title screen. | Q7 | T, P2 |
| BR-SAVE-08 | A profile from a newer version is treated like BR-SAVE-07, with a "newer version" notice; it is never partly loaded. | US-41 | T |
| BR-SAVE-09 | Older profiles are migrated one version at a time; migrating a current profile changes nothing. Individual invalid values are replaced with defaults. | US-41 | P3 |

## Determinism

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-DET-01 | Simulation code never reads wall-clock time, OS state, global random functions, `Input` or the scene tree (checked in CI by the sim purity scan). | NFR-PRF-02, FR-COP-03 | T (CI scan) |
| BR-DET-02 | All randomness comes from `WorldState.rng` (PCG32), seeded at session start. | FR-COP-03 | P11 |
| BR-DET-03 | Collections are iterated in a defined order (entity id ascending); never by dictionary insertion or hash order. | Determinism | P5 |
| BR-DET-04 | The same seed and the same input sequence give the same `state_hash` at every tick. | NFR-TST-02 | P5 (CI) |
| BR-DET-05 | Snapshots are independent copies: changing the state after a snapshot never changes the snapshot. | US-28 | P4 |

## Video and Debug

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-VID-01 | Native resolution is 384x216. The scale is the largest whole number that fits (minimum 1). Nearest-neighbour filtering only. | Q1, US-39 | P10 |
| BR-VID-02 | The space left over by whole-number scaling is filled by the decorative frame at the same scale; the playable view is identical on every screen. | Q2 | T, R |
| BR-VID-03 | Text layers render at screen resolution within the game area; HUD gauges render at native resolution. | US-32 | R |
| BR-DBG-01 | The debug overlay exists only in builds with the `playtest` feature tag; release exports leave it out. | Q8 | T (export check) |
