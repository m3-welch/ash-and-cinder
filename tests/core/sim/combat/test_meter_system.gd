extends PbtTestSuite
## MeterSystem examples (BR-MTR, BR-TEAM, BR-FF-03) and P12, P21.

const TEAM: int = InputFrame.BTN_TEAM
const SUPER: int = InputFrame.BTN_SUPER


func test_super_spends_a_segment() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	f.meter = 2500
	fx.tap(0, SUPER)
	assert_int(f.state).is_equal(FighterState.SUPER)
	assert_int(f.meter).is_equal(1500)
	assert_int(fx.count(CombatEvents.SUPER_STARTED)).is_equal(1)


func test_super_is_invulnerable_through_its_start_up() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	f.meter = 1000
	fx.tap(0, SUPER)
	var startup: int = fx.moves().get_move(f.move_id, MoveTable.M_STARTUP)
	for i: int in range(startup - 1):
		assert_bool(ctx.hurtbox_active(f)).is_false()
		fx.tick()
	fx.run(2)
	assert_bool(ctx.hurtbox_active(f)).is_true()


func test_super_hits_enemies_but_never_teammates() -> void:
	var fx := CombatFixture.make(2, 1)
	fx.sim.set_rules(true)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	CombatFixture.place(fx.p(1), 126, 162, -1)
	fx.p(0).meter = 1000
	fx.tap(0, SUPER)
	fx.run(40)
	assert_int(fx.d(0).health).is_less(fx.d(0).health_max)
	assert_int(fx.p(1).health).is_equal(fx.p(1).health_max)


func test_meter_is_clamped_to_three_segments() -> void:
	var fx := CombatFixture.make(1)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	var f: Fighter = fx.p(0)
	ctx.add_meter(f, 5000)
	assert_int(f.meter).is_equal(3000)
	ctx.add_meter(f, -9000)
	assert_int(f.meter).is_equal(0)


func test_team_attack_with_two_ready_players() -> void:
	var fx := CombatFixture.make(2, 2)
	fx.p(0).meter = 2000
	fx.p(1).meter = 3000
	fx.tap(0, TEAM)
	assert_int(fx.count(CombatEvents.TEAM_ATTACK_STARTED)).is_equal(1)
	assert_int(fx.p(0).meter).is_equal(0)
	assert_int(fx.p(1).meter).is_equal(1000)
	assert_int(fx.p(0).state).is_equal(FighterState.TEAM_ATTACK)
	assert_int(fx.p(1).state).is_equal(FighterState.TEAM_ATTACK)
	assert_int(fx.p(0).team_size).is_equal(2)
	var startup: int = fx.moves().get_move(fx.p(0).move_id, MoveTable.M_STARTUP)
	fx.run(startup)
	for i: int in range(2):
		var d: Fighter = fx.d(i)
		assert_int(d.health).is_equal(d.health_max - 2 * fx.cfg().team_damage)
		assert_int(d.state).is_equal(FighterState.LAUNCHED)
	assert_int(fx.p(0).health).is_equal(fx.p(0).health_max)
	assert_int(fx.p(1).health).is_equal(fx.p(1).health_max)


func test_team_attack_needs_two_participants() -> void:
	var fx := CombatFixture.make(2)
	fx.p(0).meter = 3000
	fx.p(1).meter = 1999
	fx.tap(0, TEAM)
	assert_int(fx.count(CombatEvents.TEAM_ATTACK_UNAVAILABLE)).is_equal(1)
	assert_int(fx.p(0).meter).is_equal(3000)
	assert_int(fx.p(1).meter).is_equal(1999)
	assert_int(fx.p(0).state).is_equal(FighterState.IDLE)


func test_team_attack_needs_two_players_in_the_game() -> void:
	var fx := CombatFixture.make(1)
	fx.p(0).meter = 3000
	fx.tap(0, TEAM)
	assert_int(fx.count(CombatEvents.TEAM_ATTACK_UNAVAILABLE)).is_equal(1)
	assert_int(fx.p(0).meter).is_equal(3000)


func test_busy_player_does_not_join_or_spend() -> void:
	var fx := CombatFixture.make(3)
	for slot: int in range(3):
		fx.p(slot).meter = 2000
	fx.p(2).state = FighterState.HITSTUN
	fx.p(2).stun = 30
	fx.tap(0, TEAM)
	assert_int(fx.p(0).meter).is_equal(0)
	assert_int(fx.p(1).meter).is_equal(0)
	assert_int(fx.p(2).meter).is_equal(2000)
	assert_int(fx.p(0).team_size).is_equal(2)


func test_team_attack_misses_enemies_off_screen() -> void:
	var fx := CombatFixture.make(2, 1, StageData.DummyMode.STAND, 1, 1000)
	CombatFixture.place(fx.d(0), 900, 160)
	fx.p(0).meter = 2000
	fx.p(1).meter = 2000
	fx.tap(0, TEAM)
	fx.run(40)
	assert_int(fx.d(0).health).is_equal(fx.d(0).health_max)


## P12: after any gains, blocks and spends, meter is within 0 to 3000, and a super spends only
## when the meter covered its cost.
func test_p12_meter_stays_in_range_and_spends_are_covered() -> void:
	assert_property(
		[MeterOpGen.ops(40)],
		func(ops: Array) -> String:
			var fx := CombatFixture.make(1)
			var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
			ctx.result = TickResult.new()
			var f: Fighter = fx.p(0)
			var cfg: SimConfig = fx.cfg()
			for o: Array in ops:
				var kind: int = o[0]
				var amount: int = o[1]
				var was: int = f.meter
				match kind:
					MeterOpGen.OP_DEALT:
						ctx.add_meter(f, amount * cfg.meter_per_damage_dealt)
					MeterOpGen.OP_TAKEN:
						ctx.add_meter(f, amount * cfg.meter_per_damage_taken)
					MeterOpGen.OP_BLOCK:
						ctx.add_meter(f, amount * cfg.meter_per_block)
					MeterOpGen.OP_SUPER:
						var spent: bool = MeterSystem.try_super(ctx, f)
						ActionStateMachine.to_idle(ctx, f)
						if spent and (was < cfg.super_cost or f.meter != was - cfg.super_cost):
							return "super spent from %d to %d" % [was, f.meter]
						if not spent and f.meter != was:
							return "refused super changed meter %d to %d" % [was, f.meter]
				if f.meter < 0 or f.meter > cfg.meter_max:
					return "meter %d out of range" % f.meter
			return "",
		"P12 meter range"
	)


## P21: a team attack spends 2000 from each participant only, every participant had 2000,
## and it never starts with fewer than 2.
func test_p21_team_attack_spends_only_from_participants() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), MeterOpGen.start_meters(), InputStreamGen.fight(10, 4)],
		func(seed_value: int, meters: Array, ticks: Array) -> String:
			var fx := CombatFixture.make(4, 3, StageData.DummyMode.ATTACK, seed_value)
			for slot: int in range(4):
				var m: int = meters[slot]
				fx.p(slot).meter = m
			var cfg: SimConfig = fx.cfg()
			for t: int in range(ticks.size()):
				var inputs: Dictionary = ticks[t]
				var r: TickResult = fx.sim.tick(inputs)
				var joined: Dictionary = {}
				var supers: Dictionary = {}
				for e: SimEvent in r.events:
					if e.type == CombatEvents.TEAM_ATTACK_STARTED:
						var ids: Array = e.payload["participants"]
						if ids.size() < 2:
							return "tick %d: team attack with %d" % [r.tick, ids.size()]
						for id: int in ids:
							joined[id] = true
					elif e.type == CombatEvents.SUPER_STARTED:
						supers[e.payload["fighter"]] = true
				for e: SimEvent in r.events:
					if e.type != CombatEvents.METER_CHANGED:
						continue
					var who: int = e.payload["fighter"]
					var old: int = e.payload["old"]
					var now_meter: int = e.payload["new"]
					var spent: int = old - now_meter
					if spent <= 0:
						continue
					if spent == cfg.team_cost and joined.has(who):
						if old < cfg.team_cost:
							return "tick %d: participant had %d" % [r.tick, old]
						continue
					if spent == cfg.super_cost and supers.has(who):
						continue
					return "tick %d: fighter %d lost %d meter" % [r.tick, who, spent]
			return "",
		"P21 team attack spends",
		Pbt.FIGHT_RUNS
	)
