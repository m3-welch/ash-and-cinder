# Component Methods

Signatures are in typed GDScript. They define **interfaces only**. Detailed rules, numbers and edge cases are designed per unit in Functional Design. Types in `PascalCase` are simulation data classes (`RefCounted`) or resources (`Resource`).

## Shared Types

| Type | Kind | Contents (high level) |
|---|---|---|
| `InputFrame` | RefCounted | Per-player, per-tick: movement direction (x and depth), and for each action (light, heavy, jump, dodge, special/super, grab, block or parry, team, pause): held, pressed or released |
| `Intent` | RefCounted | What a fighter wants this tick: movement plus a requested action. Players produce it from input; enemies produce it from their brain |
| `TickResult` | RefCounted | `tick: int`, `events: Array[SimEvent]` |
| `SimEvent` | RefCounted | `type: StringName`, `tick: int`, `payload: Dictionary` |
| `Snapshot` | RefCounted | A full deep copy of `WorldState` |
| `PlayerAssists` | RefCounted | Per player: simplified combos, damage-taken scale, parry-window scale |
| `Vec3` | Value | Positions are `x` (along the stage), `z` (depth) and `y` (height). Stored in fixed-point or float, decided in NFR Requirements (determinism) |

---

## SIM-01 GameSimulation

```gdscript
class_name GameSimulation extends RefCounted
func _init(config: SimConfig, stage: StageData, defs: GameDefs, seed: int) -> void
func tick(inputs: Dictionary) -> TickResult        # inputs: player_id -> InputFrame
func get_state() -> WorldState                     # read-only use by the view
func snapshot() -> Snapshot
func restore(snap: Snapshot) -> void
func state_hash() -> int                           # determinism checks
func set_player_assists(player_id: int, assists: PlayerAssists) -> void
func set_rules(friendly_fire: bool) -> void
```

## SIM-02 WorldState

```gdscript
class_name WorldState extends RefCounted
var tick: int
var rng_state: int
var fighters: Dictionary            # entity_id -> Fighter
var projectiles: Array[Projectile]
var party: PartyState
var stage_progress: StageProgress
var camera_bounds: Rect2            # x and depth limits enforced on players
func players() -> Array[Fighter]
func enemies() -> Array[Fighter]
func duplicate_deep() -> WorldState
```

## SIM-03 Fighter

```gdscript
class_name Fighter extends RefCounted
var id: int
var team: int                       # PLAYERS or ENEMIES
var def: Resource                   # ClassDef, EnemyDef or BossDef
var pos: Vector3                    # x, y (height), z (depth)
var vel: Vector3
var facing: int                     # -1 or 1
var health: int
var max_health: int
var state: StringName
var move: MoveDef                   # null when not in a move
var move_frame: int
var hitstop: int
var hitstun: int
var juggle_count: int
var armour_mode: StringName         # NONE, NEVER_FLINCH...
func is_airborne() -> bool
func can_act() -> bool
```

## SIM-04 ActionStateMachine

```gdscript
class_name ActionStateMachine extends RefCounted
func step(f: Fighter, intent: Intent, world: WorldState) -> Array[SimEvent]
func request(f: Fighter, action: StringName) -> bool       # false if not allowed now
func active_hitboxes(f: Fighter) -> Array[Hitbox]
func hurtboxes(f: Fighter) -> Array[Hurtbox]
```

## SIM-05 InputBuffer

```gdscript
class_name InputBuffer extends RefCounted
func push(frame: InputFrame) -> void
func pressed_within(action: StringName, window: int) -> bool
func consume_if_pressed(action: StringName, window: int) -> bool
func to_intent(assists: PlayerAssists) -> Intent
```

## SIM-06 CombatResolver

```gdscript
class_name CombatResolver extends RefCounted
func resolve(world: WorldState, config: SimConfig) -> Array[SimEvent]
func overlaps(hit: Hitbox, hurt: Hurtbox, depth_tolerance: float) -> bool
func apply_hit(attacker: Fighter, target: Fighter, move: MoveDef, world: WorldState) -> SimEvent
```

## SIM-07 MeterSystem

```gdscript
class_name MeterSystem extends RefCounted
func on_damage(dealer: Fighter, taker: Fighter, amount: int) -> void
func can_spend(player_id: int, cost: int) -> bool
func spend(player_id: int, cost: int) -> bool
func team_attack_participants(world: WorldState) -> Array[int]
```

## SIM-08 EnemyBrain and SIM-10 BossController

```gdscript
class_name EnemyBrain extends RefCounted
func think(e: Fighter, world: WorldState, coord: EnemyCoordinator) -> Intent

class_name BossController extends EnemyBrain
func current_phase(boss: Fighter) -> int
func check_phase_change(boss: Fighter) -> SimEvent    # null if no change
```

## SIM-09 EnemyCoordinator

```gdscript
class_name EnemyCoordinator extends RefCounted
func request_token(enemy_id: int, target_id: int) -> bool
func release_token(enemy_id: int) -> void
func choose_target(e: Fighter, world: WorldState) -> int
func scale_wave(wave: WaveDef, player_count: int) -> Array[EnemySpawn]
```

## SIM-11 StageDirector

```gdscript
class_name StageDirector extends RefCounted
func _init(stage: StageData) -> void
func step(world: WorldState, coord: EnemyCoordinator) -> Array[SimEvent]
func current_checkpoint() -> int
func is_stage_cleared() -> bool
```

## SIM-12 PartyManager

```gdscript
class_name PartyManager extends RefCounted
func join(player_id: int, class_id: StringName, world: WorldState) -> bool   # false if the class is taken
func leave(player_id: int, world: WorldState) -> void
func available_classes(world: WorldState) -> Array[StringName]
func step(world: WorldState) -> Array[SimEvent]       # downed, revive, timeout, wipe
```

## SIM-13 ProgressionSystem

```gdscript
class_name ProgressionSystem extends RefCounted
func award_xp(player_id: int, amount: int, world: WorldState) -> Array[SimEvent]
func level_for_xp(xp: int, curve: ProgressionCurve) -> int
func apply_level(f: Fighter, level: int, def: ClassDef) -> void
```

---

## DATA-02 StageBuilder

```gdscript
class_name StageBuilder extends RefCounted
static func build(stage_root: Node) -> StageData
static func validate(stage: StageData) -> Array[String]    # empty = valid
```

## SVC-01 GameSession (autoload)

```gdscript
extends Node   # autoload "GameSession"
signal flow_changed(from: StringName, to: StringName)
signal sim_events(result: TickResult)
func start_story(stage_id: StringName) -> void
func pause(by_player: int) -> void
func resume() -> void
func restart_from_checkpoint() -> void
func quit_to_title() -> void
func current_flow() -> StringName      # TITLE, JOIN, PLAYING, PAUSED, STAGE_CLEAR
```

## SVC-02 InputService (autoload)

```gdscript
extends Node
signal device_joined(device_id: int)
func assign_device(player_id: int, device_id: int) -> void
func release_player(player_id: int) -> void
func sample(player_id: int) -> InputFrame         # called once per tick
func rebind(player_id: int, action: StringName, event: InputEvent) -> RebindResult
func prompt_icon(player_id: int, action: StringName) -> Texture2D
```

## SVC-03 SettingsService (autoload)

```gdscript
extends Node
signal setting_changed(key: StringName, value: Variant)
func get_value(key: StringName) -> Variant
func set_value(key: StringName, value: Variant) -> bool    # false if invalid
func player_assists(player_id: int) -> PlayerAssists
```

## SVC-04 SaveService (autoload)

```gdscript
extends Node
func save_profile(profile: ProfileData) -> Error
func load_profile() -> ProfileData           # defaults if missing or rejected
static func encode(profile: ProfileData) -> PackedByteArray
static func decode(bytes: PackedByteArray) -> ProfileData   # migrates older versions
```

## SVC-05 LocalisationService

```gdscript
class_name Loc
static func t(key: StringName, args: Dictionary = {}) -> String
```

---

## Presentation (VIEW and UI)

```gdscript
# VIEW-01
class_name WorldView extends Node2D
func sync(state: WorldState) -> void
func on_events(result: TickResult) -> void

# VIEW-02
class_name FxView extends Node2D
func on_events(result: TickResult) -> void

# VIEW-03
class_name CameraView extends Camera2D
func sync(state: WorldState) -> void

# VIEW-04
class_name AudioView extends Node
func on_events(result: TickResult) -> void

# UI-01, UI-03
class_name Hud extends CanvasLayer
func sync(state: WorldState) -> void
func on_events(result: TickResult) -> void
class_name SubtitlePresenter extends Control
func show_line(speaker_key: StringName, text_key: StringName) -> void
```

## Tooling

```gdscript
class_name SimTestHarness extends RefCounted
func run(sim: GameSimulation, script: InputScript, ticks: int) -> Array[TickResult]
func assert_deterministic(make_sim: Callable, script: InputScript, ticks: int) -> void

class_name Pbt extends RefCounted
static func for_all(gens: Array[Generator], property: Callable, runs: int = 200, seed: int = -1) -> PbtResult
```
