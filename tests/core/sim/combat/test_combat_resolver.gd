extends PbtTestSuite
## CombatResolver examples (BR-HIT, BR-DEF, BR-JUG, BR-FF, BR-ASST-01) and P13, P15, P19, P22.

const L: int = InputFrame.BTN_LIGHT
const H: int = InputFrame.BTN_HEAVY


func _id(fx: CombatFixture, move_name: StringName) -> int:
	return fx.moves().move_index(move_name)


## Player 1 at x 100 facing right, dummy 24 px in front facing it.
func _near_dummy(mode: int = StageData.DummyMode.STAND) -> CombatFixture:
	var fx := CombatFixture.make(1, 1, mode)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	return fx


## Two players 24 px apart facing each other, friendly fire as given.
func _two_players(friendly_fire: bool) -> CombatFixture:
	var fx := CombatFixture.make(2)
	fx.sim.set_rules(friendly_fire)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.p(1), 124, 160, -1)
	return fx


func test_light_hit_deals_damage_hitstun_knockback_and_hitstop() -> void:
	var fx := _near_dummy()
	var d: Fighter = fx.d(0)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(1)
	assert_int(d.health).is_equal(d.health_max - 30)
	assert_int(d.state).is_equal(FighterState.HITSTUN)
	assert_int(d.vx).is_greater(0)
	assert_int(d.hitstop).is_equal(5)
	assert_int(fx.p(0).hitstop).is_equal(5)


func test_hitstop_follows_the_hitstop_setting() -> void:
	var fx := _near_dummy()
	fx.sim.set_rules(false, 50)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.d(0).hitstop).is_equal(2)
	fx = _near_dummy()
	fx.sim.set_rules(false, 0)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.d(0).hitstop).is_equal(0)
	assert_int(fx.d(0).state).is_equal(FighterState.HITSTUN)


func test_hit_lands_once_per_move_instance() -> void:
	var fx := _near_dummy()
	fx.tap(0, L)
	fx.run(15)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(1)


func test_block_from_the_front_stops_damage_and_gives_meter() -> void:
	var fx := _near_dummy(StageData.DummyMode.BLOCK)
	fx.run(2)
	var d: Fighter = fx.d(0)
	assert_int(d.state).is_equal(FighterState.BLOCK)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.count(CombatEvents.HIT_BLOCKED)).is_equal(1)
	assert_int(d.health).is_equal(d.health_max)
	assert_int(d.state).is_equal(FighterState.BLOCKSTUN)
	assert_int(fx.p(0).meter).is_equal(30 * fx.cfg().meter_per_block)
	assert_int(d.meter).is_equal(30 * fx.cfg().meter_per_block)


func test_block_does_not_stop_a_hit_from_behind() -> void:
	var fx := _near_dummy(StageData.DummyMode.BLOCK)
	fx.d(0).facing = 1
	fx.run(2)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(1)


func test_parry_staggers_the_attacker() -> void:
	var fx := _two_players(true)
	fx.p(1).defence_mode = FighterKit.Defence.PARRY
	fx.hold(0, L)
	fx.hold(1, InputFrame.BTN_DEFEND)
	fx.tick()
	fx.release_all()
	fx.run(4)
	assert_int(fx.count(CombatEvents.HIT_PARRIED)).is_equal(1)
	assert_int(fx.p(0).state).is_equal(FighterState.STAGGER)
	assert_int(fx.p(0).stun).is_equal(fx.cfg().parry_stagger)
	assert_int(fx.p(1).health).is_equal(fx.p(1).health_max)


func test_super_armour_takes_damage_without_reacting() -> void:
	var fx := _two_players(true)
	var t: Fighter = fx.p(1)
	t.defence_mode = FighterKit.Defence.SUPER_ARMOUR
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.count(CombatEvents.ARMOUR_ABSORBED)).is_equal(1)
	assert_int(t.health).is_equal(t.health_max - 15)
	assert_int(t.state).is_equal(FighterState.IDLE)


func test_staggers_armour_flag_staggers_an_armoured_target() -> void:
	var fx := _two_players(true)
	var light: int = _id(fx, &"standin_light_1")
	var row: PackedInt32Array = fx.moves().moves[light]
	row[MoveTable.M_FLAGS] |= MoveTable.F_STAGGERS_ARMOUR
	fx.moves().moves[light] = row
	fx.p(1).defence_mode = FighterKit.Defence.SUPER_ARMOUR
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.p(1).state).is_equal(FighterState.STAGGER)
	assert_int(fx.p(1).stun).is_equal(fx.cfg().armour_stagger)


func test_unblockable_move_breaks_block() -> void:
	var fx := _near_dummy(StageData.DummyMode.BLOCK)
	var light: int = _id(fx, &"standin_light_1")
	var row: PackedInt32Array = fx.moves().moves[light]
	row[MoveTable.M_FLAGS] &= ~MoveTable.F_BLOCKABLE
	fx.moves().moves[light] = row
	fx.run(2)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(1)


func test_friendly_fire_off_never_hits_a_teammate() -> void:
	var fx := _two_players(false)
	fx.tap(0, L)
	fx.run(10)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(0)
	assert_int(fx.p(1).health).is_equal(fx.p(1).health_max)


func test_friendly_fire_on_deals_half_damage_and_no_meter() -> void:
	var fx := _two_players(true)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.p(1).health).is_equal(fx.p(1).health_max - 15)
	assert_int(fx.p(1).state).is_equal(FighterState.HITSTUN)
	assert_int(fx.p(0).meter).is_equal(0)
	assert_int(fx.p(1).meter).is_equal(0)


func test_damage_taken_assist_applies_after_friendly_fire() -> void:
	var fx := _two_players(true)
	var a := PlayerAssists.new()
	a.damage_taken_pct = 50
	fx.sim.set_player_assists(1, a)
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.p(1).health).is_equal(fx.p(1).health_max - 7)


func test_meter_gains_for_dealing_and_taking_damage() -> void:
	var fx := _near_dummy()
	fx.tap(0, L)
	fx.run(4)
	assert_int(fx.p(0).meter).is_equal(30 * fx.cfg().meter_per_damage_dealt)
	assert_int(fx.d(0).meter).is_equal(30 * fx.cfg().meter_per_damage_taken)


func test_mutual_hits_in_one_tick_both_land() -> void:
	var fx := _two_players(true)
	fx.hold(0, L)
	fx.hold(1, L)
	fx.tick()
	fx.release_all()
	fx.run(4)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(2)
	assert_int(fx.p(0).health).is_less(fx.p(0).health_max)
	assert_int(fx.p(1).health).is_less(fx.p(1).health_max)


func test_launcher_launches_and_landing_knocks_down() -> void:
	var fx := _near_dummy()
	var d: Fighter = fx.d(0)
	fx.tap(0, L)
	fx.run(6)
	fx.tap(0, H)
	for i: int in range(20):
		if d.state == FighterState.LAUNCHED:
			break
		fx.tick()
	assert_int(d.state).is_equal(FighterState.LAUNCHED)
	assert_int(fx.count(CombatEvents.LAUNCHED)).is_equal(1)
	for i: int in range(120):
		if d.state != FighterState.LAUNCHED:
			break
		fx.tick()
	assert_int(d.state).is_equal(FighterState.KNOCKDOWN)


func test_knocked_down_fighter_cannot_be_hit_then_gets_up_invulnerable() -> void:
	var fx := _near_dummy()
	var d: Fighter = fx.d(0)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	d.state = FighterState.KNOCKDOWN
	d.state_tick = 0
	assert_bool(ctx.hurtbox_active(d)).is_false()
	fx.run(fx.cfg().knockdown_ticks)
	assert_int(d.state).is_equal(FighterState.GETUP)
	assert_bool(ctx.hurtbox_active(d)).is_false()
	fx.run(fx.cfg().getup_ticks)
	assert_int(d.state).is_equal(FighterState.IDLE)
	assert_int(d.invuln).is_equal(fx.cfg().wake_invuln_ticks)
	assert_bool(ctx.hurtbox_active(d)).is_false()
	fx.run(fx.cfg().wake_invuln_ticks)
	assert_bool(ctx.hurtbox_active(d)).is_true()


func test_juggle_lift_decays_and_the_cap_makes_the_target_untouchable() -> void:
	var fx := _near_dummy()
	var d: Fighter = fx.d(0)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	ctx.result = TickResult.new()
	var light: int = _id(fx, &"standin_light_1")
	var a: Fighter = fx.p(0)
	d.y = Fx.from_px(20)
	d.state = FighterState.LAUNCHED
	var lifts: Array[int] = []
	for i: int in range(fx.cfg().juggle_cap):
		CombatResolver._react(ctx, a, light, d)
		lifts.append(d.vy)
	assert_array(lifts).is_equal([768, 614, 460, 307, 153])
	assert_bool(d.untouchable).is_true()
	assert_bool(ctx.hurtbox_active(d)).is_false()


func test_fighter_at_zero_health_is_knocked_down_and_refilled() -> void:
	var fx := _near_dummy()
	var d: Fighter = fx.d(0)
	d.health = 10
	fx.tap(0, L)
	fx.run(4)
	assert_bool(d.ko).is_true()
	assert_int(d.health).is_equal(0)
	fx.settle(d, 400)
	assert_bool(d.ko).is_false()
	assert_int(d.health).is_equal(d.health_max)


## P13: whatever a player does to a launched target, it takes at most 5 air hits and lands
## within a bounded time.
func test_p13_juggles_always_end() -> void:
	assert_property(
		[HitSequenceGen.presses(30)],
		func(steps: Array) -> String:
			var fx := _near_dummy()
			var d: Fighter = fx.d(0)
			fx.p(0).meter = 3000
			fx.tap(0, L)
			fx.run(6)
			fx.tap(0, H)
			var ticks: int = 0
			for s: Array in steps:
				var wait: int = s[0]
				var buttons: int = s[1]
				fx.hold(0, buttons, 1 if d.x > fx.p(0).x else -1)
				for i: int in range(wait + 1):
					fx.tick()
					fx.hold(0, 0)
					ticks += 1
					if d.juggle_hits > fx.cfg().juggle_cap:
						return "tick %d: %d air hits" % [ticks, d.juggle_hits]
			fx.release_all()
			var airborne: int = 0
			while d.state == FighterState.LAUNCHED and airborne < 400:
				fx.tick()
				airborne += 1
			if d.state == FighterState.LAUNCHED:
				return "still in the air %d ticks after the last press" % airborne
			return "",
		"P13 juggles end",
		Pbt.FIGHT_RUNS
	)


## P15: with friendly fire off, no player is ever hit, stunned or grabbed by another player.
func test_p15_no_friendly_harm_with_friendly_fire_off() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputStreamGen.fight(12, 4)],
		func(seed_value: int, ticks: Array) -> String:
			var fx := CombatFixture.make(4, 4, StageData.DummyMode.ATTACK, seed_value)
			var w: WorldState = fx.world()
			for t: int in range(ticks.size()):
				var inputs: Dictionary = ticks[t]
				var r: TickResult = fx.sim.tick(inputs)
				for e: SimEvent in r.events:
					if e.type == CombatEvents.HIT_LANDED or e.type == CombatEvents.GRAB_STARTED:
						var target_id: int = e.payload["target"]
						var target: Fighter = w.by_id(target_id)
						var team: int = e.payload.get("team", -1)
						if e.type == CombatEvents.GRAB_STARTED:
							var attacker_id: int = e.payload["attacker"]
							var g: Fighter = w.by_id(attacker_id)
							team = g.team
						if target != null and target.is_player() and team == Fighter.TEAM_PLAYERS:
							return "tick %d: %s on player %d" % [r.tick, e.type, target.slot]
			return "",
		"P15 friendly fire off",
		Pbt.FIGHT_RUNS
	)


## P19: final damage is at most base, at least 1 when base >= 1, and never rises when the
## damage-taken assist gets stronger.
func test_p19_damage_bounds_and_monotonic() -> void:
	var fx := CombatFixture.make(1)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	assert_property(
		[AssistFfGen.damage_case(), Gen.boolean()],
		func(c: Array, friendly_fire: bool) -> String:
			var base: int = c[0]
			var same: bool = c[1]
			var level: int = c[2]
			fx.world().friendly_fire = friendly_fire
			var target: Fighter = fx.p(0)
			var team: int = target.team if same else 1 - target.team
			var previous: int = -1
			for i: int in range(level, AssistFfGen.PCTS.size()):
				var a := PlayerAssists.new()
				a.damage_taken_pct = AssistFfGen.PCTS[i]
				fx.world().assists[0] = a
				var dmg: int = ctx.final_damage(base, team, target)
				if dmg > base:
					return "damage %d above base %d" % [dmg, base]
				if base >= 1 and dmg < 1:
					return "damage %d below 1 for base %d" % [dmg, base]
				if previous >= 0 and dmg > previous:
					return "stronger assist raised damage %d to %d" % [previous, dmg]
				previous = dmg
			return "",
		"P19 damage bounds"
	)


## P22: one hit index of one move instance damages each target at most once.
func test_p22_one_hit_per_target_per_hit_index() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputStreamGen.fight(12, 3)],
		func(seed_value: int, ticks: Array) -> String:
			var fx := CombatFixture.make(3, 6, StageData.DummyMode.ATTACK, seed_value)
			fx.sim.set_rules(true)
			var seen: Dictionary = {}
			for t: int in range(ticks.size()):
				var inputs: Dictionary = ticks[t]
				var r: TickResult = fx.sim.tick(inputs)
				for e: SimEvent in r.events:
					if e.type != CombatEvents.HIT_LANDED:
						continue
					var src: StringName = e.payload["source"]
					if src != &"move" and src != &"body":
						continue
					var key: String = (
						"%d/%d/%d/%d"
						% [
							e.payload["attacker"],
							e.payload["instance"],
							e.payload["row"],
							e.payload["target"]
						]
					)
					if seen.has(key):
						return "tick %d: %s hit twice" % [r.tick, key]
					seen[key] = true
			return "",
		"P22 one hit per index",
		Pbt.FIGHT_RUNS
	)
