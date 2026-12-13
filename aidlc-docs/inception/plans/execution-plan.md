# Execution Plan: Ash and Cinder Vertical Slice

**Stage**: INCEPTION - Workflow Planning
**Inputs**: `requirements.md`, `requirement-verification-questions.md`, `requirement-clarification-questions.md`, `stories.md`, `personas.md` (all approved)

---

## Detailed Analysis Summary

### Change Impact Assessment
- **User-facing changes**: Yes. The whole product is new and player-facing: 41 slice stories across 12 epics.
- **Structural changes**: Yes. A new Godot 4 project with a game-rules simulation kept separate from rendering (NFR-MNT-02), designed to allow online co-op later (FR-COP-03).
- **Data model changes**: Yes. New data for classes, enemies, waves and stage layout (NFR-MNT-01), and a versioned save file (FR-SAV-01).
- **API changes**: Internal only. Contracts between the simulation, input, rendering, UI and save systems. No external APIs.
- **NFR impact**: Yes, significant. A locked 60 fps on Steam Deck with 4 players (NFR-PRF-01); fixed-tick, deterministic combat timing (NFR-PRF-02); accessibility designed in from the start (NFR-ACC); translation-ready text (NFR-L10N); automated rule tests and CI (NFR-TST); property-based testing (Partial).

### Risk Assessment
- **Risk Level**: High. A new codebase; game feel can only be validated by human playtesting; a real-time performance budget on handheld hardware; 4-player local co-op; content that depends on an AI art pipeline outside this workflow.
- **Rollback Complexity**: Easy. Greenfield, with every stage committed to git separately.
- **Testing Complexity**: Complex. Rule logic can be tested headless (including PBT), but feel, readability and Steam Deck performance need you to run builds on real hardware.

### Key Planning Considerations
1. **Playtest gates.** You cannot judge feel from documents. Code Generation will produce a runnable Linux build at the end of each unit that has something to play, so you can steer by playing, not only by reading.
2. **Godot in the cloud.** Builds and headless tests run in this cloud environment, which needs the Godot 4 editor and export templates downloaded here. If the network blocks the download, that is flagged at the first unit.
3. **Property-based testing in GDScript.** PBT-09 (framework choice) is a blocking rule, and Godot has a smaller PBT ecosystem than mainstream languages. The choice is made in NFR Requirements.

---

## Workflow Visualization

### Mermaid Diagram

```mermaid
flowchart TD
    Start(["User Request"])

    subgraph INCEPTION["🔵 INCEPTION PHASE"]
        WD["Workspace Detection<br/><b>COMPLETED</b>"]
        RE["Reverse Engineering<br/><b>SKIPPED</b>"]
        RA["Requirements Analysis<br/><b>COMPLETED</b>"]
        US["User Stories<br/><b>COMPLETED</b>"]
        WP["Workflow Planning<br/><b>IN PROGRESS</b>"]
        AD["Application Design<br/><b>EXECUTE</b>"]
        UG["Units Generation<br/>(Planning + Generation)<br/><b>EXECUTE</b>"]
    end

    subgraph CONSTRUCTION["🟢 CONSTRUCTION PHASE"]
        FD["Functional Design<br/><b>EXECUTE</b>"]
        NFRA["NFR Requirements<br/><b>EXECUTE</b>"]
        NFRD["NFR Design<br/><b>EXECUTE</b>"]
        ID["Infrastructure Design<br/><b>SKIP</b>"]
        CG["Code Generation<br/>(Planning + Generation)<br/><b>EXECUTE</b>"]
        BT["Build and Test<br/><b>EXECUTE</b>"]
    end

    subgraph OPERATIONS["🟡 OPERATIONS PHASE"]
        OPS["Operations<br/><b>PLACEHOLDER</b>"]
    end

    Start --> WD
    WD -.-> RE
    WD --> RA
    RA --> US
    US --> WP
    WP --> AD
    AD --> UG
    UG --> FD
    FD --> NFRA
    NFRA --> NFRD
    NFRD -.-> ID
    NFRD --> CG
    CG -.->|Next Unit| FD
    CG --> BT
    BT -.-> OPS
    BT --> End(["Complete"])

    style WD fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style RA fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style US fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style WP fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style CG fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style BT fill:#4CAF50,stroke:#1B5E20,stroke-width:3px,color:#fff
    style RE fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style ID fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style AD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style UG fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style FD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style NFRA fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style NFRD fill:#FFA726,stroke:#E65100,stroke-width:3px,stroke-dasharray: 5 5,color:#000
    style OPS fill:#BDBDBD,stroke:#424242,stroke-width:2px,stroke-dasharray: 5 5,color:#000
    style INCEPTION fill:#BBDEFB,stroke:#1565C0,stroke-width:3px,color:#000
    style CONSTRUCTION fill:#C8E6C9,stroke:#2E7D32,stroke-width:3px,color:#000
    style OPERATIONS fill:#FFF59D,stroke:#F57F17,stroke-width:3px,color:#000
    style Start fill:#CE93D8,stroke:#6A1B9A,stroke-width:3px,color:#000
    style End fill:#CE93D8,stroke:#6A1B9A,stroke-width:3px,color:#000

    linkStyle default stroke:#333,stroke-width:2px
```

### Text Alternative

```
Phase 1: INCEPTION
- Workspace Detection     COMPLETED
- Reverse Engineering     SKIPPED (greenfield)
- Requirements Analysis   COMPLETED
- User Stories            COMPLETED
- Workflow Planning       IN PROGRESS
- Application Design      EXECUTE
- Units Generation        EXECUTE

Phase 2: CONSTRUCTION (repeated for each unit)
- Functional Design       EXECUTE (per unit, where the unit has rules)
- NFR Requirements        EXECUTE (per unit, where the unit has NFRs)
- NFR Design              EXECUTE (per unit, where NFR Requirements ran)
- Infrastructure Design   SKIP
- Code Generation         EXECUTE (always, per unit; ends with a playable build where possible)
Then, after all units:
- Build and Test          EXECUTE

Phase 3: OPERATIONS
- Operations              PLACEHOLDER
```

---

## Phases to Execute

### 🔵 INCEPTION PHASE
- [x] Workspace Detection (COMPLETED)
- [x] Reverse Engineering (SKIPPED)
  - **Rationale**: Greenfield; no existing code
- [x] Requirements Analysis (COMPLETED)
- [x] User Stories (COMPLETED)
- [x] Execution Plan (IN PROGRESS)
- [ ] Application Design - **EXECUTE**
  - **Rationale**: Every component is new: the fixed-tick combat simulation, the entity and state-machine model, depth-aware hit detection, enemy group coordination, the co-op camera, the per-player input layer, the data loaders, UI and settings, accessibility services, the save system and the presentation layer. Their responsibilities, interfaces and dependencies need defining before they are built, and the separation of rules from rendering (NFR-MNT-02) has to be designed in from the start.
- [ ] Units Generation - **EXECUTE**
  - **Rationale**: The slice is too large for one unit, and the build order matters: the foundation (project, CI, simulation tick, input, data) has to come before combat, combat before classes and enemies, and those before the stage and boss. Smaller units give you more chances to steer, including playtest gates.

### 🟢 CONSTRUCTION PHASE
- [ ] Functional Design - **EXECUTE** (per unit; skipped for units with no game rules)
  - **Rationale**: The rules are complex: combo and cancel windows, depth tolerance, super armour and stagger, parry and block resolution, meter, juggle limits, attack tokens, scaling by player count, revive, checkpoints and experience curves. All numbers were deferred here by plan Q7. PBT-01 (identifying testable properties) is advisory, but it is done here because PBT-02 and PBT-03, which are blocking, depend on it.
- [ ] NFR Requirements - **EXECUTE** (per unit, where relevant)
  - **Rationale**: Steam Deck performance budget, determinism, tech-stack choices still to be made (the exact Godot 4.x version, the unit-test framework, the PBT framework under blocking rule PBT-09, the CI runner) and accessibility and localisation standards.
- [ ] NFR Design - **EXECUTE** (per unit, where NFR Requirements ran)
  - **Rationale**: These NFRs need specific patterns: a fixed-tick simulation driven by inputs, object pooling for effects and enemies, a draw-call and effects budget, the settings and accessibility service, and a save file that survives a crash while it is being written.
- [ ] Infrastructure Design - **SKIP**
  - **Rationale**: No cloud infrastructure, servers or deployment environment. The CI pipeline and Linux export are set up as code in the foundation unit's Code Generation, and documented in Build and Test. Revisit for online co-op (backlog BE-6).
- [ ] Code Generation - **EXECUTE** (ALWAYS, per unit)
  - **Rationale**: Implementation, automated tests (including PBT for the blocking rules) and, where the unit has something to play, a Linux build for you to playtest.
- [ ] Build and Test - **EXECUTE** (ALWAYS)
  - **Rationale**: Full build, unit and property tests, integration tests across units, the performance-test procedure for Steam Deck, and playtest checklists built from the acceptance criteria.

### 🟡 OPERATIONS PHASE
- [ ] Operations - PLACEHOLDER
  - **Rationale**: Future deployment and release workflows (for example a Steam build pipeline)

---

## Indicative Unit Breakdown (to be decided in Units Generation)

This is a starting point for discussion only. Units Generation sets the real breakdown, with your input.

| # | Indicative unit | Covers (stories) | Playable at end? |
|---|---|---|---|
| 1 | Foundation: Godot project, CI, fixed-tick simulation, per-player input, data loading, test harness, asset list | US-15 (in part), US-30, US-31 (in part) | Barely: one box moving on a test floor |
| 2 | Movement and combat core | US-04 to US-14 | Yes: one stand-in fighter against training dummies |
| 3 | The four champions | US-16 to US-19 | Yes: all four classes |
| 4 | Enemies and group behaviour | US-20 to US-23 | Yes: fights against villagers and demons |
| 5 | Co-op flow, camera, stage, checkpoints, revive, progression | US-02, US-03, US-06, US-24, US-25, US-27 to US-29 | Yes: the plague village, without the boss |
| 6 | The possessed priest | US-26 | Yes: the full slice |
| 7 | Front end, settings, accessibility, save, performance pass | US-01, US-31 to US-41 | Yes: the complete slice |

---

## Estimated Timeline

- **Total stages**: 11 executed (5 already complete) and 2 skipped. Infrastructure Design is skipped, and Operations is a placeholder.
- **Approval gates still to come**: about 4 to 5 for each unit (Functional Design, NFR Requirements, NFR Design, Code Generation plan and Code Generation result), plus Application Design, Units Generation and Build and Test. With about 7 units, that is roughly 30 to 40 gates.
- **Duration**: This depends on how quickly you review and playtest, so no reliable estimate is possible. The playtest gates are where the human steering happens, and they are deliberately not rushed.

## Success Criteria

- **Primary goal**: A playable vertical slice that passes your playtesting, and a public AI-DLC record showing how human decisions shaped it.
- **Key deliverables**:
  - A Godot 4 project with a Linux and Steam Deck build of the slice: one Act 2 plague-village stage, all four classes, 1 to 4 local players and the possessed-priest boss
  - Automated rule tests and property-based tests, run in CI
  - An asset list recording the source, licence and approval of every asset
  - The complete `aidlc-docs/` record
- **Quality gates**:
  - All 30 Must stories meet their acceptance criteria
  - The blocking PBT rules (PBT-02, 03, 07, 08, 09) are satisfied
  - A locked 60 fps on Steam Deck in the worst-case fight (US-38)
  - The accessibility settings in US-31 to US-37 work
  - You approve the feel at each playtest gate
