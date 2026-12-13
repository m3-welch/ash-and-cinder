# User Stories: Ash and Cinder Vertical Slice

**Source**: `requirements.md` (approved), `personas.md`, `story-generation-plan.md` (approved)
**Organisation**: feature epics in player-journey order, tagged by persona (plan Q3)
**Scope**: detailed stories for the vertical slice, plus one-line backlog epics for the full game (Q4)
**Format**: "As a [persona], I want [goal], so that [benefit]". Given / When / Then acceptance criteria (Q6), describing behaviour only, with numbers set in Functional Design (Q7). MoSCoW priority per story (Q8).

**Personas**: **P1** Solo Player · **P2** Couch Co-op Group · **P3** Steam Deck Handheld Player · **P4** Player with Accessibility Needs

**Slice setting**: an Act 2 **plague village** (shuttered houses, pyres, a burning church). The boss is the **possessed village priest** (plan Q10, Q11).

## Priority summary

| Priority | Count | Meaning |
|---|---|---|
| Must | 30 | The slice is not a valid proof without it |
| Should | 11 | Expected in the slice; can be cut if the schedule demands |
| Could | 0 | None yet |
| Won't (this slice) | 6 backlog epics | Planned for the full game; see section 13 |

---

## Epic E1: Start and Join

### US-01: Start the game
**As a** P1, P2, P3 or P4, **I want** to get from launch to playing in a few button presses, **so that** I spend my time playing, not in menus.
**Priority**: Must · **Requirements**: FR-UI-01, FR-MOD-01

- **Given** the game has launched, **When** the title screen appears, **Then** I can start the story mode stage, open settings or quit, using any connected gamepad or the keyboard.
- **Given** I am on the title screen, **When** I choose to start, **Then** I go straight to player join and class select.
- **Given** a Steam Deck in handheld mode, **When** the game launches, **Then** the title screen can be used with the built-in controls and no setup.

### US-02: Join and choose a class
**As a** P2, **I want** each of us to join with our own controller and pick a different class, **so that** we each have a clear role.
**Priority**: Must · **Requirements**: FR-COP-01, FR-CLS-07, FR-UI-01

- **Given** the join screen, **When** a player presses a join button on an unused controller or the keyboard, **Then** a player slot is created for that device, up to 4 slots.
- **Given** a class is already taken by another player, **When** I try to select it, **Then** I cannot confirm it, and I can see who has it.
- **Given** at least one player has confirmed a class, **When** any confirmed player chooses to begin, **Then** the stage starts with exactly the joined players.
- **Given** a player in a slot, **When** they back out before the stage begins, **Then** their slot and class are freed.
- **Given** a solo player (P1), **When** they confirm one class, **Then** they can start alone.

### US-03: Drop in and drop out at checkpoints
**As a** P2, **I want** friends to join or leave mid-stage, **so that** people arriving late or leaving early don't end the session.
**Priority**: Should · **Requirements**: FR-COP-02

- **Given** a stage in progress with fewer than 4 players, **When** a new controller presses join, **Then** that player picks a free class, and enters play at the next checkpoint (or immediately, if the party is at a checkpoint).
- **Given** a player chooses to leave from the pause menu, **When** they confirm, **Then** their character leaves play and their class becomes free, and the stage continues for everyone else.
- **Given** the last remaining player leaves, **When** they confirm, **Then** the game returns to the title screen.
- **Given** the number of players changes, **When** the next enemy wave spawns, **Then** it is scaled to the new player count (see US-23).

---

## Epic E2: Moving Through the World

### US-04: Belt-scroller movement in depth
**As a** P1, **I want** to move left, right and up and down in depth across the street, **so that** I can position myself against groups of enemies.
**Priority**: Must · **Requirements**: FR-MOV-01, FR-MOV-02

- **Given** my character on the walkable floor, **When** I push the movement stick in any direction, **Then** the character moves along the stage horizontally and in depth, and cannot leave the walkable area.
- **Given** two characters at different depths, **When** they overlap on screen, **Then** the one closer to the camera is drawn in front.
- **Given** an attack that overlaps a target horizontally, **When** the attacker and target are outside the depth tolerance, **Then** the attack does not hit.
- **Given** an attack that overlaps a target horizontally, **When** they are within the depth tolerance, **Then** the attack can hit.

### US-05: Jumping
**As a** P1, **I want** to jump, **so that** I can use air attacks and avoid low attacks.
**Priority**: Must · **Requirements**: FR-MOV-02, FR-CMB-01

- **Given** my character on the ground, **When** I press jump, **Then** the character rises and falls, keeping the depth they jumped from.
- **Given** a character in the air, **When** their shadow is shown, **Then** it stays on the floor at their depth, so their position is clear.
- **Given** a character in the air, **When** a ground-only attack passes beneath them, **Then** it does not hit them.
- **Given** the Brute, **When** the player presses jump, **Then** nothing happens: the Brute cannot jump (see US-18).

### US-06: Shared camera and fight zones
**As a** P2, **I want** the camera to keep all of us on screen and to stop at fights, **so that** nobody is left behind or dragged off screen.
**Priority**: Must · **Requirements**: FR-MOV-03

- **Given** several players, **When** they spread out horizontally, **Then** the camera keeps every player on screen, and players cannot walk off its edges.
- **Given** the party enters a fight zone, **When** the zone triggers, **Then** the camera locks in place, and it unlocks only when every wave in the zone is defeated.
- **Given** the camera unlocks, **When** the fight is over, **Then** an on-screen prompt shows the way forward.

---

## Epic E3: Core Combat

### US-07: Basic attack set
**As a** P1, **I want** a light-attack combo, a heavy attack and air attacks, **so that** combat has rhythm and variety.
**Priority**: Must · **Requirements**: FR-CMB-01, FR-CMB-07

- **Given** my character is idle or attacking, **When** I press light attack repeatedly with the right timing, **Then** the character performs their class's combo string in order, and the string resets if the timing is missed.
- **Given** my character is on the ground, **When** I press heavy attack, **Then** a slower, stronger attack with its own animation plays.
- **Given** my character is in the air, **When** I press light or heavy attack, **Then** an air attack plays. (The Brute never leaves the ground, so has no air attacks; see US-18.)
- **Given** any enemy drops or leaves an object, **When** I touch it, **Then** it cannot be picked up as a weapon; I only use my class's own kit.

### US-08: Grab and throw
**As a** P1, **I want** to grab enemies and throw them, **so that** I can control a crowd and break up blocking enemies.
**Priority**: Should · **Requirements**: FR-CMB-01

- **Given** I walk into a grabbable enemy at the same depth, **When** the grab condition is met, **Then** my character holds the enemy.
- **Given** I am holding an enemy, **When** I attack or push a direction with attack, **Then** I strike them or throw them in that direction, and a thrown enemy can hit other enemies.
- **Given** an enemy marked as not grabbable (for example a boss), **When** I walk into them, **Then** no grab happens.

### US-09: Launch and juggle
**As a** P1, **I want** to launch enemies and keep hitting them in the air, **so that** skilled play is rewarded.
**Priority**: Should · **Requirements**: FR-CMB-01

- **Given** an enemy is hit by a launcher, **When** the hit lands, **Then** the enemy is knocked into the air.
- **Given** an enemy in the air, **When** I or a teammate keep hitting them, **Then** they stay airborne up to a juggle limit, and then fall and recover.
- **Given** a juggle limit is reached, **When** another hit lands, **Then** the enemy cannot be kept in the air indefinitely.

### US-10: Dodge or roll
**As a** P1 or P4, **I want** a dodge with every class except the Brute, **so that** I always have a way out of danger.
**Priority**: Must · **Requirements**: FR-CMB-02

- **Given** any class except the Brute, **When** I press dodge with a direction, **Then** the character moves quickly in that direction, including in depth.
- **Given** the Brute, **When** the player presses dodge, **Then** the Brute performs its slow depth-only sidestep instead (see US-18).
- **Given** an attack reaches me during the invulnerable part of a dodge, **When** it would hit, **Then** it does not hit.
- **Given** I just dodged, **When** I press dodge again at once, **Then** a recovery period stops endless dodging.

### US-11: Super meter and super moves
**As a** P1, **I want** to build up meter and spend it on a powerful class super, **so that** I have big moments to plan around.
**Priority**: Must · **Requirements**: FR-CMB-04

- **Given** I deal or take damage, **When** the hit lands, **Then** my super meter fills.
- **Given** my meter holds enough for a super, **When** I press the super input, **Then** my class super plays and the meter is spent.
- **Given** my meter is below the cost, **When** I press the super input, **Then** nothing is spent, and the game shows the meter is not ready.
- **Given** any combination of hits, **When** meter is gained, **Then** it never goes above its maximum or below zero.

### US-12: Team attack
**As a** P2, **I want** to unleash a combined attack with my friends, **so that** we get a shared moment that only happens in co-op.
**Priority**: Should · **Requirements**: FR-CMB-05

- **Given** two or more players each have enough meter, **When** one of them triggers the team attack, **Then** every eligible player takes part, and each participant's meter is spent.
- **Given** only one player is in the game, **When** they press the team attack input, **Then** it is not available, and solo play is never blocked by its absence.
- **Given** a team attack plays, **When** it hits enemies, **Then** damage is dealt to enemies only (players are never hurt by it).

### US-13: Heavy, bloody hits
**As a** P1 or P2, **I want** hits to feel heavy and brutal, **so that** combat matches the grim tone.
**Priority**: Must · **Requirements**: FR-CMB-06, FR-CMB-08, NFR-RATE-01

- **Given** an attack connects, **When** the hit lands, **Then** there is a brief hit-stop, knockback appropriate to the attack, a hit spark and a blood effect (unless blood is reduced or turned off, US-37).
- **Given** any hit on an armoured character or enemy, **When** it lands, **Then** the armour is never damaged, removed or shown breaking.
- **Given** the slice's violence, **When** it is reviewed against the target rating, **Then** blood appears, but graphic gore and dismemberment do not.

### US-14: No friendly fire by default
**As a** P2, **I want** my attacks not to hurt my friends unless we choose that, **so that** chaotic fights stay fun.
**Priority**: Should · **Requirements**: FR-CMB-09

- **Given** default settings, **When** my attack overlaps a teammate, **Then** it deals them no damage and no knockback.
- **Given** friendly fire has been turned on in settings, **When** my attack overlaps a teammate, **Then** it hurts them according to the friendly-fire rules.

### US-15: Responsive, buffered inputs
**As a** P1 or P3, **I want** my inputs to register even if pressed slightly early, **so that** combos and defensive timing feel fair and responsive.
**Priority**: Must · **Requirements**: NFR-INP-04, NFR-PRF-02, NFR-PRF-03

- **Given** my character is still finishing an action, **When** I press the next attack within the buffer window, **Then** the attack comes out as soon as it is allowed.
- **Given** I press a button outside the buffer window, **When** the current action ends, **Then** the old press is ignored.
- **Given** the same sequence of inputs on two different machines, **When** it plays out, **Then** the timing results are the same (combat logic runs on a fixed tick).

---

## Epic E4: The Four Champions

One story per class (plan Q5). The King's champions are the four player characters (FR-STY-02).

### US-16: The Knight
**As a** P1 or P2, **I want** a balanced longsword fighter who can block, **so that** I have a dependable class to learn the game on.
**Priority**: Must · **Requirements**: FR-CLS-01, FR-CMB-03

- **Given** the Knight is selected, **When** the stage starts, **Then** the Knight has a balanced profile (health, speed and damage between the other classes) and fights with a longsword.
- **Given** the Knight's kit, **When** played, **Then** it includes a light combo, heavy attack, air attacks, a grab or throw, a dodge and a super.
- **Given** an attack from the front, **When** the Knight is holding block, **Then** the attack is stopped or reduced, and the Knight is pushed back slightly.
- **Given** an attack from behind, **When** the Knight is holding block, **Then** the block does not protect them.
- **Given** an attack marked as unblockable, **When** it hits a blocking Knight, **Then** it hits anyway, and it gives a clear warning beforehand.

### US-17: The Duelist
**As a** P1 or P2, **I want** a fast rapier fighter who parries and dodges, **so that** precise timing is rewarded with fast, stylish play.
**Priority**: Must · **Requirements**: FR-CLS-02, FR-CMB-03

- **Given** the Duelist is selected, **When** the stage starts, **Then** the Duelist is the fastest class, fights with a rapier and has a full kit (light combo, heavy, air attacks, grab or throw, super).
- **Given** an enemy attack, **When** the Duelist parries at the right moment, **Then** the attack is cancelled and the attacker is left open to a counter.
- **Given** a parry pressed at the wrong moment, **When** the attack lands, **Then** the Duelist is hit normally, so a parry is a risk.
- **Given** the Duelist dodges, **When** compared with other classes, **Then** the Duelist's dodge goes further or recovers faster.

### US-18: The Brute
**As a** P1 or P2, **I want** a heavy halberd fighter who never flinches and stays on the ground, **so that** I can wade into crowds, soak up punishment and anchor the group.
**Priority**: Must · **Requirements**: FR-CLS-03, FR-CMB-01, FR-CMB-02, FR-CMB-03

- **Given** the Brute is selected, **When** the stage starts, **Then** the Brute has the highest health and fights with a halberd. Its kit is a light combo, heavy attack, grab or throw, upward halberd attack, sidestep and super; it has no jump and no air attacks.
- **Given** the player presses jump, **When** playing the Brute, **Then** the Brute does not jump.
- **Given** an ordinary enemy hit, **When** it lands on the Brute at any time, **Then** the Brute takes the damage but does not flinch, and whatever it was doing continues.
- **Given** an attack marked as able to stagger the Brute (specific heavy enemy or boss attacks), **When** it hits, **Then** the Brute is staggered or knocked down, and the attack gives a clear warning beforehand.
- **Given** the player presses dodge, **When** playing the Brute, **Then** the Brute takes a short, slow sidestep in depth only, with no invulnerability.
- **Given** an attack coming along the Brute's lane, **When** the player walks or sidesteps out of its depth tolerance, **Then** the attack misses.
- **Given** an airborne enemy within reach, **When** the Brute uses the upward halberd attack, **Then** it can hit the enemy, and on a grounded enemy it can launch them, so the Brute can juggle from the ground.
- **Given** the Brute's attacks, **When** compared with other classes, **Then** they are slower and hit harder, with wider crowd-hitting reach.

### US-19: The Archer
**As a** P1 or P2, **I want** a fragile ranged fighter with a dagger for emergencies, **so that** I can control the fight from a distance and support the group.
**Priority**: Must · **Requirements**: FR-CLS-04, FR-CLS-05, FR-MOV-02, FR-CMB-03

- **Given** the Archer is selected, **When** the stage starts, **Then** the Archer has the lowest health, a bow as main weapon, a close-range dagger and a full kit (including a super).
- **Given** the Archer fires, **When** an arrow travels across the screen, **Then** it hits the first enemy within the depth tolerance of the arrow's path, and passes by enemies outside it.
- **Given** an enemy is close to the Archer, **When** the Archer uses the dagger, **Then** a quick close-range attack plays, so the Archer can escape pressure.
- **Given** the Archer is attacked, **When** they try to defend, **Then** dodging is their only defensive tool (no block or parry).

---

## Epic E5: Enemies of the Plague Village

### US-20: Possessed villagers
**As a** P1, **I want** several kinds of possessed villagers that fight differently, **so that** each fight asks something new of me.
**Priority**: Must · **Requirements**: FR-ENM-01

- **Given** the slice stage, **When** it is played through, **Then** at least three types of possessed villager appear, each with a distinct look and a distinct behaviour (for example a swarmer, a ranged thrower, a heavy or blocker).
- **Given** each villager type, **When** it prepares an attack, **Then** it gives a readable warning (an animation, and not colour alone; see US-34).

### US-21: Lesser demons
**As a** P1, **I want** lesser demons that are clearly more dangerous than the villagers, **so that** I feel the escalation of Act 2.
**Priority**: Must · **Requirements**: FR-ENM-01

- **Given** the slice stage, **When** it is played through, **Then** at least two lesser-demon types appear, with behaviours different from every villager type.
- **Given** a lesser demon appears, **When** compared with villagers, **Then** it is tougher or more dangerous, and its arrival is signalled.

### US-22: Enemies attack in a group, not all at once
**As a** P1 or P4, **I want** enemies to take turns attacking, **so that** fights are intense without being impossible to read.
**Priority**: Must · **Requirements**: FR-ENM-02

- **Given** many enemies around a player, **When** they decide to attack, **Then** only a limited number attack that player at once, and the others reposition or wait.
- **Given** an attacking enemy is knocked down or killed, **When** this happens, **Then** another waiting enemy may take its turn.
- **Given** several players, **When** enemies choose targets, **Then** pressure is spread between players rather than focused on one.

### US-23: Fights scale with the number of players
**As a** P1 or P2, **I want** fights tuned to however many of us are playing, **so that** solo play isn't overwhelming and 4-player play isn't trivial.
**Priority**: Must · **Requirements**: FR-ENM-02

- **Given** a fight zone, **When** it spawns its waves, **Then** the enemy count and/or toughness depend on the current number of players.
- **Given** a solo player, **When** they play the whole stage, **Then** every fight can be completed alone.

---

## Epic E6: The Plague Village Stage

### US-24: Fight through the plague village
**As a** P1 or P2, **I want** a complete stage through a plague-stricken village, **so that** I experience a full, varied level of the story.
**Priority**: Must · **Requirements**: FR-MOD-01, FR-STY-01, FR-ENM-04 (Act 2 portion)

- **Given** the stage starts, **When** the party moves through it, **Then** they pass through distinct areas of the village (for example outskirts and pyres, shuttered streets, the churchyard), ending at the burning church.
- **Given** the stage, **When** it is played through, **Then** it has several fight zones with escalating waves, and checkpoints between them (see US-28).
- **Given** the stage, **When** it is played through, **Then** the enemies escalate from mainly possessed villagers to lesser demons before the boss.

### US-25: Story told through the world
**As a** P1, **I want** to understand what happened to this village without long cutscenes, **so that** the story stays dark and present while play keeps moving.
**Priority**: Should · **Requirements**: FR-STY-04, FR-STY-03, NFR-L10N-01, NFR-ACC-01

- **Given** the stage, **When** the party passes key places, **Then** the environment shows the story (for example pyres, barred doors, signs of the summoning) without stopping play.
- **Given** key moments, **When** they happen, **Then** the champions say short lines during play, and play does not stop.
- **Given** any line of dialogue, **When** it is shown, **Then** it is subtitled (US-32), and its text comes from the translation tables, not from code.
- **Given** any combination of classes, **When** the stage is played, **Then** the story is the same (no class-specific branches).

---

## Epic E7: The Possessed Priest

### US-26: Defeat the possessed priest
**As a** P1 or P2, **I want** a multi-phase boss fight against the possessed village priest, **so that** the stage ends with a climax that shows the horror of Act 2.
**Priority**: Must · **Requirements**: FR-ENM-03, FR-STY-01

- **Given** the party reaches the burning church, **When** the boss fight starts, **Then** the priest is introduced with a short line or moment during play, without a long cutscene.
- **Given** the fight, **When** the priest's health crosses phase thresholds, **Then** they enter new phases with new or stronger attacks, and the change is clearly signalled.
- **Given** any of the priest's attacks, **When** it is about to happen, **Then** it gives a readable warning, and the attacks that can't be blocked or parried are marked differently.
- **Given** a solo player or a party of 4, **When** they fight the priest, **Then** the fight is scaled to the player count (as in US-23).
- **Given** the priest is defeated, **When** the fight ends, **Then** the stage-clear sequence begins (US-41).

---

## Epic E8: Falling and Getting Back Up

### US-27: Downed and revived
**As a** P2, **I want** to be able to revive a friend who goes down, **so that** one mistake doesn't send the whole group back.
**Priority**: Must · **Requirements**: FR-FAIL-02

- **Given** a player's health reaches zero, **When** at least one other player is still standing, **Then** the fallen player is downed rather than removed, and is clearly marked.
- **Given** a downed player, **When** a teammate stays next to them for the revive duration, **Then** the downed player gets back up with some health.
- **Given** the revive is interrupted (for example the reviver is hit or moves away), **When** this happens, **Then** the revive does not complete.
- **Given** a downed player, **When** no one revives them before a time limit, **Then** they stay out until the next checkpoint.

### US-28: Checkpoints and unlimited retries
**As a** P1 or P3, **I want** to restart from a recent checkpoint as often as I need, **so that** failing costs me time, not my progress.
**Priority**: Must · **Requirements**: FR-FAIL-01, FR-FAIL-02

- **Given** the party passes a checkpoint, **When** this happens, **Then** the checkpoint is recorded, and a subtle notice shows it.
- **Given** every player is down (or a solo player falls), **When** this happens, **Then** everyone restarts at the last checkpoint with full health.
- **Given** a restart, **When** it happens, **Then** there is no limit on the number of retries and no lives counter.
- **Given** a restart, **When** the stage resumes, **Then** the game state matches the checkpoint (enemies, progress, experience gained up to the checkpoint).

---

## Epic E9: Growing Stronger

### US-29: Level up during the stage
**As a** P1, **I want** my champion to gain experience and level up, unlocking moves and more health, **so that** I feel progress as I play.
**Priority**: Should · **Requirements**: FR-PRG-01, FR-PRG-02

- **Given** I defeat enemies, **When** they die, **Then** my character gains experience.
- **Given** my experience reaches the next level, **When** this happens, **Then** my character levels up, and gains extra maximum health and/or an unlocked move, with a clear but brief notice that doesn't interrupt play.
- **Given** the slice begins, **When** characters are created, **Then** they start at a level suited to Act 2.
- **Given** a typical playthrough of the slice, **When** it is completed, **Then** each character levels up at least once.
- **Given** any amount of experience, **When** levels are worked out, **Then** a character's level never goes down, and never goes past the maximum level.

---

## Epic E10: Controls, Settings and Accessibility

### US-30: Play with a gamepad, the Steam Deck or the keyboard
**As a** P3, **I want** the game to work instantly with my Steam Deck controls, a gamepad or the keyboard, **so that** I can play on whatever I have.
**Priority**: Must · **Requirements**: NFR-INP-01, NFR-INP-02, NFR-PLAT-01

- **Given** a Steam Deck in handheld mode, **When** I play, **Then** every action works on the built-in controls, with no setup, and the on-screen button prompts match the Deck.
- **Given** a standard gamepad, **When** it is connected, **Then** it works for menus and play, and its button prompts are shown.
- **Given** a keyboard, **When** one player uses it alongside gamepad players, **Then** that player has a complete default layout.

### US-31: Remap controls for each player
**As a** P4, **I want** to remap every control for my own player, **so that** I can play comfortably with my hands or my adaptive controller.
**Priority**: Must · **Requirements**: NFR-INP-03, NFR-ACC-06

- **Given** the settings menu, **When** a player remaps an action, **Then** the change applies only to that player's device, and is saved.
- **Given** a remap that conflicts with another action, **When** it is confirmed, **Then** the conflict is shown and resolved (swapped or rejected), so no action is left unbound.
- **Given** remapped controls, **When** the game shows a button prompt, **Then** the prompt shows the remapped button.
- **Given** any input device, **When** a player navigates menus, **Then** every menu can be used with it.

### US-32: Readable subtitles and text
**As a** P4 or P3, **I want** subtitles and text that I can resize and read easily, **so that** I don't miss the story on any screen.
**Priority**: Must · **Requirements**: NFR-ACC-01, NFR-L10N-01, NFR-L10N-02

- **Given** any line of dialogue, **When** it plays, **Then** a subtitle shows who is speaking and what they say.
- **Given** the settings, **When** I change subtitle size or turn on a subtitle background, **Then** the change applies straight away and is saved.
- **Given** the Steam Deck screen, **When** the default text size is used, **Then** all text is legible at handheld distance.

### US-33: Control screen shake, flashes and hit-stop
**As a** P4, **I want** to reduce or turn off screen shake, flashes and hit-stop, **so that** I can play without discomfort or risk.
**Priority**: Must · **Requirements**: NFR-ACC-02

- **Given** the settings, **When** I lower screen shake, flash intensity or hit-stop, **Then** effects across the whole game follow the setting, including on the boss.
- **Given** these effects are turned off, **When** I play, **Then** the game is still fully readable (hit sparks, sounds and animations still show that hits landed).

### US-34: Never rely on colour alone
**As a** P4 or P2, **I want** players and enemy warnings to be recognisable without colour, **so that** colour-blind players can read the action.
**Priority**: Must · **Requirements**: NFR-ACC-03

- **Given** four players on screen, **When** they are in a crowd, **Then** each can be identified by more than colour (for example a player number or marker shape above their head, as well as their class silhouette).
- **Given** an enemy or boss attack warning, **When** it is shown, **Then** it uses a shape, animation or sound as well as colour.
- **Given** a colour-blind mode is selected, **When** I play, **Then** key gameplay colours are adjusted to remain distinguishable.

### US-35: Hold instead of mash, and simplified combos
**As a** P4, **I want** to hold buttons instead of mashing and to use a simplified combo mode, **so that** I can play the full game with limited dexterity.
**Priority**: Should · **Requirements**: NFR-ACC-04

- **Given** hold-instead-of-mash is on, **When** I hold the light-attack button, **Then** the combo continues as if I were pressing it in time.
- **Given** simplified combos are on, **When** I press a single attack button, **Then** the game strings together a suitable combo for my class.
- **Given** these options are set by one player, **When** other players are in the game, **Then** they apply only to that player.

### US-36: Assists for each player
**As a** P4 or P2, **I want** to set assists such as reduced damage or a wider parry window for myself only, **so that** players of different skill can play together.
**Priority**: Should · **Requirements**: NFR-ACC-05

- **Given** the assist settings, **When** a player turns on an assist, **Then** it applies only to that player.
- **Given** an assist is active, **When** that player is shown in the game, **Then** nothing marks them out to the other players.

### US-37: Reduce or turn off blood
**As a** P1, P2 or P4, **I want** to reduce or turn off blood, **so that** I can play in a way that suits me and the people around me.
**Priority**: Should · **Requirements**: NFR-RATE-02

- **Given** the settings, **When** I choose full, reduced or off for blood, **Then** blood effects across the game follow the setting from the next hit.
- **Given** blood is off, **When** a hit lands, **Then** the hit is still clearly readable (spark, sound, knockback).

---

## Epic E11: Performance and Presentation

### US-38: Smooth 60 fps on Steam Deck
**As a** P3, **I want** the game to hold 60 frames per second even in the biggest fights, **so that** timing-based combat feels reliable on my Deck.
**Priority**: Must · **Requirements**: NFR-PRF-01, NFR-PLAT-01

- **Given** a Steam Deck, **When** 4 players fight the largest wave in the slice with all effects on, **Then** the game holds 60 fps.
- **Given** the boss fight with 4 players, **When** the boss uses its most effect-heavy attack, **Then** the game holds 60 fps.

### US-39: Crisp pixel art on every screen
**As a** P3, **I want** the pixel art to look sharp and evenly scaled on my screen, **so that** the game looks as intended.
**Priority**: Must · **Requirements**: NFR-VIS-01

- **Given** any supported screen (Steam Deck 1280x800, 1080p and others), **When** the game runs, **Then** the art is scaled by whole numbers with no smoothing, and the leftover screen area is filled with borders or an extended view (decided in design).
- **Given** a Steam Deck in handheld mode, **When** the game runs, **Then** characters, enemies and warnings are large enough to read at arm's length.

### US-40: Pause, settings and stopping mid-stage
**As a** P3, **I want** to pause at any moment and carry on later, **so that** short sessions fit my day.
**Priority**: Should · **Requirements**: FR-UI-01, FR-UI-02

- **Given** any player presses pause, **When** in play, **Then** the game stops for everyone and the pause menu opens, showing who paused.
- **Given** the pause menu, **When** a player opens settings, **Then** they can change controls, audio volumes, video and accessibility options.
- **Given** a Steam Deck is put to sleep mid-stage, **When** it wakes, **Then** the game resumes paused, with no lost progress.
- **Given** the pause menu, **When** the player chooses to restart from checkpoint or quit to the title screen, **Then** that happens after confirmation.

---

## Epic E12: Stage Clear and Saving

### US-41: Stage clear, and progress saved
**As a** P1 or P2, **I want** a stage-clear screen and my progress and settings saved, **so that** finishing feels rewarding and nothing is lost.
**Priority**: Must · **Requirements**: FR-UI-01, FR-SAV-01, FR-PRG-01

- **Given** the priest is defeated, **When** the stage-clear screen shows, **Then** it summarises each player's performance (for example damage dealt, enemies defeated, revives) and their levels.
- **Given** settings or progression have changed, **When** they are saved, **Then** loading the save gives back exactly the same settings and progression.
- **Given** a save file from an older version of the game, **When** it is loaded, **Then** it is upgraded or safely rejected, and the game never crashes.
- **Given** the save is written, **When** the game is closed unexpectedly during writing, **Then** the previous save remains usable.

---

## 13. Backlog Epics (full game; Won't this slice)

| ID | Epic | Requirements |
|---|---|---|
| BE-1 | **Prologue: the civil war.** A playable fight through the castle as demons take over; reach the King; a short in-engine scene of the coup, the portal to Hell and the blast into the river | FR-STY-05, FR-STY-06 |
| BE-2 | **Act 1: woods and river.** Human mercenaries and rogues | FR-STY-06, FR-ENM-04 |
| BE-3 | **The rest of Act 2**: further village and suburb stages | FR-STY-06, FR-ENM-04 |
| BE-4 | **Act 3: castle and keep.** Demonic monstrosities and the final fight with the Usurper | FR-STY-06, FR-ENM-04 |
| BE-5 | **Arcade mode**: one run, high scores; progression saved per character across sessions | FR-MOD-02, FR-PRG-03 |
| BE-6 | **Online co-op** (after launch) | FR-COP-03 |

---

## 14. Persona-to-Story Matrix

| Story | P1 Solo | P2 Co-op | P3 Deck | P4 Access. |
|---|---|---|---|---|
| US-01 Start the game | X | X | X | X |
| US-02 Join and choose a class | X | X | | |
| US-03 Drop in and drop out | | X | | |
| US-04 Movement in depth | X | X | | |
| US-05 Jumping | X | X | | |
| US-06 Shared camera | | X | | |
| US-07 Basic attack set | X | X | | |
| US-08 Grab and throw | X | X | | |
| US-09 Launch and juggle | X | X | | |
| US-10 Dodge or roll | X | X | | X |
| US-11 Super meter | X | X | | |
| US-12 Team attack | | X | | |
| US-13 Heavy, bloody hits | X | X | | |
| US-14 No friendly fire | | X | | |
| US-15 Buffered inputs | X | | X | |
| US-16 The Knight | X | X | | |
| US-17 The Duelist | X | X | | |
| US-18 The Brute | X | X | | |
| US-19 The Archer | X | X | | |
| US-20 Possessed villagers | X | X | | |
| US-21 Lesser demons | X | X | | |
| US-22 Group attack turns | X | | | X |
| US-23 Scaling by player count | X | X | | |
| US-24 The plague village | X | X | | |
| US-25 Story through the world | X | | | |
| US-26 The possessed priest | X | X | | |
| US-27 Downed and revived | | X | | |
| US-28 Checkpoints and retries | X | | X | |
| US-29 Level up | X | | | |
| US-30 Gamepad, Deck, keyboard | | | X | |
| US-31 Per-player remapping | | | | X |
| US-32 Readable subtitles | | | X | X |
| US-33 Shake, flash, hit-stop | | | | X |
| US-34 Not colour alone | | X | | X |
| US-35 Hold instead of mash | | | | X |
| US-36 Per-player assists | | X | | X |
| US-37 Blood setting | X | X | | X |
| US-38 60 fps on Deck | | | X | |
| US-39 Crisp pixel art | | | X | |
| US-40 Pause and resume | | | X | |
| US-41 Stage clear and save | X | X | | |

Stories per persona: P1 26, P2 28, P3 8, P4 10.

---

## 15. Requirement Traceability

Every slice requirement is either covered by at least one story, or marked as covered by design or process.

| Requirement | Covered by |
|---|---|
| FR-MOV-01 | US-04 |
| FR-MOV-02 | US-04, US-05, US-19 |
| FR-MOV-03 | US-06 |
| FR-CMB-01 | US-05, US-07, US-08, US-09, US-18 |
| FR-CMB-02 | US-10, US-18 |
| FR-CMB-03 | US-16, US-17, US-18, US-19 |
| FR-CMB-04 | US-11 |
| FR-CMB-05 | US-12 |
| FR-CMB-06 | US-13 |
| FR-CMB-07 | US-07 |
| FR-CMB-08 | US-13 |
| FR-CMB-09 | US-14 |
| FR-CLS-01 to 04 | US-16 to US-19 |
| FR-CLS-05 | US-19 |
| FR-CLS-06 (class numbers in data files) | Design constraint: Functional Design |
| FR-CLS-07 | US-02 |
| FR-PRG-01, FR-PRG-02 | US-29, US-41 |
| FR-PRG-03 | Backlog BE-5 |
| FR-ENM-01 | US-20, US-21 |
| FR-ENM-02 | US-22, US-23 |
| FR-ENM-03 | US-26 |
| FR-ENM-04 | US-24 (Act 2 part); BE-2 to BE-4 |
| FR-STY-01 | US-24, US-26 |
| FR-STY-02 | Epic E4 introduction |
| FR-STY-03, FR-STY-04 | US-25 |
| FR-STY-05, FR-STY-06 | Backlog BE-1 to BE-4 |
| FR-STY-07 (AI drafts story text, user approves) | Process (plan Q2) |
| FR-MOD-01 | US-01, US-24 |
| FR-MOD-02 | Backlog BE-5 |
| FR-FAIL-01 | US-28 |
| FR-FAIL-02 | US-27, US-28 |
| FR-COP-01 | US-02 |
| FR-COP-02 | US-03 |
| FR-COP-03 | Backlog BE-6; design constraint (deterministic simulation) |
| FR-UI-01 | US-01, US-02, US-40, US-41 |
| FR-UI-02 | US-40 |
| FR-SAV-01 | US-41 |
| NFR-PLAT-01 | US-30, US-38 |
| NFR-PLAT-02, NFR-PLAT-03 | Technology and design constraints |
| NFR-PRF-01 | US-38 |
| NFR-PRF-02, NFR-PRF-03 | US-15 |
| NFR-INP-01, NFR-INP-02 | US-30 |
| NFR-INP-03 | US-31 |
| NFR-INP-04 | US-15 |
| NFR-ACC-01 | US-25, US-32 |
| NFR-ACC-02 | US-33 |
| NFR-ACC-03 | US-20, US-34 |
| NFR-ACC-04 | US-35 |
| NFR-ACC-05 | US-36 |
| NFR-ACC-06 | US-31 |
| NFR-RATE-01 | US-13 |
| NFR-RATE-02 | US-37 |
| NFR-VIS-01 | US-39 |
| NFR-VIS-02 (style references) | Process: before art direction is fixed |
| NFR-L10N-01, NFR-L10N-02 | US-25, US-32 |
| NFR-TST-01 to 04 | Process: Code Generation and Build and Test |
| NFR-MNT-01 to 03 | Design constraints |
| NFR-THS-01 to 03, PIPE-01 to 04 | Process (plan Q2: no Director persona) |

---

## 16. Slice Session Walkthrough (gap check)

| Step | What happens | Stories |
|---|---|---|
| 1 | Launch the game on a Steam Deck or PC | US-01, US-30, US-39 |
| 2 | Players join and choose four different classes | US-02 |
| 3 | The stage begins at the village outskirts; players move, jump and get a feel for their class | US-04, US-05, US-16 to US-19 |
| 4 | First fight zone: the camera locks; possessed villagers attack in turns, scaled to the party | US-06, US-20, US-22, US-23 |
| 5 | Combat: combos, grabs, juggles, dodges, supers, a team attack; heavy, bloody hits; no friendly fire | US-07 to US-15 |
| 6 | A checkpoint is reached; a late friend drops in | US-28, US-03 |
| 7 | The story is told by the burning village and short lines from the champions | US-25, US-32 |
| 8 | Lesser demons arrive and escalate the fights; a player goes down and is revived | US-21, US-24, US-27 |
| 9 | Characters level up | US-29 |
| 10 | A player pauses to change a setting; the Deck sleeps and resumes | US-40, US-31 to US-37 |
| 11 | The party wipes and restarts from the checkpoint | US-28 |
| 12 | The burning church: the possessed priest's multi-phase fight, at a steady 60 fps | US-26, US-38 |
| 13 | Stage clear screen; progress and settings are saved | US-41 |

No step lacks a story.

---

## 17. INVEST Check

| Criterion | Result |
|---|---|
| **Independent** | Stories depend only on the basics (movement and attacks) that every action game needs. US-12 (team attack) depends on US-11 (meter), and US-27 (revive) depends on US-28 (checkpoints) for its timeout; both dependencies are noted. |
| **Negotiable** | Acceptance criteria describe behaviour only. All numbers are deferred to Functional Design (plan Q7). |
| **Valuable** | Every story names a persona and a benefit the player gets. |
| **Estimable** | Each story lists the parts of its scope in its acceptance criteria. |
| **Small** | The class stories (US-16 to US-19) are the largest, because you chose one story per class (plan Q5). They can be split by kit component during Units Generation if needed. All other stories are single features. |
| **Testable** | Every acceptance criterion can be checked by an automated rule test (for example depth tolerance, meter limits, save round-trips, level bounds) or by playtesting against the stated behaviour (for example hit feel, readability). |

**PBT note** (extension: Partial): The acceptance criteria in US-11 (meter limits), US-29 (level bounds), US-41 (save round-trip) and US-04 (depth-tolerance hits) describe the round-trip and invariant properties needed for PBT-02 and PBT-03. They will be carried into Functional Design.
