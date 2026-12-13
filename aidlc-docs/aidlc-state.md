# AI-DLC State Tracking

## Project Information
- **Project Name**: Ash and Cinder (working title, taken from repository name)
- **Project Type**: Greenfield
- **Start Date**: 2026-12-13T02:01:57Z
- **Current Stage**: CONSTRUCTION - Unit 2 Movement and Combat Core, Code Generation
- **AI-DLC Version**: 1.0.1

## Workspace State
- **Existing Code**: No
- **Programming Languages**: None yet
- **Build System**: None yet
- **Project Structure**: Empty
- **Reverse Engineering Needed**: No
- **Workspace Root**: /home/deck/ash-and-cinder (was /home/user/ash-and-cinder on the machine used for U1)

## Code Location Rules
- **Application Code**: Workspace root (NEVER in aidlc-docs/)
- **Documentation**: aidlc-docs/ only
- **Structure patterns**: See code-generation.md Critical Rules

## Extension Configuration
| Extension | Enabled | Decided At |
|---|---|---|
| Security Baseline | No (revisit if online co-op is designed) | Requirements Analysis |
| Resiliency Baseline | No | Requirements Analysis |
| Property-Based Testing | Yes - Partial (PBT-02, PBT-03, PBT-07, PBT-08, PBT-09 blocking; others advisory) | Requirements Analysis |

## Execution Plan Summary
- **Total Stages**: 13 (11 execute, 2 skip/placeholder)
- **Stages to Execute**: Application Design, Units Generation, then per unit: Functional Design, NFR Requirements, NFR Design, Code Generation; then Build and Test
- **Stages to Skip**: Reverse Engineering (greenfield); Infrastructure Design (no cloud infrastructure; CI and export set up in Code Generation)

## Stage Progress
### 🔵 INCEPTION PHASE
- [x] Workspace Detection
- [-] Reverse Engineering (skipped: greenfield)
- [x] Requirements Analysis (approved)
- [x] User Stories (approved)
- [x] Workflow Planning (approved)
- [x] Application Design (approved)
- [x] Units Generation (approved)

### 🟢 CONSTRUCTION PHASE
Units (strict order): U1 Foundation, U2 Combat core, U3 Champions, U4 Enemies, U5 Co-op and stage, U6 Boss, U7 Front end
- **Current unit**: U2 Combat core (U1 Foundation complete)
- [ ] Functional Design - EXECUTE (per unit) - U1 approved; U2 approved
- [ ] NFR Requirements - EXECUTE (per unit) - U1 approved; U2 approved
- [ ] NFR Design - EXECUTE (per unit) - U1 approved; U2 approved
- [ ] Infrastructure Design - SKIP
- [ ] Code Generation - EXECUTE - U1 approved; U2 generated (all 21 plan steps done), awaiting approval; U2 playtest gate open
- [ ] Build and Test - EXECUTE

### 🟡 OPERATIONS PHASE
- [ ] Operations - PLACEHOLDER

## Current Status
- **Lifecycle Phase**: CONSTRUCTION
- **Current Stage**: U2 Movement and Combat Core - Code Generation (Part 2 complete, awaiting approval)
- **Next Stage**: U3 The Four Champions (Functional Design)
- **Status**: Awaiting approval; playtest gate checklist in `aidlc-docs/construction/u2-combat-core/code/playtest-gate.md`
- **Handoff**: next steps, open playtest feedback and environment notes in `aidlc-docs/construction/u2-combat-core/code/next-steps.md` (read this first when resuming)
