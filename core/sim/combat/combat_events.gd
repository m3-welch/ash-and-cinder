class_name CombatEvents
extends RefCounted
## SimEvent types added by U2 (domain-entities §10). Views and audio react to them; they never
## change the simulation.

const PLAYER_SPAWNED: StringName = &"player_spawned"
const POOL_FULL: StringName = &"pool_full"
const HIT_LANDED: StringName = &"hit_landed"
const HIT_BLOCKED: StringName = &"hit_blocked"
const HIT_PARRIED: StringName = &"hit_parried"
const ARMOUR_ABSORBED: StringName = &"armour_absorbed"
const WHIFFED: StringName = &"whiffed"
const LAUNCHED: StringName = &"launched"
const KNOCKED_DOWN: StringName = &"knocked_down"
const GOT_UP: StringName = &"got_up"
const LANDED: StringName = &"landed"
const GRAB_STARTED: StringName = &"grab_started"
const GRAB_BROKEN: StringName = &"grab_broken"
const THROWN: StringName = &"thrown"
const DODGE_STARTED: StringName = &"dodge_started"
const SUPER_STARTED: StringName = &"super_started"
const SUPER_NOT_READY: StringName = &"super_not_ready"
const TEAM_ATTACK_STARTED: StringName = &"team_attack_started"
const TEAM_ATTACK_UNAVAILABLE: StringName = &"team_attack_unavailable"
const METER_CHANGED: StringName = &"meter_changed"
const ATTACK_STARTED: StringName = &"attack_started"
const DEBUG_APPLIED: StringName = &"debug_applied"
