# U1 Foundation: NFR Requirements Plan

**Stage**: CONSTRUCTION - Unit 1 Foundation - NFR Requirements
**Inputs**: `u1-foundation/functional-design/*`, `requirements.md` (NFR sections), `application-design.md` §5 (constraints carried forward)
**Outputs** (in `aidlc-docs/construction/u1-foundation/nfr-requirements/`): `nfr-requirements.md`, `tech-stack-decisions.md`

U1 makes the project-wide technical choices that later units inherit.

## Facts checked for this plan (2026-12-13)
- Latest Godot stable: **4.8-stable**. Earlier line: 4.7.2-stable. The Linux editor (67 MB) and export templates (1.35 GB) can be downloaded from this cloud environment.
- GDScript test frameworks: **gdUnit4 v6.2.3**, **GUT v9.7.1**. Both run headless from the command line.
- Neither framework offers property-based testing with automatic shrinking, which rule PBT-09 requires. A small in-house library (TOOL-02 PbtLib) is therefore needed whichever runner is chosen.

## Categories evaluated

| Category | Handling |
|---|---|
| Scalability | N/A: one local machine, at most 4 players; there is no server load. Entity-count budgets are set in U2 and U4 |
| Performance | Q5 (meaning of "locked 60"), Q6 (other budgets) |
| Availability | N/A: offline game; no uptime. Crash-safe saving is covered by functional rules BR-SAVE |
| Security | Q7 (save tampering). No network, accounts or personal data in the slice. The Security extension is disabled |
| Tech stack | Q1 (Godot version), Q2 (test runner and PBT), Q3 (number format for determinism), Q4 (CI) |
| Reliability | Covered by functional rules (disconnects, damaged saves, determinism) plus the Q4 CI checks |
| Maintainability | Q8 (code-quality enforcement) |
| Usability | Covered by the accessibility requirements and the U1 functional design |

---

## Questions

Answers are asked one by one in chat and copied here word for word.

## Question 1
Which Godot version should the project use?

*Recommendation: A. It is the newest stable release, with its patch releases taken as they come out. Locking the version keeps builds reproducible.*

A) Godot 4.8 (latest stable), locked to 4.8.x patch releases

B) Godot 4.7.2 (the previous line, with more patches behind it), locked to 4.7.x

X) Other (please describe after [Answer]: tag below)

[Answer]: Godot 4.8 (Recommended)

## Question 2
Which test runner should be used (property-based tests are built on top of it either way)?

*Recommendation: A. gdUnit4 has richer assertions, built-in scene and input simulation (useful for testing input and menus) and JUnit XML reports for CI.*

A) gdUnit4, plus the in-house PbtLib (seeded generators, shrinking, seed printed on failure)

B) GUT, plus the in-house PbtLib

X) Other (please describe after [Answer]: tag below)

[Answer]: gdUnit4 + PbtLib (Recommended)

## Question 3
How should positions and speeds be stored in the simulation?

*Recommendation: A. Fixed-point integers give identical results on every machine and operating system (the Windows bonus target, and online co-op later), where floating point can differ, especially in maths functions like sine. The cost is a small helper library.*

A) Fixed-point integers (for example 1/256 of a pixel), with no floating point or trigonometry in the simulation

B) Floating point (simpler; identical on the same build and CPU type, but not guaranteed across operating systems)

X) Other (please describe after [Answer]: tag below)

[Answer]: Fixed-point integers (Recommended)

## Question 4
Where should automated tests, checks and builds run?

*Recommendation: A. Your repo is on GitHub; every push gets the tests, the determinism check, the code checks and a downloadable playtest build. (GitHub's free minutes for private repos are limited; caching Godot keeps runs short.)*

A) GitHub Actions: tests and checks on every push; a Linux playtest build at the end of each unit (downloadable from the run)

B) Only in these AI-DLC cloud sessions, with no CI service

X) Other (please describe after [Answer]: tag below)

[Answer]: GitHub Actions (Recommended)

## Question 5
How strictly should "locked 60 fps on Steam Deck" be defined and measured?

*Recommendation: B. It is strict enough to feel locked, and measurable within the slice's timeframe.*

A) Strict: no frame over 16.7 ms during a 5-minute worst-case run (4 players, the largest wave, the boss)

B) Practical: at least 99% of frames within 16.7 ms and none over 33 ms in that run, with the simulation tick under 4 ms at worst

C) Average 60 fps only

X) Other (please describe after [Answer]: tag below)

[Answer]: Practical (Recommended)

## Question 6
Do you accept these other budgets, measured on Steam Deck?

*Proposed: launch to title screen within 5 seconds; at most 1.5 GB of memory; download size under 500 MB for the slice; at least 3 hours of battery in handheld play (60 fps cap with vsync on).*

A) Yes, accept as proposed

B) Accept, but without the battery-life target

X) Other (please describe after [Answer]: tag below)

[Answer]: Accept as proposed (Recommended)

## Question 7
Should the save file resist deliberate editing (anti-cheat)?

*Recommendation: A. It is an offline game with no leaderboards in the slice. The checksum catches accidental damage; resisting deliberate editing only matters for arcade-mode leaderboards later.*

A) No: the checksum only detects accidental damage; editing your own save is allowed

B) Yes: sign or obscure the save so edits are rejected

X) Other (please describe after [Answer]: tag below)

[Answer]: No, checksum only (Recommended)

## Question 8
How strictly should code quality be enforced?

*Recommendation: A. It supports NFR-MNT-03 (code you can review) and catches AI-generated mistakes early.*

A) Strict: Godot's "untyped declaration" warnings treated as errors (every variable and function typed); `gdformat` and `gdlint` (gdtoolkit) run in CI; CI fails on any warning

B) Moderate: typing encouraged, formatting and lint run but only warn

X) Other (please describe after [Answer]: tag below)

[Answer]: Strict (Recommended)

---

## Execution Checklist (after answers are analysed)

- [x] Analyse answers for ambiguity; add follow-up questions if needed (none needed: all 8 answers chose a single listed option)
- [x] `nfr-requirements.md`: measurable NFRs for U1 and the project-wide budgets (performance, determinism, reliability, maintainability, usability, security posture), each with how it is measured; N/A categories with rationale
- [x] `tech-stack-decisions.md`: Godot version, language settings, test runner, PbtLib (meeting PBT-09: custom generators, shrinking, seeds, runner integration), number format, CI, linting, export presets; each with rationale and the alternatives considered
- [x] PBT compliance check for this stage (PBT-09 framework selection is decided here)
