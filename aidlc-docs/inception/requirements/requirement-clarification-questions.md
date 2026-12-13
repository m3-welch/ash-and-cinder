# Requirements Clarification Questions

These follow-up questions come from analysing your answers to `requirement-verification-questions.md`. No answers contradicted each other outright. The items below are gaps or ambiguities that would otherwise force the AI to guess.

## Ambiguity 1: Who the heroes are
The prologue has the Usurper "magic-blasts players into the river" (Q17), but it doesn't say who the four heroes are or why the Usurper wants them dead. That shapes the opening scene and the reason the four of them fight together.

### Clarification Question 1
Who are the four heroes in relation to the King?

A) The King's sworn guard or champions, who failed to stop the coup

B) Strangers or outcasts thrown together by chance on the night of the coup

C) The King's own blood or household (for example heirs, a ward, a bastard son or daughter, a court favourite)

D) Prisoners or condemned criminals the Usurper wanted rid of

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Ambiguity 2: What the vertical slice covers
You chose a vertical slice (Q2), meaning one complete stage with a boss, and a three-act structure (Q17). It isn't settled which part of the story the slice shows.

### Clarification Question 2
Which part of the story should the vertical slice be?

A) The Prologue plus the first stage of Act 1 (river and woods, human mercenaries, ending with a mercenary-captain boss)

B) A stage from Act 2 (village, possessed villagers and lesser demons), to show off the demonic theme early

C) The Prologue alone, played as a short stage ending in the coup and the blast into the river

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Ambiguity 3: Classes in the slice
A vertical slice can have 2 to 4 classes (Q2), and you chose local co-op for up to 4 (Q12), so having all four would let four players test it.

### Clarification Question 3
How many classes should be playable in the vertical slice?

A) All four (Knight, Duelist, Brute and Archer), so four-player co-op can be tested

B) Two (for example Knight and Archer, to cover melee and ranged), with the others added after

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Ambiguity 4: How AI-drafted art and audio will be produced
You chose for AI to draft art and audio (Q5), with asset packs as stand-ins (Q6). Claude cannot generate images or audio directly. In this workflow it can write code that draws simple pixel sprites and sound effects, or prepare prompts and specifications for other tools.

### Clarification Question 4
How should "AI-drafted" art and audio actually be made?

A) You generate them with an image and audio AI tool of your choice; Claude writes the art and audio specifications and prompts, and integrates what you approve

B) Claude creates them with code (pixel sprites drawn by script, synthesised sound effects): lower quality, but fully traceable in the repository

C) Asset packs stay in the vertical slice; decide the final art pipeline after the slice

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Ambiguity 5: Which defensive tools the combat has
You chose the modern standard plus selected tactical elements, without armour breaking (Q9). The duelist is described as built around dodging (Q8). It isn't settled which tactical elements are in.

### Clarification Question 5
Which defensive tools should combat have, beyond the dodge or roll that every class gets?

A) A timed parry for all classes; no stamina

B) A timed parry plus a held block for all classes; no stamina

C) A parry, a block and a stamina bar that limits blocking, dodging and heavy attacks

D) Different per class (for example the Knight blocks, the Duelist parries, the Brute takes hits without flinching, the Archer only dodges)

X) Other (please describe after [Answer]: tag below)

[Answer]: D

## Ambiguity 6: How the prologue is told
You chose minimal, environmental storytelling (Q18), but the prologue contains a big explicit event: the coup, the portal to Hell and the blast into the river (Q17).

### Clarification Question 6
How should the prologue's events reach the player?

A) As a playable sequence: the players fight through the coup, and the story happens around them during play

B) A short in-engine scene with no player control, then straight into play

C) A few lines of narration over still images, the one exception to minimal storytelling

X) Other (please describe after [Answer]: tag below)

[Answer]: X - "1 into 2. The players should fight through a "civil war" where the demons are taking over the castle. They should make it to the king, and then the short cutscene plays"

## Ambiguity 7: Working title
I have been using the repository name "Ash and Cinder" as the working title.

### Clarification Question 7
Is "Ash and Cinder" the game's working title?

A) Yes

B) No (give the title after the tag)

X) Other (please describe after [Answer]: tag below)

[Answer]: A
