# U1 Foundation: Domain Entities

**Sources**: `u1-foundation-functional-design-plan.md` (Q1 to Q8, Clarification 1), `component-methods.md`

Numbers marked *(tunable)* are starting values, kept in data or config, not code.

---

## 1. Input

### GameAction (enumeration)
| Action | Kind | Notes |
|---|---|---|
| `MOVE` | Direction | Stick or d-pad (pad), WASD (keyboard) |
| `LIGHT` | Button | Can be mashed (hold-instead-of-mash applies) |
| `HEAVY` | Button | |
| `JUMP` | Button | Ignored for classes that can't jump (the Brute, in U3) |
| `DODGE` | Button | The Brute's sidestep (U3) |
| `SUPER` | Button | |
| `DEFEND` | Button | Block or parry, depending on class (U3) |
| `TEAM` | Button | Team attack |
| `PAUSE` | Button | Always also bound to Start / Esc (BR-INP-07) |

Menu navigation (`UI_ACCEPT`, `UI_BACK`, `UI_DIRECTION`) uses separate actions, so remapping gameplay can never lock a player out of menus.

### InputFrame (simulation input, one per player per tick)
| Field | Type | Rule |
|---|---|---|
| `dir_x` | int in {-1, 0, 1} | 8-way digital, after the dead zone (BR-INP-03) |
| `dir_z` | int in {-1, 0, 1} | Depth axis: up on stick = further away (-1) |
| `held` | bitmask of buttons | |
| `pressed` | bitmask | Down this tick and not down the previous tick (or a hold-instead-of-mash pulse) |
| `released` | bitmask | Up this tick and down the previous tick |

### DeviceRef
| Field | Type | Notes |
|---|---|---|
| `kind` | `KEYBOARD` or `JOYPAD` | The Steam Deck's built-in controls appear as a `JOYPAD` |
| `joy_id` | int | Godot device index; -1 for the keyboard |
| `model_guid` | String | For choosing the button glyphs to show |
| `display_name` | String | Shown in the disconnect prompt |

### Binding
`slot_index`, `device_kind` (`KEYBOARD` or `JOYPAD`), `action`, `input` (a key code, joypad button or joypad axis direction). Each slot has one binding set for the keyboard and one for gamepads.

### PlayerSlot
| Field | Type | Notes |
|---|---|---|
| `index` | 0 to 3 | Shown as P1 to P4 |
| `device` | DeviceRef or null | null = empty, or disconnected while in play |
| `state` | `EMPTY`, `ACTIVE` or `DISCONNECTED` | |
| `mash_timer` | int | Internal counter for hold-instead-of-mash |

---

## 2. Settings

### SettingsModel
Each key has a **scope**: global, or per player slot (Clarification 1: per-player settings belong to the slot P1 to P4).

| Key | Scope | Type | Default | Allowed values |
|---|---|---|---|---|
| `audio.master` | Global | int | 80 | 0 to 100 |
| `audio.music` | Global | int | 80 | 0 to 100 |
| `audio.sfx` | Global | int | 80 | 0 to 100 |
| `video.fullscreen` | Global | bool | true | |
| `video.vsync` | Global | bool | true | |
| `access.subtitles` | Global | bool | true | |
| `access.subtitle_size` | Global | enum | `MEDIUM` | `SMALL`, `MEDIUM`, `LARGE`, `XLARGE` |
| `access.subtitle_background` | Global | bool | true | |
| `access.screen_shake` | Global | int (%) | 100 | 0 to 100 |
| `access.flash` | Global | int (%) | 100 | 0 to 100 |
| `access.hitstop` | Global | int (%) | 100 | 0 to 100 (also a rule setting, BR-SET-04) |
| `access.colour_mode` | Global | enum | `OFF` | `OFF`, `PROTANOPIA`, `DEUTERANOPIA`, `TRITANOPIA` |
| `content.blood` | Global | enum | `FULL` | `FULL`, `REDUCED`, `OFF` |
| `rules.friendly_fire` | Global | bool | false | |
| `locale` | Global | String | `en` | Supported locales only |
| `slot[n].bindings.keyboard` | Slot | Binding set | Default keyboard layout (§4) | Must pass BR-INP-05 and 06 |
| `slot[n].bindings.joypad` | Slot | Binding set | Default pad layout (§4) | Must pass BR-INP-05 and 06 |
| `slot[n].hold_to_mash` | Slot | bool | false | |
| `slot[n].simplified_combos` | Slot | bool | false | Used from U2 |
| `slot[n].assist.damage_taken` | Slot | enum | `NORMAL` | `NORMAL` (100%), `REDUCED` (75%), `LOW` (50%) *(tunable)* |
| `slot[n].assist.defence_window` | Slot | enum | `NORMAL` | `NORMAL`, `WIDE`, `WIDEST` (used from U3) |

---

## 3. Persistence

### ProfileData
| Field | Type | Notes |
|---|---|---|
| `settings` | SettingsModel values | Everything in §2 |
| `progression` | Dictionary | Empty in U1; filled from U5 and U7 |

### SaveEnvelope (on disk: `user://profile.save`)
| Field | Type | Notes |
|---|---|---|
| `magic` | String `"ASHC"` | Identifies the file |
| `format_version` | int | 1 in U1 |
| `checksum` | String | SHA-256 (hex) of the canonical `data` text |
| `data` | ProfileData as a JSON object | JSON is stable across Godot versions and readable by people |

### SaveLoadResult
`status` (`OK`, `MISSING`, `DAMAGED`, `TOO_NEW`), `profile`, `notice_key` (a translation key, or empty).

---

## 4. Default Layouts (Q3, Q4)

| Action | Gamepad / Steam Deck (Q3) | Keyboard (one player, Q4) |
|---|---|---|
| MOVE | Left stick and d-pad | W A S D |
| JUMP | Bottom face button (A / Cross) | Space |
| LIGHT | Left face button (X / Square) | J |
| HEAVY | Top face button (Y / Triangle) | K |
| DODGE | Right face button (B / Circle) | L |
| SUPER | Right shoulder (RB / R1) | I |
| DEFEND | Left shoulder (LB / L1) | U |
| TEAM | Right trigger (RT / R2) | O |
| PAUSE | Start / Menu | Esc |
| Grab | Contextual: walk into an enemy and press LIGHT (rules in U2) | Same |

---

## 5. Simulation Core

### WorldState (U1 scope)
`tick: int`, `rng: SimRng`, `fighters: Dictionary` (in U1, one test box per active slot: position and velocity), `camera_bounds`. Extended from U2 onwards.

### SimRng
A seeded generator (PCG32) owned by WorldState. `next_u32()`, `range_i(lo, hi)`. Its state is part of every snapshot and hash.

### Snapshot
A deep copy of WorldState, including the random-number state and tick.

### SimEvent
`type: StringName`, `tick: int`, `payload: Dictionary` (values: int, bool, StringName, or nested data of those types only).

### AppFlow (enumeration; U1 subset)
`BOOT`, `TITLE`, `JOIN`, `PLAYING`, `PAUSED`. `PAUSED` carries a reason: `PLAYER` (with the slot) or `DISCONNECT` (with the slots).
