# Unit of Work: Story Map

Each slice story has one **primary unit**, where it is completed and its acceptance criteria are checked. Some stories have **contributing units** that build part of them earlier or later.

## By Unit

### U1 Foundation (2 primary)
| Story | Priority | Notes |
|---|---|---|
| US-30 Play with a gamepad, Steam Deck or keyboard | Must | |
| US-39 Crisp pixel art on every screen | Must | Native resolution decided here |
| *Contributes to:* US-31 (rebinding logic), US-35 (hold-instead-of-mash), US-15 (fixed tick), US-38 (frame-time readout, tick benchmark), US-41 (settings persistence) | | |

### U2 Movement and Combat Core (15 primary)
| Story | Priority | Notes |
|---|---|---|
| US-04 Belt-scroller movement in depth | Must | |
| US-05 Jumping | Must | The Brute exception is completed in U3 |
| US-07 Basic attack set | Must | |
| US-08 Grab and throw | Should | |
| US-09 Launch and juggle | Should | |
| US-10 Dodge or roll | Must | The Brute sidestep is completed in U3 |
| US-11 Super meter and super moves | Must | Class supers are completed in U3 |
| US-12 Team attack | Should | Tested with a debug join; the real join comes in U5 |
| US-13 Heavy, bloody hits | Must | |
| US-14 No friendly fire by default | Should | |
| US-15 Responsive, buffered inputs | Must | |
| US-33 Control screen shake, flashes and hit-stop | Must | Settings work here; the menu comes in U7 |
| US-35 Hold instead of mash, and simplified combos | Should | The input side is built in U1 |
| US-36 Assists for each player | Should | |
| US-37 Reduce or turn off blood | Should | |

### U3 The Four Champions (5 primary)
| Story | Priority | Notes |
|---|---|---|
| US-16 The Knight | Must | |
| US-17 The Duelist | Must | |
| US-18 The Brute | Must | |
| US-19 The Archer | Must | |
| US-34 Never rely on colour alone | Must | The player-marker part; enemy warnings are added in U4 and U6 |

### U4 Enemies and Group Behaviour (4 primary)
| Story | Priority | Notes |
|---|---|---|
| US-20 Possessed villagers | Must | |
| US-21 Lesser demons | Must | |
| US-22 Enemies attack in a group, not all at once | Must | |
| US-23 Fights scale with the number of players | Must | |

### U5 Co-op Flow and the Plague Village (9 primary)
| Story | Priority | Notes |
|---|---|---|
| US-02 Join and choose a class | Must | |
| US-03 Drop in and drop out at checkpoints | Should | |
| US-06 Shared camera and fight zones | Must | Camera following is built in U2 |
| US-24 Fight through the plague village | Must | Up to the church doors; the boss is added in U6 |
| US-25 Story told through the world | Should | Story lines need your approval |
| US-27 Downed and revived | Must | |
| US-28 Checkpoints and unlimited retries | Must | |
| US-29 Level up during the stage | Should | |
| US-32 Readable subtitles and text | Must | |

### U6 The Possessed Priest (1 primary)
| Story | Priority | Notes |
|---|---|---|
| US-26 Defeat the possessed priest | Must | Also completes the boss part of US-34 |

### U7 Front End, Settings, Saving and Performance (5 primary)
| Story | Priority | Notes |
|---|---|---|
| US-01 Start the game | Must | |
| US-31 Remap controls for each player | Must | The remapping menu; the logic is built in U1 |
| US-38 Smooth 60 fps on Steam Deck | Must | Checked every unit; final pass here |
| US-40 Pause, settings and stopping mid-stage | Should | |
| US-41 Stage clear, and progress saved | Must | |

## Totals

| Unit | Primary stories | Must | Should |
|---|---|---|---|
| U1 Foundation | 2 | 2 | 0 |
| U2 Combat core | 15 | 8 | 7 |
| U3 Champions | 5 | 5 | 0 |
| U4 Enemies | 4 | 4 | 0 |
| U5 Co-op and stage | 9 | 6 | 3 |
| U6 Boss | 1 | 1 | 0 |
| U7 Front end | 5 | 4 | 1 |
| **Total** | **41** | **30** | **11** |

**Validation**: All 41 slice stories are assigned to exactly one primary unit. U2 is the largest unit by story count, but its stories are small, closely related combat mechanics that are best tuned together. If its playtest gate becomes too heavy, the Should stories (US-08, 09, 12, 14, 35, 36, 37) can move to a follow-up pass.
