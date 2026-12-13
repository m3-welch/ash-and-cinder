# Personas: Ash and Cinder

**Source**: `story-generation-plan.md` Q1 (these four personas chosen), Q2 (no Director persona)

Each persona lists the requirements it depends on most. Use the personas to settle trade-offs. For example, when readability with four players on screen conflicts with spectacle, the Couch Co-op Group and the Steam Deck Player win.

---

## P1: The Solo Player

| | |
|---|---|
| **Who** | Plays alone, usually in longer evening sessions on a PC or a docked Steam Deck. Likes story-driven action games and has played a few beat 'em ups. |
| **Goals** | Experience the dark story properly; feel powerful but threatened; master one class, then try the others. |
| **Frustrations** | Fights tuned only for four players (too many enemies, too spongy); a story that only makes sense in co-op; losing a lot of progress after one mistake. |
| **Play context** | One controller (or keyboard). Picks one class at class select (FR-CLS-07). |
| **Depends most on** | FR-ENM-02 (enemy scaling), FR-FAIL-01 (checkpoints), FR-STY-03 and FR-STY-04 (story), FR-PRG-01 (progression), FR-CLS-01 to 04 (class depth) |

## P2: The Couch Co-op Group

| | |
|---|---|
| **Who** | 2 to 4 friends or family members on one sofa, of mixed skill: often one experienced player and others who rarely play action games. |
| **Goals** | Have fun together quickly; each person has a clear role through their class; big shared moments (team attacks, the boss); nobody gets left behind. |
| **Frustrations** | Losing track of their own character in the chaos; the camera dragging people off screen; a weaker player getting everyone sent back repeatedly; long setup before playing. |
| **Play context** | One controller per player (one may use the keyboard). Players join and leave as people arrive and go home (FR-COP-02). |
| **Depends most on** | FR-COP-01 and 02 (co-op), FR-MOV-03 (shared camera), FR-CMB-05 (team attack), FR-CMB-09 (no friendly fire), FR-FAIL-02 (revive), NFR-ACC-03 (telling players apart), NFR-ACC-05 (per-player assists) |

## P3: The Steam Deck Handheld Player

| | |
|---|---|
| **Who** | Plays mostly in handheld mode, in short sessions (commuting, in bed, between other things). Sometimes docks for co-op. |
| **Goals** | Pick up and play in seconds; a smooth, steady frame rate; everything readable on a 7-inch screen; sleep the device mid-stage and carry on later. |
| **Frustrations** | Frame drops in big fights; tiny text and effects; controls that need setting up; having to replay long stretches after stopping. |
| **Play context** | Steam Deck's built-in controls, at the native 1280x800 screen. Battery and heat matter. |
| **Depends most on** | NFR-PLAT-01 (Steam Deck first), NFR-PRF-01 (locked 60 fps), NFR-INP-01 (built-in controls), NFR-VIS-01 (pixel-perfect scaling), FR-FAIL-01 (checkpoints) |

## P4: The Player with Accessibility Needs

| | |
|---|---|
| **Who** | Wants to play the full game but has motor, visual or photosensitivity needs: for example limited hand strength or dexterity, colour-vision deficiency, low vision, or sensitivity to flashing and screen shake. They may be any of the other personas too. |
| **Goals** | Finish the story with the same experience as everyone else; adjust the game to their needs without being singled out in co-op. |
| **Frustrations** | Rapid button-mashing; information shown only by colour; unavoidable flashes and shaking; small subtitles; difficulty only being set for the whole group. |
| **Play context** | Any device, often with remapped or adaptive controllers. |
| **Depends most on** | NFR-ACC-01 to 06 (all accessibility requirements), NFR-INP-03 (remapping), NFR-RATE-02 (blood toggle) |
