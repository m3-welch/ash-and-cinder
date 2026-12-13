# U1 Foundation: Business Logic Model

## 1. The Fixed-Tick Loop (GameSession)

- Godot's physics step is set to **60 per second**; the physics engine itself is unused (empty world). `GameSession._physics_process` runs **exactly one simulation tick**.
- Each tick, while `PLAYING`:
  1. For each `ACTIVE` slot: `InputService.sample(slot)` gives an `InputFrame`
  2. `sim.tick(frames)` gives a `TickResult`
  3. Views `sync(state)`, then `on_events(result)`
- While `PAUSED`, `TITLE` or `JOIN`: the simulation does not tick. Menus still process input on Godot's normal frame loop.
- **Catching up:** if rendering stalls, Godot runs several physics steps in one frame to catch up, so game time stays true. Catch-up is capped at 4 ticks per frame (BR-LOOP-02). Beyond that the game slows down rather than piling up more and more catch-up work.

```mermaid
stateDiagram-v2
    [*] --> BOOT
    BOOT --> TITLE: profile loaded
    TITLE --> JOIN: start
    JOIN --> PLAYING: a joined player confirms
    PLAYING --> PAUSED: pause pressed or controller lost or app suspended
    PAUSED --> PLAYING: resume (all slots have devices)
    PAUSED --> TITLE: quit
```

Text alternative: BOOT goes to TITLE once the profile is loaded. TITLE goes to JOIN on start. JOIN goes to PLAYING once a joined player confirms. PLAYING goes to PAUSED when pause is pressed, a controller is lost or the app is suspended. PAUSED goes back to PLAYING on resume (only when every active slot has a device), or to TITLE on quit.

## 2. From Input to InputFrame

1. Read the bound inputs for the slot's device kind (`slot[n].bindings.keyboard` or `.joypad`), filtered to that slot's device (`joy_id`), so players never read each other's controllers.
2. **Direction:** combine the stick and d-pad; apply a radial dead zone *(tunable, 0.3)*; quantise to 8 directions (BR-INP-03); output `dir_x` and `dir_z`.
3. **Buttons:** `held` = currently down. `pressed` = held now and not held last tick. `released` = the opposite.
4. **Hold-instead-of-mash** (if `slot[n].hold_to_mash`): while `LIGHT` is held, a `pressed` pulse is added every `mash_interval` ticks *(tunable, 8)*, counting from the first press. The pulse stops as soon as `LIGHT` is released.
5. The InputFrame is passed to the simulation. Input buffering (US-15) happens inside the simulation, in U2's InputBuffer, so it is deterministic.

## 3. Devices: Join, Disconnect, Reconnect

**Join (during `JOIN`):**
1. A device not assigned to any slot presses `UI_ACCEPT` (or Start / Enter).
2. If it is a keyboard and a keyboard player already exists, refuse (BR-INP-02). Otherwise assign it to the lowest `EMPTY` slot. If all 4 slots are full, ignore it.
3. The slot becomes `ACTIVE` and loads its per-slot settings (Clarification 1).

**Disconnect (during `PLAYING`, Q5):**
1. Godot reports that a joypad assigned to slot N has disconnected.
2. Slot N becomes `DISCONNECTED` and its device is cleared.
3. GameSession enters `PAUSED(DISCONNECT, [N])` and shows "Player N: reconnect a controller" (a translated string).

**Reconnect while paused:**
1. Any unassigned device (the same or another controller, or the keyboard if no keyboard player exists) presses `UI_ACCEPT`.
2. It is assigned to the lowest `DISCONNECTED` slot, which becomes `ACTIVE` with that slot's settings.
3. When no slot is `DISCONNECTED`, the pause menu offers Resume. The game never resumes by itself (BR-FLOW-03).
4. Dropping a slot out entirely (US-03) arrives in U5.

**App suspended:** focus loss or a Steam Deck suspend triggers `PAUSED(PLAYER, -1)` (BR-FLOW-02).

## 4. Settings Flow

1. `set_value(key, value)` validates the type and the allowed values (BR-SET-01). Invalid values are refused, return false and change nothing.
2. On success: the value is stored, `setting_changed` is emitted, and a save is scheduled (BR-SAVE-05: debounced).
3. Settings that are rules (`rules.friendly_fire`, `access.hitstop`, the per-slot assists) are passed to the simulation through `set_rules` / `set_player_assists`. They take effect from the next tick.
4. Rebinding: `rebind(slot, device_kind, action, input)`. If the input is already bound to another action in the same set, **the two bindings swap** (BR-INP-05). Fixed bindings (BR-INP-07) cannot be taken.

## 5. Save and Load Flow

**Save** (BR-SAVE-01 to 05):
1. `data` = ProfileData as JSON text with sorted keys (canonical form).
2. `checksum` = SHA-256 of `data`.
3. Write the envelope to `user://profile.save.tmp`, flush and close.
4. Rename `profile.save.tmp` over `profile.save` (an atomic swap on Linux), so a crash at any point leaves either the old file or the new file complete.

**Load** (BR-SAVE-06 to 09):
```mermaid
flowchart TD
    A["Read profile.save"] --> B{"Exists?"}
    B -->|No| M["Defaults, status MISSING, no notice"]
    B -->|Yes| C{"Valid JSON, magic and checksum?"}
    C -->|No| D["Copy file to profile.damaged, defaults, status DAMAGED, notice"]
    C -->|Yes| E{"format_version"}
    E -->|"Newer than this build"| T["Copy file to profile.damaged, defaults, status TOO_NEW, notice"]
    E -->|"Older"| G["Migrate step by step to current"]
    E -->|"Current"| H["Decode"]
    G --> H
    H --> I{"Each value valid?"}
    I -->|"Invalid values"| J["Replace only invalid values with defaults"]
    I -->|"All valid"| K["Status OK"]
    J --> K
```

Text alternative: if the file does not exist, use defaults with no notice. If it is not valid JSON, or its magic or checksum is wrong, copy it to a `.damaged` file, use defaults and show a notice. If its version is newer than the build, do the same with a "newer version" notice. If older, migrate it one version at a time to the current version. Then decode, replace any individual invalid values with defaults, and load.

## 6. Snapshot, Restore and State Hash

- `snapshot()` deep-copies WorldState, including the random-number state and the tick.
- `restore(s)` replaces WorldState with a deep copy of `s`, so later ticks cannot change the stored snapshot.
- `state_hash()` hashes a **canonical serialisation** of WorldState: fighters in ascending id order, fixed field order, and numbers in their exact stored form. It is used by the determinism check (BR-DET-04).

## 7. Screen Scaling and Frame (Q1, Q2)

1. The game renders into a fixed **384x216** viewport with nearest-neighbour filtering.
2. `scale = max(1, floor(min(window_w / 384, window_h / 216)))` (BR-VID-01).
3. The scaled game area (`384*scale` by `216*scale`) is centred.
4. The remaining area is filled with the **decorative frame** (Q2), drawn at the same whole-number scale so its pixels match the game's.

| Screen | Scale | Game area | Frame margins (left and right / top and bottom) |
|---|---|---|---|
| Steam Deck 1280x800 | 3 | 1152x648 | 64 / 76 |
| 1920x1080 | 5 | 1920x1080 | none |
| 2560x1440 | 6 | 2304x1296 | 128 / 72 |
| 3840x2160 | 10 | 3840x2160 | none |

5. Text (subtitles, menus) is drawn in a layer at screen resolution, clipped to the game area, so it stays crisp and its size can be changed (US-32). Gameplay HUD gauges are drawn at native resolution.

## 8. Debug Overlay (Q8)

Present only when the build has the `playtest` feature tag. Toggled with F3, or by holding Back and Start together for 1 second. It shows frame time, tick time (average and worst over the last 120 ticks), each slot's InputFrame, and (from U2) hitboxes and hurtboxes. In release builds the overlay node removes itself at start-up, and the release export preset leaves out the `playtest` tag.

## 9. Testable Properties (PBT-01, advisory; feeds the blocking rules PBT-02 and PBT-03)

| # | Component | Property | Category |
|---|---|---|---|
| P1 | SaveService | `decode(encode(p)) == p` for any valid ProfileData | Round-trip (PBT-02) |
| P2 | SaveService | Any single-byte corruption of a saved file loads as `DAMAGED`, never crashing and never loading wrong data | Invariant (PBT-03) |
| P3 | SaveService | Migrating a current-version payload leaves it unchanged; migrating v(n) to current always produces a valid profile | Invariant / idempotence |
| P4 | GameSimulation | `restore(snapshot())` then N ticks with the same inputs gives the same `state_hash` as running the original N ticks | Round-trip (PBT-02) |
| P5 | GameSimulation | Two simulations with the same seed and the same input sequence have equal hashes at every tick | Oracle / invariant |
| P6 | SettingsService | After any sequence of `set_value` calls (valid or not), every stored value is within its allowed values | Invariant (PBT-03) |
| P7 | Bindings | After any sequence of rebinds, every action in a set has exactly one input, no input maps to two actions, and fixed bindings still exist | Invariant / stateful |
| P8 | InputService | For any sequence of raw button states: `pressed` implies `held`; `released` implies not `held`; never both `pressed` and `released` | Invariant |
| P9 | Hold-instead-of-mash | Pulses only occur while held, at most one every `mash_interval` ticks | Invariant |
| P10 | Scaling | For any window size: scale ≥ 1; the scaled area fits the window (when the window is at least 384x216); scale+1 would not fit | Invariant / easy verification |
| P11 | SimRng | `range_i(lo, hi)` is always within [lo, hi]; the same seed gives the same sequence | Invariant / oracle |
