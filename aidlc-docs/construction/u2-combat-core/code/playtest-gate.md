# U2 Playtest Gate (U2-NFR §8)

U2 passes its gate on the Steam Deck when every item below is ticked and the results are recorded in `code-summary.md` §4. Work through it with the **Linux Playtest** build (`export/linux-playtest/ash-and-cinder.x86_64`, or `tools/ci_local.sh export`) or from the editor.

**Before you start**

- Launch the build **through Steam**: in Steam, choose Add a Non-Steam Game and pick `export/linux-playtest/ash-and-cinder.x86_64`, then start it from your library (in Desktop Mode or Game Mode). Launched straight from the desktop, Steam's desktop layout also sends keyboard keys for the Deck's buttons, and its Start button doesn't reach the game. To pass launch options, set them in the shortcut's Properties, under Launch Options (for example `-- --stage=u2_stress`).
- Join one player with a pad (A), and a second with the keyboard (Enter) or another pad when an item needs two. Press Start or Enter to begin.
- Debug keys (pad: hold Back, then press the button):

  | Key | Pad | Action |
  |---|---|---|
  | F3 | Back + Start for 1 s | Overlay: frame, tick and view times |
  | F4 | Back + Y | Hitboxes and hurtboxes |
  | F5 | Back + X | That player's defence: block, parry, super armour |
  | F6 | Back + B | Dummies' mode: stand, block, attack |
  | F7 | Back + RB | Add a dummy (at 4, remove them all) |
  | F8 | Back + LB for 1 s | Save a bug report |
  | F9 | | Save the frame times as CSV |

- There is no settings menu yet. Settings are passed at launch, after `--`. For example:
  `./ash-and-cinder.x86_64 -- --set=rules.friendly_fire=true --set=slot0.simplified_combos=true`.
  Per-player settings take the slot number, from `slot0` for player 1 to `slot3` for player 4.
- If anything goes wrong, press F8 (or hold Back + LB) at once and note the folder name.

---

## 1. Every combat rule

Controls: J/X light, K/Y heavy, Space/A jump, L/B dodge, U/LB defend, I/RB super, O/RT team.

| ✓ | Rule | How to try it |
|---|---|---|
| [ ] | Walking and depth | Walk in all 8 directions; fighters in front draw over those behind; you can't leave the floor or the screen |
| [ ] | Jumping | Jump standing and moving; there is a short landing lag |
| [ ] | Light string and its reset | Light ×3 on a dummy; pause, then light again: the string starts over |
| [ ] | Heavy and launcher | Heavy alone; then light, heavy: the dummy is launched |
| [ ] | Air attacks | Jump, then light; jump, then heavy; only one air attack per jump |
| [ ] | Grab: chord and whiff | Light + heavy together near a dummy (grab), and far from one (whiff, short recovery) |
| [ ] | Grab: strikes | While holding, light up to three times |
| [ ] | Grab: all four throws | While holding, heavy with: no direction or towards the dummy (forward), away (back), up, down |
| [ ] | Grab: break | Hold without acting: the dummy breaks free when the hold time runs out |
| [ ] | Thrown body hits others | Throw one dummy into another (F7 for a second dummy) |
| [ ] | Juggle to the cap | Launch a dummy and keep hitting it in the air (easiest with two players); after 5 hits it falls untouchable |
| [ ] | Knockdown and getting up | Heavy or a throw knocks down; the dummy gets up after a moment |
| [ ] | Dodge | Dodge with no direction (backstep) and with up or down (sidestep); a second dodge right away is refused (cooldown) |
| [ ] | Block | F6 until dummies attack; defend as the strike lands; the hit is blocked (spark, little or no damage) |
| [ ] | Parry, normal window | F5 to parry; defend just before the strike lands |
| [ ] | Parry, WIDE and WIDEST | Launch with `--set=slot0.assist.defence_window=WIDE`, then `WIDEST`: parrying is easier each time |
| [ ] | Super armour | F5 to super armour; an attacking dummy's hit doesn't interrupt your attack |
| [ ] | Super, not ready | Press super with an empty meter: the gauge shakes and a sound plays |
| [ ] | Super, ready | Hit dummies until a meter segment fills, then super |
| [ ] | Team attack with 2 players | Both players fill two segments; one presses team: both attack together |
| [ ] | Team attack refused with 1 player | Alone, with two segments: team is refused (sound, no attack) |
| [ ] | Friendly fire off | Two players hit each other: no damage |
| [ ] | Friendly fire on | Launch with `--set=rules.friendly_fire=true`: players hurt each other |
| [ ] | Damage assist | Launch with `--set=slot0.assist.damage_taken=LOW`: player 1 takes clearly less damage from dummies |
| [ ] | Simplified combos | Launch with `--set=slot0.simplified_combos=true`: one light press runs light, light, launcher by itself |
| [ ] | Hold instead of mash | Launch with `--set=slot0.hold_to_mash=true`: holding light repeats it |

## 2. Stress scene within budget

1. Launch the stress stage: `./ash-and-cinder.x86_64 -- --stage=u2_stress` (40 attacking dummies).
2. Join four players if you can (or fewer), and fight for 5 minutes. Use F7 and F6 freely.
3. Press F9, and note the CSV's path from the notice.
4. Check against the budgets:

| ✓ | Budget | Requirement | Result |
|---|---|---|---|
| [ ] | Frame pacing (U1-NFR-PRF-01) | 99% of frames 16.7 ms or less, none over 33.3 ms | |
| [ ] | View time (U2-NFR-PRF-01) | 3 ms or less per frame (the `view_ms` column) | |
| [ ] | Tick time | Under 4 ms on the Deck | |
| [ ] | Memory | 1.5 GB or less, and no more than 50 MB above U1 | |

## 3. Every effect setting at 0 and at 100

Launch once with every effect at 0, and once at 100 (the defaults):
`-- --set=access.screen_shake=0 --set=access.flash=0 --set=access.hitstop=0`

| ✓ | Setting | At 0 | At 100 |
|---|---|---|---|
| [ ] | Screen shake (`access.screen_shake`) | No shake on heavy hits or the super | Shakes |
| [ ] | Flash (`access.flash`) | No flash on the super or a parry | Flashes |
| [ ] | Hit-stop (`access.hitstop`) | Hits don't freeze | Hits freeze briefly |
| [ ] | Blood FULL (`content.blood=FULL`) | | Full blood and floor marks |
| [ ] | Blood REDUCED (`content.blood=REDUCED`) | | Fewer drops |
| [ ] | Blood OFF (`content.blood=OFF`) | | No blood, sparks only |

## 4. Your sign-off on the feel

- [ ] The fight feels right overall: weight, speed, hit-stop, juggles, grabs, the camera.

Notes on numbers to retune (move data and `sim_config.tres` only; each change goes in the audit log):

| Number | Now | Should be | Why |
|---|---|---|---|
| | | | |

**Sign-off**: ________ (name and date)
