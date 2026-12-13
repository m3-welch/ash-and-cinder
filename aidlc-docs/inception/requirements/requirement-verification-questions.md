# Requirements Verification Questions

**Project**: Ash and Cinder (working title): a medieval, dark-toned, pixel-art, side-scrolling beat 'em up
**Depth**: Comprehensive (new game, system-wide scope, many open design decisions)

## How to answer

Put a letter after each `[Answer]:` tag. If no option fits, choose **X** and write your answer on the same line or the lines below it. You may also add a short note after a letter, for example `[Answer]: B - but only 2 players for the demo`.

Questions 8 and 17 ask you to describe the four classes and the story chapter cycle you already have in mind. Write as much or as little as you like there. Those answers matter more than any other, because this project's third selling point is that the creative direction is yours.

You can also answer in chat instead (for example `Q1: A, Q2: C ...`). I will copy your answers into this file, word for word.

---

## Section 1: Project Goals and Scope

## Question 1
What is the main goal for this project?

A) Commercial release (for example on Steam), so production quality and polish matter

B) Portfolio piece or public proof of the AI-DLC "human steering" thesis; a polished demo is enough

C) Personal or hobby project; learning and enjoyment come first

D) Start as B (a public proof and demo), then grow into A if it goes well

X) Other (please describe after [Answer]: tag below)

[Answer]: D

## Question 2
What should this first pass through AI-DLC Construction deliver?

A) A playable prototype: one short stage, one class, basic enemies and placeholder art, to prove the combat feel

B) A vertical slice: one complete stage with a boss, 2 to 4 classes, near-final art direction and the first story beat

C) A full first chapter: several stages, all four classes, a boss and complete story delivery for that chapter

D) The complete game in one plan (not recommended: too large to steer well in one pass)

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 3
Which platform(s) must the game run on?

A) PC only (Windows, with Linux and Steam Deck as a bonus)

B) PC first, with consoles (Switch, PlayStation, Xbox) planned later

C) Web browser first (easy to share as a demo), then PC

D) PC and mobile

X) Other (please describe after [Answer]: tag below)

[Answer]: A - "1, but linux and steam deck first and pc as a bonus"

## Question 4
Which engine or technology should the game be built with?

A) Godot 4 (free and open source, strong 2D and pixel-art support, text-based scenes that work well with AI-assisted development and with automated tests run in the cloud)

B) Unity (big ecosystem, but its scene files are harder to review in text and its licensing has changed in the past)

C) GameMaker (a long track record with 2D games, but it is less suited to AI-assisted and automated workflows)

D) A web framework such as Phaser with TypeScript (shares easily in a browser; a weaker fit for a premium PC or console release)

E) No preference; recommend one during Workflow Planning based on my other answers

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 5
Who is on the team, and who makes which assets?

A) Solo: I direct and design; AI writes the code; I make or commission the art and audio

B) Solo: I direct and design; AI writes the code and also drafts art and audio, which I then curate and edit

C) I have (or will hire) a pixel artist and/or a composer; AI writes the code

D) A small team; roles still to be decided

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 6
Until final art exists, what should the game use?

A) Simple placeholder shapes and colours made in code, so the work can focus on how the game plays

B) Free or licensed pixel-art asset packs that fit a medieval style, as stand-ins

C) I will supply rough sprites myself as the work goes on

X) Other (please describe after [Answer]: tag below)

[Answer]: B

---

## Section 2: Core Gameplay

## Question 7
How should movement across the play area work?

A) A classic belt-scroller: characters move left, right and up/down in "depth" lanes (as in the games you named)

B) Pure 2D on one plane, with jumping only (closer to a brawler-platformer)

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 8
Describe your four classes. For each one, give whatever you have: name, role, weapon, fighting style, personality and how they fit the story.

If you only have rough ideas, pick A and I will draft four for you to edit. If you have your own, pick X and write them out.

A) Draft four for me to edit, from these archetypes: a heavily armoured knight (slow, high damage, can block); a hunter or archer (range, mobility); a zealot or flagellant monk (high risk, high reward, can hurt themselves for power); a sellsword or rogue (fast combos, dirty tricks)

B) I have names and roles but no mechanics yet (list them after the tag)

X) Other / my own classes (please describe after [Answer]: tag below)

[Answer]: X - "4-Player Class Specs: Knight: Balanced stat block, Longsword combat. Duelist: High speed/dodge capability, Rapier weapons. Brute: High HP pool, heavy Halberd/ Warhammer attacks. Archer: Low HP pool, range-focused bow mechanics + emergency close-range dagger."

## Question 9
How deep should the combat be?

A) Accessible arcade: attack, jump, special and grab, with a few combos per character

B) Modern genre standard: combo strings, air attacks, juggles, a dodge or roll, a super meter and a cooperative team attack

C) Weightier and more tactical: stamina, blocking and parrying, armour that breaks, heavier and slower hits that match the grim tone

D) B as the base, with selected elements of C (for example a parry and armour breaks) to stand apart from other games in the genre

X) Other (please describe after [Answer]: tag below)

[Answer]: D - "4, but no breaking armour"

## Question 10
Should players be able to pick up and use weapons and objects found in the world (for example a dropped axe, a torch or a barrel)?

A) Yes, as a major part of combat

B) Yes, but only a few, used sparingly

C) No; each class has its own fixed kit

X) Other (please describe after [Answer]: tag below)

[Answer]: C

## Question 11
How should characters grow over the course of the game?

A) No progression (pure arcade); skill is the only thing that grows

B) Light progression: characters level up and unlock moves and extra health

C) RPG-lite: skill trees and/or equipment with stats

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 12
What multiplayer support do you want?

A) Single-player only

B) Local co-op for 2 players

C) Local co-op for up to 4 players (one per class)

D) Local co-op for up to 4 players now, with online co-op planned for later

E) Local and online co-op both in the first release

X) Other (please describe after [Answer]: tag below)

[Answer]: D

## Question 13
How should failure and difficulty work?

A) Arcade-style lives and continues

B) Checkpoints within stages and unlimited retries; failure costs time, not progress

C) Selectable difficulty levels, with a harsh mode that matches the dark tone (for example limited lives or permanent consequences)

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 14
Which game modes do you want in the full game (not only this first pass)?

A) Story mode only

B) Story mode plus an arcade mode (one run, high scores)

C) Story mode, arcade mode and a survival or challenge mode

X) Other (please describe after [Answer]: tag below)

[Answer]: B

---

## Section 3: World, Story and Tone

## Question 15
How grounded is the setting?

A) Historical and grounded: no magic; the horror comes from war, plague, faith and human cruelty

B) Low fantasy: mostly grounded, with hints of the supernatural that are never fully confirmed

C) Dark fantasy: open supernatural elements (cursed beings, old gods, monsters) in a grim medieval world

X) Other (please describe after [Answer]: tag below)

[Answer]: C - "3 - my story focuses a lot on demons being summoned from hell"

## Question 16
How explicit should the violence and mature content be (this decides the likely age rating)?

A) Stylised and restrained, around a 12+ rating: the darkness lives in the story and themes, not in gore

B) Violent with blood, around a 16+ rating

C) Brutal and graphic, 18+: gore, dismemberment and disturbing themes

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 17
Describe your "story chapter cycle" in as much detail as you have. For example: does each chapter follow a repeating pattern (such as a season, a cycle of burning and rebuilding, or one deadly sin per chapter)? Roughly how many chapters? What happens at the end?

A) I will describe it after the tag

B) It is very rough; draft two or three options for me to choose from and edit, using what I write after the tag as a seed

X) Other (please describe after [Answer]: tag below)

[Answer]: X - "Narrative Arc & Escalation Engine: Prologue: Usurper overthrows King, opens portal to Hell, magic-blasts players into the river. Act 1 (Woods/River): Human mercenaries & rogues. Act 2 (Suburbs/Villages): Possessed villagers & lesser demons. Act 3 (Castle/Keep): Demonic monstrosities & usurper boss fight."

## Question 18
How should the story be told?

A) Illustrated still-image panels with narration between stages

B) In-engine scenes with character dialogue before and after stages, plus short lines during play

C) Mostly through environment and short dialogue; minimal cutscenes, so play keeps moving

D) A mix of A and B: illustrated panels for key moments, in-engine dialogue for the rest

X) Other (please describe after [Answer]: tag below)

[Answer]: C

## Question 19
Should the story change based on which classes are played, or on player choices?

A) One fixed story; every class experiences the same narrative

B) One main story, with class-specific dialogue and perhaps a personal chapter or ending for each class

C) Branching story with choices and multiple endings

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 20
What should the visual style look like?

A) Muted, desaturated palette (ash, mud, iron, dried blood) lit by strong fire and candle light

B) Rich, illuminated-manuscript colours that contrast with grim subject matter

C) Near-monochrome with a single accent colour (for example ember orange)

D) No fixed idea yet; produce two or three style references for me to choose from during design

X) Other (please describe after [Answer]: tag below)

[Answer]: D

## Question 21
What native pixel resolution should the game use? This sets how detailed the sprites can be and how much artwork each frame needs.

A) 320x180 (very chunky and retro; the smallest art load)

B) 384x216 or 480x270 (the usual middle ground for modern pixel-art beat 'em ups)

C) 640x360 (detailed, high-resolution pixel art; the biggest art load)

D) No preference; recommend one during design

X) Other (please describe after [Answer]: tag below)

[Answer]: B

---

## Section 4: The "Human Steering" Thesis (Selling Point 3)

## Question 22
How should the project prove that human steering, not the AI alone, made the game good?

A) Keep the full AI-DLC record (audit log, questions, answers and approvals) in the repository and make it public

B) As A, plus a written development diary that explains the key human decisions and where you overruled or corrected the AI

C) As B, plus a public before-and-after record: what the AI first proposed next to what you chose and why

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 23
Which creative areas must stay human-authored, with AI only assisting?

A) Story, characters and dialogue are human-written; AI may draft mechanics, code and placeholder content

B) Story and art direction are human-led; AI drafts everything for my review and editing

C) Everything is AI-drafted, but nothing ships without my explicit review and approval

X) Other (please describe after [Answer]: tag below)

[Answer]: C

---

## Section 5: Non-Functional Requirements

## Question 24
What performance target should the game meet?

A) A locked 60 fps on modest PC hardware (for example an integrated GPU or a Steam Deck)

B) 60 fps on mid-range PCs; lower-end hardware is not a priority

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 25
Which input devices must be supported?

A) Gamepad first, with full keyboard support and remappable controls

B) Keyboard first, with gamepad as optional

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 26
How important are accessibility options (for example subtitles, colour-blind modes, screen-shake toggle, hold-instead-of-mash, difficulty assists)?

A) Essential from the start; design them into the systems

B) Basic set at launch (subtitles, remapping, screen-shake toggle); more later

C) Not a priority for now

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 27
Which languages should the game support?

A) English only, but text is kept out of the code so translations can be added later

B) English plus a few other languages at launch (list them after the tag)

C) English only, with no plans to translate

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 28
How should automated testing be approached? Fun and "game feel" can only be judged by a person, but rules (damage numbers, hit detection, save files, enemy behaviour) can be tested automatically.

A) Automated tests for the game rules and systems, plus a headless test run in the cloud on every change; you judge the feel by playing

B) Minimal automated tests; rely mostly on playtesting

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

## Section 6: AI-DLC Extensions

These are optional rule sets that ship with AI-DLC. My recommendation for each, given that this is an offline game, is noted.

## Question: Security Extensions
Should security extension rules be enforced for this project?

*Recommendation: B, unless you choose online co-op (Q12 option E), accounts or a backend. The baseline is aimed at web services and cloud workloads, and most of it would not apply to an offline game.*

A) Yes — enforce all SECURITY rules as blocking constraints (recommended for production-grade applications)

B) No — skip all SECURITY rules (suitable for PoCs, prototypes, and experimental projects)

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question: Resiliency Extensions
Should the resiliency baseline be applied to this project?

*Recommendation: B. This baseline is derived from AWS Well-Architected guidance for cloud workloads (availability, disaster recovery), which does not map onto a game that runs on the player's machine.*

**What this extension is.** Enabling it applies a set of **directional, design-time best practices** for building resilient systems, derived from the **AWS Well-Architected Framework (Reliability Pillar)** and resilience-review guidance. It steers requirements, design, and code toward fault tolerance, high availability, observability, and recoverability — covering 15 practice areas across business goals, change management, observability, high availability, disaster recovery, and continuous improvement.

**What this extension is NOT.** Enabling it does **not** make your workload production-ready, nor does it certify or guarantee any availability, RTO, or RPO target. It is a **starting point** that scaffolds good resiliency decisions early — it is not a substitute for a formal **AWS Well-Architected Review** of the built system.

Treat the output as a well-grounded **first draft of your resiliency posture** to build on and validate — not a finished, production-certified result.

A) Yes — apply the resiliency baseline as directional best practices and design-time guidance (recommended for business-critical workloads, as an informed starting point that you can validate and harden before go-live)

B) No — skip the resiliency baseline (suitable for PoCs, prototypes, and experimental projects where rapid iteration matters more than reliability)

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question: Property-Based Testing Extension
Should property-based testing (PBT) rules be enforced for this project?

*Recommendation: B. Property-based tests suit damage and stat calculations, combo and state-machine rules, and save files that must load back exactly as saved. They add little for rendering or UI.*

A) Yes — enforce all PBT rules as blocking constraints (recommended for projects with business logic, data transformations, serialization, or stateful components)

B) Partial — enforce PBT rules only for pure functions and serialization round-trips (suitable for projects with limited algorithmic complexity)

C) No — skip all PBT rules (suitable for simple CRUD applications, UI-only projects, or thin integration layers with no significant business logic)

X) Other (please describe after [Answer]: tag below)

[Answer]: B
