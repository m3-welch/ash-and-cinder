# U2 Movement and Combat Core: NFR Requirements

**Unit**: U2 Movement and Combat Core (fighter, state machine, input buffer, hit resolution, meter, effects, camera follow, placeholder audio)
**Sources**: U2 functional design, `u2-combat-core-nfr-requirements-plan.md` (Q1 to Q6), U1 NFR requirements (inherited in full), `requirements.md` (NFR-PRF, NFR-ACC, NFR-RATE, NFR-TST)

Every U1 requirement still applies: 60 fps locked on Deck (U1-NFR-PRF-01), sim tick under 4 ms (PRF-02), input applied in the same frame (PRF-04), 1.5 GB memory (PRF-06), determinism (DET-01 to 05), no errors in normal play (REL-04), strict typing and lint (MNT-01 to 05), tests in CI (TST-01 to 05). This document only adds what U2 owns.

Each requirement has an ID (`U2-NFR-<area>-NN`), a target and how it is checked. "Deck" means a Steam Deck running the Linux export in handheld mode at 1280x800.

---

## 1. Performance

| ID | Requirement | Target | How it is checked | Traces |
|---|---|---|---|---|
| U2-NFR-PRF-01 | View cost (Q1) | Drawing the fight (WorldView, shadows, FxView, flash, CameraView, gauges, AudioView dispatch) takes **3 ms or less** per frame at worst on Deck during the stress scene | A view-time line added to the debug overlay and the F9 frame-time CSV; checked on the Deck at the playtest gate | NFR-PRF-01 |
| U2-NFR-PRF-02 | Sim tick with combat | The U1 tick budget holds with combat: **under 4 ms** at worst on Deck, and a median **under 2 ms** for the U2 stress scene on the CI runner | U1's headless tick benchmark, switched to the U2 stress scene | U1-NFR-PRF-02 |
| U2-NFR-PRF-03 | Stress scene (Q2) | Replaces U1's synthetic scene: **4 stand-in fighters** driven by scripted inputs (attacking, grabbing, supers, team attacks) and **40 dummies in attack mode**, every effect setting at maximum (shake, flash, hit-stop 100 %, blood FULL). Used until the real worst case exists after U6 | Scene file in `data/stages/`; the benchmark and the Deck capture both use it | U1 worst-case run |
| U2-NFR-PRF-04 | No allocation during play | Effects and sounds come from fixed pools (32 sparks, 128 blood drops, 16 floor marks, 12 sound players). A full pool reuses its oldest object. No nodes are created or freed during a fight; the sim adds no new objects per tick | Test: node count is the same before and after 600 ticks of the stress scene; review of sim hot paths | PAT-PRF-03 (U1) |
| U2-NFR-PRF-05 | Response to input | A press that is allowed acts in the tick it arrives (BR-BUF-04); its first visible change is on the next drawn frame | Test (same tick); manual check with the overlay's input display | NFR-PRF-03 |
| U2-NFR-PRF-06 | Sound timing | A sound for an event starts in the frame that event is drawn | Test: AudioView plays during the same `_process` call that receives the event | US-13 |
| U2-NFR-PRF-07 | Memory added | U2 adds **50 MB or less** to resident memory (placeholder sounds and pools) | U1 memory monitor, compared with the U1 figure in the code summary | U1-NFR-PRF-06 |

---

## 2. Determinism

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U2-NFR-DET-01 | Combat in the state hash | Fighters, moves, timers, input buffers, hit registries, grab links, meter, dummy modes and the camera are all part of the snapshot and the state hash | P18 (snapshot round-trip and same-input property) |
| U2-NFR-DET-02 | Combat golden replay | A second golden replay, `tests/golden/u2_combat.replay.json`: 2 players and 2 dummies over at least 1200 ticks, using every move, the grab and throw, a juggle to the cap, a parry, a super and a team attack. Its hashes match on CI and on the Deck. U1's golden replay stays | CI on every push; manual Deck run at the gate |
| U2-NFR-DET-03 | Effects match in replays (Q4) | Effect randomness (drop paths, spark shapes) uses a view-only random generator seeded from each event's data (tick, ids, hit index). The same replay draws the same effects. The view generator is never the simulation's `rng` | Test: two runs of the same replay produce the same list of effect spawns; the sim purity check still forbids view code in `sim/` |
| U2-NFR-DET-04 | Effects never change the sim | The state hash is identical with every effect setting at 0 and at 100 (BR-FX-06) | Test running the combat replay under both settings |
| U2-NFR-DET-05 | Settings in the sim | `rules.friendly_fire`, `rules.hitstop_pct` and per-player assists reach the simulation only through `set_rules` and `set_player_assists`, from the next tick (U1 BR-SET-04), and are recorded in replays | Test; the replay format includes rule changes |

---

## 3. Reliability

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U2-NFR-REL-01 | Move data is checked | Every `MoveDef` and `FighterKit` is validated when loaded: start-up at least 1 tick, cancel and invulnerable windows inside the move, hitboxes inside the active frames, sizes above zero, string links without loops. A bad file fails the test suite, not the game | A data validation test over every file in `data/` |
| U2-NFR-REL-02 | No stuck fighters | No state can trap a fighter; with neutral input every fighter returns to `IDLE` (P20). Grabs always end (P23); juggles always end (P13) | Property tests |
| U2-NFR-REL-03 | No errors under stress | 5 minutes of the stress scene print no engine errors or warnings, and no pool reports a fault | Headless smoke run on CI (U1-NFR-REL-04), now using the U2 stress scene |

---

## 4. Maintainability

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U2-NFR-MNT-01 | Moves are data | Every move, kit and combat number lives in `.tres` data or `SimConfig`, so U3, U4 and U6 add fighters by adding data, not code | Review; the stand-in's kit is a data file |
| U2-NFR-MNT-02 | Sim purity extends to combat | The new combat systems live under `core/sim/` and pass U1's purity check (integers only, no nodes, no clocks) | CI check script |
| U2-NFR-MNT-03 | View stays read-only | View and audio code only read `WorldState` and events | Review; U2-NFR-DET-04 test |

---

## 5. Testing

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U2-NFR-TST-01 | Property tests (PBT-02, 03, 07, 08) | P12 to P23 each have a property test with domain generators (fighter states, move sequences, input streams, hit sequences, meter operations, assist and friendly-fire combinations). Seeds are printed and failures shrink | PbtLib output; CI log |
| U2-NFR-TST-02 | Suite time (Q5) | The whole suite still finishes in **under 2 minutes** on CI. Properties that run whole fights (P13, P15, P16, P18, P20, P23) use **30 cases** per push; the others keep 100 | CI timing |
| U2-NFR-TST-03 | Nightly deep run (Q5) | A scheduled CI job runs **every** property **1000 times** each night, with the seed logged; a failure is reported like any CI failure | `.github/workflows/nightly.yml` |
| U2-NFR-TST-04 | Example tests | Every business rule marked **T** in `business-rules.md` has at least one example test with fixed inputs and expected values | Test files mirror `core/sim/` and `core/view/` |
| U2-NFR-TST-05 | Playtest build | A Linux playtest build with the U2 debug keys (F4 to F7) is produced at the unit end | CI export job on the `u2-done` tag |

---

## 6. Usability and Accessibility

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U2-NFR-USE-01 | Readable with effects off | With shake, flash and hit-stop at 0 and blood OFF, every hit still shows a spark, plays its sound and has knockback (BR-FX-04) | Gate checklist; a test that sparks and sounds are spawned at every setting |
| U2-NFR-USE-02 | Settings apply at once | Shake, flash and blood changes apply from the next hit; hit-stop and assist changes from the next tick | Tests |
| U2-NFR-USE-03 | Not colour alone | Players are labelled P1 to P4, meter segments are solid or outlined, dummy modes are shown by letter | Review at the gate |
| U2-NFR-USE-04 | Assists are private | Nothing on screen marks a player who uses assists (US-36) | Review |

---

## 7. Rating

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U2-NFR-RATE-01 | Blood within the target rating | Blood is drops and short-lived floor marks only; no gore or dismemberment (NFR-RATE-01, BR-FX-05) | Gate review |

---

## 8. Playtest Gate (Q6)

U2 passes its gate on the Deck when all of these are done and recorded in the code summary:

1. **Every combat rule tried** with the debug keys: walking and depth, jumping, the light string and its reset, heavy and launcher, air attacks, grab (chord, whiff, strikes, all four throws, break), juggle to the cap, knockdown and getting up, dodge (with and without a direction, cooldown), block, parry (including the WIDE and WIDEST assists), super armour, super (ready and not ready), team attack (with 2 players, and refused with 1), friendly fire on and off, damage assist, simplified combos, hold instead of mash.
2. **Stress scene within budget**: frame pacing per U1-NFR-PRF-01, view time per U2-NFR-PRF-01, captured with F9.
3. **Every effect setting at 0 and at 100**: shake, flash, hit-stop, and blood FULL, REDUCED and OFF.
4. **Your sign-off on the feel**, with notes on any numbers to retune. Retuned numbers change data only and are recorded in the audit log.

---

## 9. Categories that do not apply

| Category | Why not |
|---|---|
| Scalability | Local game; entity counts are covered by the stress scene (PRF-03) |
| Availability | Offline; no service |
| Security | U2 adds no data files, save fields or network use; the save format is unchanged |

---

## 10. Extension compliance (this stage)

| Rule | Status | Notes |
|---|---|---|
| PBT-09 Framework selection (blocking) | Compliant | PbtLib on gdUnit4, unchanged from U1 (`tech-stack-decisions.md`) |
| PBT-08 Shrinking and reproducibility (blocking) | Compliant (requirement set) | U2-NFR-TST-01 and TST-03: seeds printed and logged, shrinking on, nightly runs log seeds. Verified in code generation |
| PBT-07 Generator quality (blocking) | Compliant (requirement set) | New domain generators required for fighter states, move sequences, hit sequences, meter operations and assist combinations (U2-NFR-TST-01). Verified in code generation |
| PBT-02, PBT-03 (blocking) | N/A at this stage | Properties identified in functional design (P12 to P23); tests are written in code generation |
| Other PBT rules (advisory) | Noted | PBT-10 reflected in U2-NFR-TST-04 |
| Security, Resiliency extensions | Disabled | Skipped as configured |
