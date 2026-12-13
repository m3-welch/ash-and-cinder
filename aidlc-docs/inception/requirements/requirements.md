# Requirements: Ash and Cinder

**Stage**: INCEPTION - Requirements Analysis
**Depth**: Comprehensive
**Sources**: `requirement-verification-questions.md` (Q1 to Q31), `requirement-clarification-questions.md` (C1 to C7), and the initial request in `audit.md`

Each requirement cites the answer it comes from: `Qn` is a main question and `Cn` is a clarification question. Requirements marked **[Slice]** must be in the vertical slice. Requirements marked **[Full]** are for the full game and only shape the slice's architecture.

---

## 1. Intent Analysis

| Item | Value |
|---|---|
| User request | A medieval, pixel-art, side-scrolling beat 'em up in the genre of the modern arcade revivals, with four classes and a chapter-based story |
| Request type | New project (greenfield) |
| Scope | System-wide: a complete game, delivered first as a vertical slice |
| Complexity | Complex: real-time combat, 4-player local co-op, AI enemies, content pipeline, a game built to prove a process |
| Clarity after questions | Clear for the slice. The open design items are listed in section 9 |

---

## 2. Product Vision

**Ash and Cinder** is a dark-fantasy, medieval belt-scrolling beat 'em up for up to four players. A Usurper has overthrown the King and opened a portal to Hell. The King's champions survive his attempt to kill them and fight back across the realm, through mercenary-held woods, demon-infested villages and finally the castle itself.

### 2.1 Unique selling points

1. **The only dark, serious medieval beat 'em up in the modern revival wave.** The game stands out from the recent arcade-revival beat 'em ups by pairing a medieval setting with a grim tone.
2. **A serious and dark story**, where most entries in the genre are light-hearted. This supports USP 1.
3. **(Non-functional) The human-steering thesis.** Building the game with AI-DLC proves that proper human direction is what separates a good game from "AI slop".

> **Revision history (USP 1):** Originally stated as "the only medieval themed game in the genre". The AI noted earlier medieval and fantasy beat 'em ups (Capcom's *Knights of the Round* (1991), *Golden Axe*, *The King of Dragons*, *Castle Crashers*) and suggested the narrower wording above. The user approved the change during Requirements Analysis review (see `audit.md`).

### 2.2 Project goal (Q1)

The game starts as a public proof of the AI-DLC thesis, in the form of a polished demo, and grows into a commercial release if the proof succeeds. The vertical slice is therefore built to production standards (architecture, testing, performance) even where its content is placeholder.

---

## 3. Scope

### 3.1 Vertical slice: this AI-DLC Construction pass (Q2, C2, C3)

- **One complete stage from Act 2** (suburbs and villages), with possessed villagers, lesser demons and a stage boss
- **All four classes playable**: Knight, Duelist, Brute and Archer
- **Local co-op for 1 to 4 players**
- Story mode flow for that stage only, told through the environment and short dialogue
- Checkpoints, light progression, accessibility settings, remappable gamepad-first input
- Art and audio: assets you generate with AI tools and approve where available; licensed medieval asset packs elsewhere (see section 6)

### 3.2 Out of scope for the slice (planned for the full game)

- The Prologue, Act 1, the rest of Act 2, and Act 3 including the Usurper fight [Full]
- Arcade mode [Full]
- Online co-op [Full, later than launch]
- Windows build (a bonus target; see NFR-PLAT)
- Translations (the slice is translation-ready only)

---

## 4. Functional Requirements

### 4.1 Movement and play space

| ID | Requirement | Source |
|---|---|---|
| FR-MOV-01 | **[Slice]** Belt-scroller movement: characters move left and right along the stage, and up and down in depth across a walkable floor band. Depth ordering (which sprite draws in front) follows each character's floor position. | Q7 |
| FR-MOV-02 | **[Slice]** Attacks only connect when the attacker and target are within a depth tolerance of each other, as well as overlapping horizontally. Jumps and airborne states track height separately from floor depth. | Q7 |
| FR-MOV-03 | **[Slice]** The camera scrolls with the players and locks into fight zones ("arenas") until each enemy wave is cleared. In co-op, the camera keeps every player on screen. | Q7, Q12 |

### 4.2 Combat (Q9: the modern genre standard plus selected tactical elements, with no armour breaking)

| ID | Requirement | Source |
|---|---|---|
| FR-CMB-01 | **[Slice]** Each class has a light-attack combo string, a heavy attack, air attacks, a grab or throw, and launch-and-juggle interactions. **Exception:** the Brute cannot jump, so has no air attacks; it has a ground-based upward halberd attack instead (FR-CLS-03). | Q9, Brute review |
| FR-CMB-02 | **[Slice]** Every class except the Brute has a dodge or roll. The Brute has a short, slow sidestep in depth only, with no invulnerability (FR-CLS-03). | Q9, C5, Brute review |
| FR-CMB-03 | **[Slice]** Defensive tools differ by class (see FR-CLS): for example, the Knight blocks, the Duelist parries, the Brute takes hits without flinching (super armour) and the Archer only dodges. | C5 |
| FR-CMB-04 | **[Slice]** A super meter fills from dealing and taking damage, and spends on class super moves. | Q9 |
| FR-CMB-05 | **[Slice]** A cooperative team attack can be triggered when two or more players have enough meter. | Q9, Q12 |
| FR-CMB-06 | **[Slice]** Armour never breaks: armour is not damaged or removed, as a mechanic or a visual. | Q9 |
| FR-CMB-07 | **[Slice]** No world weapons or throwable objects can be picked up. Each class uses only its own fixed kit. | Q10 |
| FR-CMB-08 | **[Slice]** Hits feel heavy and weighty, using hit-stop, knockback, hit sparks and blood effects (see NFR-RATE). | Q9, Q16 |
| FR-CMB-09 | **[Slice]** Friendly fire is configurable and off by default. | Assumption: genre convention; to confirm in design |

### 4.3 Classes (Q8, C5)

| ID | Class | Stat profile | Weapon(s) | Defensive identity (proposed, from C5) |
|---|---|---|---|---|
| FR-CLS-01 | **Knight** | Balanced | Longsword | Held block |
| FR-CLS-02 | **Duelist** | High speed, strong dodging | Rapier | Timed parry, plus a longer or faster dodge than other classes |
| FR-CLS-03 | **Brute** | High HP pool | Halberd | **Never flinches** from ordinary hits; only specific heavy enemy or boss attacks can stagger or knock them down. **Cannot jump.** Avoids attacks by moving in depth or with a short, slow depth-only sidestep (no invulnerability), or tanks them with high health. An upward halberd attack hits airborne enemies, and lets the Brute launch and juggle from the ground. |
| FR-CLS-04 | **Archer** | Low HP pool | Bow (ranged focus), plus an emergency close-range dagger | Dodge only |

> **Revision history (Brute, during User Stories review):** Weapon fixed to the halberd (was "halberd and/or warhammer"). The Brute cannot jump; it has a slow depth-only sidestep in place of the dodge or roll; it never flinches from ordinary hits (was "super armour on heavy attacks only"); and it has an upward halberd attack against airborne enemies. Decided by the user (see `audit.md`).

- FR-CLS-05 **[Slice]**: The Archer's ranged attacks follow the depth rules in FR-MOV-02. Arrows only hit enemies within the depth tolerance.
- FR-CLS-06 **[Slice]**: Each class's numbers (HP, speed, damage, frame data) live in data files, not in code, so they can be balanced without code changes.
- FR-CLS-07 **[Slice]**: Each class can be chosen by only one player at a time; the four players are always the four classes. *(Assumption from "one per class" and the fixed cast of four champions; to confirm.)*

### 4.4 Progression (Q11)

| ID | Requirement | Source |
|---|---|---|
| FR-PRG-01 | **[Slice]** Light progression: characters earn experience, level up, and unlock moves and extra maximum health. | Q11 |
| FR-PRG-02 | **[Slice]** The slice starts characters at the level they would plausibly have reached by Act 2, and shows at least one level-up during the stage. | Q11, C2 |
| FR-PRG-03 | **[Full]** Progression is saved per character between sessions. | Q11 |

### 4.5 Enemies and bosses

| ID | Requirement | Source |
|---|---|---|
| FR-ENM-01 | **[Slice]** Act 2 enemy roster: at least 3 possessed-villager types and at least 2 lesser-demon types, each with a different behaviour (for example a swarmer, a ranged attacker, a heavy or blocker). | Q17, C2 |
| FR-ENM-02 | **[Slice]** Enemy AI coordinates in groups, using attack tokens so only a few enemies attack at once, and it scales with the number of players. | Q12, genre convention |
| FR-ENM-03 | **[Slice]** One stage boss with multiple phases, fitting Act 2's theme (the boss's identity is an open item, section 9). | Q2, C2 |
| FR-ENM-04 | **[Full]** Escalation across acts: human mercenaries and rogues (Act 1), possessed villagers and lesser demons (Act 2), and demonic monstrosities and the Usurper (Act 3). | Q17 |

### 4.6 Story and narrative (Q15 to Q19, C1, C6)

| ID | Requirement | Source |
|---|---|---|
| FR-STY-01 | The setting is dark fantasy: demons summoned from Hell openly exist in a grim medieval world. | Q15 |
| FR-STY-02 | The heroes are the King's sworn guard and champions, who failed to stop the coup. | C1 |
| FR-STY-03 | One fixed story, the same whichever classes are played. | Q19 |
| FR-STY-04 | **[Slice]** Storytelling is minimal and environmental: told through the stage, short dialogue and lines spoken during play, with no long cutscenes. | Q18 |
| FR-STY-05 | **[Full]** The prologue is a playable "civil war" sequence: the players fight through a castle that demons are overrunning, reach the King, and then a short in-engine scene plays (the Usurper's coup, the portal to Hell and the blast into the river). | C6, Q17 |
| FR-STY-06 | **[Full]** Structure: the Prologue, then Act 1 (woods and river), Act 2 (suburbs and villages), Act 3 (castle and keep, ending in the Usurper fight). | Q17 |
| FR-STY-07 | All story text and dialogue are drafted by AI and only go into the game after your explicit approval (see NFR-THS-03). | Q23 |

### 4.7 Game modes, failure and flow

| ID | Requirement | Source |
|---|---|---|
| FR-MOD-01 | **[Slice]** Story mode, covering the slice stage. | Q14 |
| FR-MOD-02 | **[Full]** Arcade mode: one run, with high scores. | Q14 |
| FR-FAIL-01 | **[Slice]** Checkpoints within the stage and unlimited retries; failure costs time, not progress. | Q13 |
| FR-FAIL-02 | **[Slice]** In co-op, a downed player can be revived by teammates. A full-party wipe returns everyone to the last checkpoint. *(Assumption; to confirm in design.)* | Q12, Q13 |

### 4.8 Co-op and players (Q12)

| ID | Requirement | Source |
|---|---|---|
| FR-COP-01 | **[Slice]** Local co-op for 1 to 4 players on one machine, with one controller per player. | Q12 |
| FR-COP-02 | **[Slice]** Players can join and leave mid-stage (drop-in, drop-out) at checkpoints. *(Assumption: genre convention; to confirm.)* | Q12 |
| FR-COP-03 | **[Full]** The architecture must not block online co-op later. Game state is simulated deterministically and driven by inputs, and kept separate from rendering (see NFR-MNT-02). | Q12 |

### 4.9 Menus, settings and saving

| ID | Requirement | Source |
|---|---|---|
| FR-UI-01 | **[Slice]** Title screen, player join and class select, pause menu, settings, and a stage-complete screen. | Implied |
| FR-UI-02 | **[Slice]** Settings cover controls, audio, video and accessibility (section 5.4). | Q25, Q26 |
| FR-SAV-01 | **[Slice]** Settings and progression are saved locally as a versioned file. | Q11 |

---

## 5. Non-Functional Requirements

### 5.1 Platform and technology

| ID | Requirement | Source |
|---|---|---|
| NFR-PLAT-01 | Primary targets: **Linux and Steam Deck**. Windows is a bonus target. | Q3 |
| NFR-PLAT-02 | Engine: **Godot 4**, on the latest stable 4.x release when Construction starts. Godot exports natively to Linux. | Q4 |
| NFR-PLAT-03 | The architecture must not prevent console ports later. *(Inferred from the commercial goal in Q1; nothing console-specific is built now.)* | Q1 |

### 5.2 Performance (Q24)

| ID | Requirement |
|---|---|
| NFR-PRF-01 | A locked 60 fps on modest hardware, measured on Steam Deck (or an equivalent integrated GPU), with 4 players and the largest enemy wave in the slice on screen. |
| NFR-PRF-02 | Game logic runs at a fixed 60 Hz tick, so timing-based combat (parries, hit-stop, frame data) is the same on every machine. |
| NFR-PRF-03 | Input latency is kept low. No more than one frame of buffering is added beyond what the engine requires. |

### 5.3 Input (Q25)

| ID | Requirement |
|---|---|
| NFR-INP-01 | Gamepad first. Steam Deck's built-in controls work with no setup. |
| NFR-INP-02 | Full keyboard support. At least one keyboard player can play next to gamepad players. |
| NFR-INP-03 | All controls can be remapped, separately for each player. |
| NFR-INP-04 | Combat inputs are buffered, so combos and parries can be entered slightly early. |

### 5.4 Accessibility: essential from the start (Q26)

| ID | Requirement |
|---|---|
| NFR-ACC-01 | Subtitles for all dialogue and lines spoken during play, with adjustable size and background. |
| NFR-ACC-02 | Toggles or sliders for screen shake, flashes and hit-stop intensity. |
| NFR-ACC-03 | Colour-blind-safe readability: player identity and enemy attack warnings are never shown by colour alone. |
| NFR-ACC-04 | Hold instead of mash, and an optional auto-combo or simplified input mode. |
| NFR-ACC-05 | Difficulty assists that can be set per player (for example damage taken and parry window). |
| NFR-ACC-06 | Full control remapping (shared with NFR-INP-03). Menus can be navigated with any supported input. |

### 5.5 Content rating and tone (Q16)

| ID | Requirement |
|---|---|
| NFR-RATE-01 | Target rating: about 16+ (PEGI 16 / ESRB M is likely). Blood is allowed; graphic gore and dismemberment are not. |
| NFR-RATE-02 | Blood effects can be reduced or turned off in settings. *(Assumption; helps with ratings and accessibility.)* |

### 5.6 Visual presentation

| ID | Requirement | Source |
|---|---|---|
| NFR-VIS-01 | Native resolution of **384x216 or 480x270**, chosen in design. Pixel-perfect scaling with no smoothing. 384x216 scales by a whole number 3x on Steam Deck (1152x648) and 5x at 1080p. 480x270 scales by a whole number 4x at 1080p but only 2x on Steam Deck. | Q21 |
| NFR-VIS-02 | Visual style: 2 to 3 style references are produced for you to choose from before the art direction is fixed. | Q20 |

### 5.7 Localisation (Q27)

| ID | Requirement |
|---|---|
| NFR-L10N-01 | English only for now, but all player-facing text lives in translation tables (Godot's translation system), never hard-coded. |
| NFR-L10N-02 | UI layouts leave room for longer translated text. Text drawn inside images is avoided. |

### 5.8 Testing and quality (Q28, PBT extension)

| ID | Requirement |
|---|---|
| NFR-TST-01 | Automated tests cover game rules and systems: damage and stat maths, hit detection and depth rules, combo and state machines, enemy decisions, progression and save files. |
| NFR-TST-02 | A headless Godot test run happens on every change, in the cloud (CI). |
| NFR-TST-03 | Game feel is judged by you through playtesting; automated tests do not stand in for it. |
| NFR-TST-04 | **PBT extension (Partial)**: rules PBT-02 (round-trip), PBT-03 (invariants), PBT-07 (generators), PBT-08 (shrinking and reproducibility) and PBT-09 (framework choice) are blocking. The other PBT rules are advisory. |

### 5.9 Maintainability

| ID | Requirement |
|---|---|
| NFR-MNT-01 | Game data (classes, enemies, waves, levels, text) is kept apart from code, and can be edited without changing code. |
| NFR-MNT-02 | Game rules are kept separate from rendering and audio, so the rules can be tested headless and online co-op can be added later. |
| NFR-MNT-03 | Every source file is text and can be reviewed (Godot `.tscn`/`.tres`/GDScript), so AI-produced changes can be checked and steered. |

### 5.10 The human-steering thesis (USP 3; Q22, Q23)

| ID | Requirement |
|---|---|
| NFR-THS-01 | The full AI-DLC record (audit log, question files, answers, approvals and plans) is kept in the repository and will be made public. |
| NFR-THS-02 | Every human decision is recorded word for word in `aidlc-docs/audit.md` with a timestamp. |
| NFR-THS-03 | All content may be drafted by AI, but nothing ships without your explicit review and approval. Approval of each asset or content item is tracked, so the record can show it. |

---

## 6. Art and Audio Pipeline (Q5, Q6, C4)

| ID | Requirement |
|---|---|
| PIPE-01 | You generate art and audio with AI tools of your choice. Claude writes the specifications and prompts (sprite sizes, animation frame lists, palettes, sound lists) and brings approved assets into the game. |
| PIPE-02 | Licensed medieval pixel-art asset packs stand in until approved assets exist. Each asset's licence is recorded. |
| PIPE-03 | An asset manifest tracks every asset's source (asset pack, AI-tool generated, or hand-made), its licence, its approval status and the date it was approved. This supports NFR-THS-03. |
| PIPE-04 | Asset formats and naming follow conventions fixed in design, so a stand-in can be swapped for a final asset without code changes. |

> **Note for the commercial goal:** Check the commercial terms of whichever AI image and audio tools you use, and Steam's disclosure rules for AI-generated content, before release. The asset manifest (PIPE-03) gives you the record those disclosures need.

---

## 7. AI-DLC Extension Configuration

| Extension | Enabled | Rationale |
|---|---|---|
| Security Baseline | No | Offline local game. Revisit when online co-op is designed. |
| Resiliency Baseline | No | Aimed at cloud workloads; not applicable. |
| Property-Based Testing | Partial | Suits combat maths, state rules and save files. |

---

## 8. Assumptions (items 1 to 5 confirmed by the user during User Stories planning; see `story-generation-plan.md` Q9 and Clarification 1)

1. Friendly fire is off by default and can be configured (FR-CMB-09).
2. The four players are always the four different classes (FR-CLS-07).
3. Downed players can be revived, and a full-party wipe returns everyone to the last checkpoint (FR-FAIL-02).
4. Players can drop in and drop out at checkpoints (FR-COP-02).
5. Blood can be reduced or turned off (NFR-RATE-02).
6. (Not yet confirmed) The per-class defensive identities in FR-CLS-01 to 04 were proposed in C5 and you selected that option. Exact move lists are set in Functional Design.

## 9. Open Items (for later stages, not blocking)

| Item | Resolved in |
|---|---|
| Native resolution: 384x216 or 480x270 | Functional Design / NFR Design |
| Visual style: 2 to 3 references to choose from | Before art direction is fixed in Construction |
| ~~The Act 2 slice stage's setting and the boss's identity~~ Resolved: a plague village; the boss is the possessed village priest (`story-generation-plan.md` Q10, Q11) | User Stories |
| Each class's full move list and frame data | Functional Design |
| The specific asset packs to use as stand-ins | Code Generation planning |
| CI provider (for example GitHub Actions) | Workflow Planning / Build and Test |

## 10. Key Risks

| Risk | Mitigation |
|---|---|
| Combat feel is the core of the genre and cannot be tested automatically | Short loops in which you playtest; feel numbers kept in data files for fast tuning (NFR-MNT-01) |
| Art consistency across AI-generated assets | Fixed style references, palettes and sprite specifications (PIPE-01) before generating at volume |
| Four players plus large waves on Steam Deck | Performance budget measured on Steam Deck from the first playable build (NFR-PRF-01) |
| Scope creep beyond the slice | Strict slice boundary (section 3); full-game items tagged [Full] |
