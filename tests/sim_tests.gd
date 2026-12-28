extends SceneTree
## Headless tests for the ORBAT grey-box simulation (no rendering needed).
## Run:  godot --headless --path . --script res://tests/sim_tests.gd

var passes := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("\n==== %d passed, %d failed ====" % [passes, fails])
	quit(0 if fails == 0 else 1)


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("  PASS  ", msg)
	else:
		fails += 1
		print("  FAIL  ", msg)


func _world(w: int, h: int, seed_val: int = 1234, ai: bool = false) -> SimWorld:
	var m := GridMapSim.new(w, h)
	var wd := SimWorld.new(m)
	wd.rng.seed = seed_val
	wd.ai_enabled = ai
	return wd


func _add_zone(wd: SimWorld, zname: String, center: Vector2, radius: float, owner: int, capturable: bool = true, income: float = 2.0) -> Zone:
	var z := Zone.new()
	z.name = zname
	z.center = center
	z.radius = radius
	z.owner = owner
	z.capturable = capturable
	z.income = income
	wd.add_zone(z)
	return z


func _step(wd: SimWorld, seconds: float, dt: float = 0.05) -> void:
	var n := int(round(seconds / dt))
	for i in n:
		wd.step(dt)


func _run() -> void:
	test_move()
	test_obstacle_path()
	test_capture_channel()
	test_channel_interrupt()
	test_fire_breaks_channel()
	test_combat_and_suppression()
	test_cover_mitigation()
	test_pin_and_unpin()
	test_rout_and_rally_safe_zone()
	test_rout_blocked_by_enemy_at_zone()
	test_cut_off_disperses()
	test_call_in()
	test_commander()


func test_move() -> void:
	print("\n[1] movement order")
	var wd := _world(20, 20)
	var s := wd.spawn_squad(0, Vector2(2.5, 2.5))
	check(s.order_move(Vector2(12.5, 12.5), wd.map), "move order accepted")
	_step(wd, 0.5)
	check(s.state == Squad.State.MOVING, "state is MOVING while on the path (%s)" % s.state_name())
	_step(wd, 12.0)
	check(s.pos.distance_to(Vector2(12.5, 12.5)) < 0.3, "squad reaches the ordered destination (pos=%s)" % str(s.pos))
	check(s.order_kind == &"hold" and s.state == Squad.State.IDLE, "squad returns to HOLD/IDLE on arrival")


func test_obstacle_path() -> void:
	print("\n[2] obstacle pathing + LOS")
	var wd := _world(20, 14)
	for y in 12:
		wd.map.set_tile(8, y, GridMapSim.Terrain.BUILDING)  # wall x=8, y=0..11; gap at y=12..13
	var s := wd.spawn_squad(0, Vector2(3.5, 4.5))
	s.order_move(Vector2(13.5, 4.5), wd.map)
	var stayed_walkable := true
	var used_gap := false
	for i in 1200:
		wd.step(0.05)
		if not wd.map.is_walkable_at(s.pos):
			stayed_walkable = false
		if s.pos.x > 8.0 and s.pos.y > 11.0:
			used_gap = true
		if s.order_kind == &"hold" and s.pos.distance_to(Vector2(13.5, 4.5)) < 0.4:
			break
	check(stayed_walkable, "path never enters a blocked cell")
	check(s.pos.distance_to(Vector2(13.5, 4.5)) < 0.3, "squad routes around the wall (pos=%s)" % str(s.pos))
	check(used_gap, "route passes through the gap")
	check(not wd.map.has_los(Vector2(3.5, 4.5), Vector2(13.5, 4.5)), "buildings block line of sight")
	check(wd.map.has_los(Vector2(3.5, 12.5), Vector2(13.5, 12.5)), "line of sight is clear through the gap")


func test_capture_channel() -> void:
	print("\n[3] capture channel -> income")
	var wd := _world(20, 12)
	var z := _add_zone(wd, "TEST", Vector2(5.5, 5.5), 2.0, -1, true, 2.0)
	var s := wd.spawn_squad(0, Vector2(5.5, 5.5))
	_step(wd, 0.2)
	check(s.channeling, "stationary squad channels in a capturable zone")
	_step(wd, 7.5)
	check(z.owner == 0, "neutral zone flips to BLUFOR after an uncontested channel (owner=%d)" % z.owner)
	_step(wd, 0.1)
	check(is_equal_approx(wd.income_rate[0], SimWorld.BASE_TRICKLE + 2.0), "holding the zone raises income rate (%.2f/s)" % wd.income_rate[0])
	check(s.state == Squad.State.IDLE, "squad stops channeling once it owns the zone (%s)" % s.state_name())


func test_channel_interrupt() -> void:
	print("\n[4] interrupted channel decays, does not reset")
	var wd := _world(24, 10)
	var z := _add_zone(wd, "DECAY", Vector2(5.5, 5.5), 2.0, -1)
	var s := wd.spawn_squad(0, Vector2(5.5, 5.5))
	_step(wd, 3.0)
	var before := absf(z.capture)
	check(before > 0.3 and z.owner == -1, "partial progress built (%.2f)" % before)
	s.order_move(Vector2(18.0, 5.5), wd.map)
	_step(wd, 0.4)
	var after := absf(z.capture)
	check(after < before, "progress decays after the channel breaks (%.2f -> %.2f)" % [before, after])
	check(after > 0.05, "progress decays instead of resetting")


func test_fire_breaks_channel() -> void:
	print("\n[5] taking fire breaks the capture channel")
	var wd := _world(24, 12)
	_add_zone(wd, "HOT", Vector2(5.5, 5.5), 2.0, -1)
	var s := wd.spawn_squad(0, Vector2(5.5, 5.5))
	wd.spawn_squad(1, Vector2(12.5, 5.5))  # 7 cells away, in range with LOS
	var saw_channel := false
	var saw_break := false
	for i in 100:
		wd.step(0.05)
		if s.channeling:
			saw_channel = true
		if saw_channel and not s.channeling and s.channel_break_timer > 0.0:
			saw_break = true
		if s.is_dead() or s.routing:
			break
	check(saw_channel, "squad channels while not under fire")
	check(saw_break, "a hit interrupts the channel")
	check(s.under_fire_timer > 0.0, "squad is flagged as under fire")


func test_combat_and_suppression() -> void:
	print("\n[6] auto-engage, firepower scaling, suppression")
	var wd := _world(24, 12, 777)
	var a := wd.spawn_squad(0, Vector2(3.5, 5.5))
	var b := wd.spawn_squad(1, Vector2(10.5, 5.5))
	var max_supp_a := 0.0
	var max_supp_b := 0.0
	var saw_attack := false
	for i in 200:
		wd.step(0.05)
		max_supp_a = maxf(max_supp_a, a.suppression)
		max_supp_b = maxf(max_supp_b, b.suppression)
		if a.state == Squad.State.ATTACKING and b.state == Squad.State.ATTACKING:
			saw_attack = true
	check(saw_attack, "squads in range with LOS auto-engage each other")
	check(a.strength < a.max_strength and b.strength < b.max_strength, "both sides take damage (a=%.2f b=%.2f)" % [a.strength, b.strength])
	check(max_supp_a > 0.15 and max_supp_b > 0.15, "sustained fire builds suppression (%.2f / %.2f)" % [max_supp_a, max_supp_b])
	# Remove the enemy: suppression should decay.
	b.strength = 0.0
	var supp_before := a.suppression
	_step(wd, 2.5)
	check(a.suppression < supp_before - 0.05 or a.is_dead(), "suppression decays once fire lifts (%.2f -> %.2f)" % [supp_before, a.suppression])
	# Morale break -> either routing or a corpse.
	check(a.morale < 1.0, "morale drops under fire (%.2f)" % a.morale)


func _cover_trial(use_cover: bool) -> Array:
	var wd := _world(24, 12, 4242)
	if use_cover:
		wd.map.set_tile(10, 5, GridMapSim.Terrain.SANDBAGS)
	wd.spawn_squad(0, Vector2(3.5, 5.5))
	var dfd := wd.spawn_squad(1, Vector2(10.5, 5.5))
	var max_supp := 0.0
	for i in 240:
		wd.step(0.05)
		max_supp = maxf(max_supp, dfd.suppression)
	return [dfd.max_strength - dfd.strength, max_supp, dfd.cover_now]


func test_cover_mitigation() -> void:
	print("\n[7] cover mitigates damage and suppression")
	var open_res := _cover_trial(false)
	var cover_res := _cover_trial(true)
	print("    open: dmg=%.2f supp=%.2f cover=%d | cover: dmg=%.2f supp=%.2f cover=%d" % [open_res[0], open_res[1], open_res[2], cover_res[0], cover_res[1], cover_res[2]])
	check(cover_res[2] == GridMapSim.COVER_FULL, "defender on sandbags counts as full cover")
	check(cover_res[0] < open_res[0], "defender in cover takes less damage than in the open (%.2f < %.2f)" % [cover_res[0], open_res[0]])
	check(cover_res[1] < open_res[1], "defender in cover builds less suppression (%.2f < %.2f)" % [cover_res[1], open_res[1]])


func test_pin_and_unpin() -> void:
	print("\n[8] pinned units cannot advance; unpin resumes the order")
	var wd := _world(30, 4)
	var s := wd.spawn_squad(0, Vector2(2.5, 1.5))
	s.order_attack_move(Vector2(26.5, 1.5), wd.map)
	s.suppression = 1.0
	_step(wd, 0.1)
	check(s.pinned and s.state == Squad.State.PINNED, "suppression >= 1.0 pins the squad (%s)" % s.state_name())
	var x0 := s.pos.x
	_step(wd, 1.0)
	check(s.pos.x - x0 < 0.05, "pinned squad does not advance (moved %.3f cells)" % (s.pos.x - x0))
	s.suppression = 0.3
	_step(wd, 2.0)
	check(not s.pinned, "suppression <= 0.5 unpins the squad")
	check(s.pos.x - x0 > 1.0, "unpinned squad resumes its attack-move (moved %.2f cells)" % (s.pos.x - x0))


func test_rout_and_rally_safe_zone() -> void:
	print("\n[9] rout -> rally at a safe held zone")
	var wd := _world(24, 14, 99)
	var home := _add_zone(wd, "HOME", Vector2(3.5, 3.5), 2.0, 0, false, 1.0)
	var s := wd.spawn_squad(0, Vector2(11.5, 7.5))
	var e := wd.spawn_squad(1, Vector2(20.5, 10.5))
	e.passive = true
	s.break_morale(wd)
	check(s.routing and s.state == Squad.State.ROUTING or s.routing, "squad enters ROUTING when morale breaks")
	_step(wd, 0.1)
	check(s.state == Squad.State.ROUTING, "state is ROUTING while falling back")
	check(not s.order_move(Vector2(12.0, 2.0), wd.map), "routing squad ignores new orders")
	_step(wd, 6.0)
	check(not s.routing, "squad rallies at the held zone")
	check(s.morale >= 0.5, "morale recovers on rally (%.2f)" % s.morale)
	check(home.contains(s.pos), "rallied squad is inside the held zone")


func test_rout_blocked_by_enemy_at_zone() -> void:
	print("\n[10] routed squad does not rally while the zone is unsafe")
	var wd := _world(24, 14, 99)
	var home := _add_zone(wd, "HOME", Vector2(3.5, 3.5), 2.0, 0, false, 1.0)
	var s := wd.spawn_squad(0, Vector2(11.5, 7.5))
	var e := wd.spawn_squad(1, Vector2(3.5, 3.5))
	e.passive = true
	s.break_morale(wd)
	_step(wd, 8.0)
	check(s.routing, "squad keeps waiting because an enemy is at the held zone")
	check(s.pos.distance_to(home.center) < 3.0, "routed squad reached the zone area (%.1f cells from centre)" % s.pos.distance_to(home.center))
	e.strength = 0.0
	_step(wd, 2.5)
	check(not s.routing, "squad rallies once the zone is safe")


func test_cut_off_disperses() -> void:
	print("\n[11] cut-off broken squad disperses")
	var wd := _world(20, 10)
	var s := wd.spawn_squad(0, Vector2(8.5, 4.5))
	s.break_morale(wd)
	_step(wd, 0.2)
	check(s.is_dead() and s.state == Squad.State.DEAD, "broken squad with no held zone disperses")
	check(wd.squads_dispersed[0] == 1, "dispersal is counted")
	check(wd.squads_lost[0] == 0, "dispersal is not counted as a kill")


func test_call_in() -> void:
	print("\n[12] call-in from home staging")
	var wd := _world(20, 14)
	_add_zone(wd, "BLUE HOME", Vector2(4.5, 9.5), 3.0, 0, false, 1.5)
	wd.requisition[0] = 80.0
	var sq := wd.call_in(0)
	check(sq != null, "call-in spawns a squad")
	check(is_equal_approx(wd.requisition[0], 30.0), "call-in deducts 50 requisition")
	check(sq != null and sq.pos.distance_to(Vector2(4.5, 9.5)) < 3.5, "squad arrives inside home staging")
	check(wd.call_in(0) == null, "call-in enforces its cooldown")
	wd.call_in_cd[0] = 0.0
	wd.requisition[0] = 10.0
	check(wd.call_in(0) == null, "call-in refused without enough requisition")


func test_commander() -> void:
	print("\n[13] OPFOR commander spends income and assigns attack-moves")
	var wd := _world(30, 20, 5, true)
	_add_zone(wd, "BLUE HOME", Vector2(4.5, 15.5), 3.0, 0, false, 1.5)
	_add_zone(wd, "RED HOME", Vector2(25.5, 4.5), 3.0, 1, false, 1.5)
	_add_zone(wd, "MID", Vector2(15.5, 10.5), 3.0, -1, true, 2.0)
	wd.spawn_squad(0, Vector2(6.5, 14.5))
	var e1 := wd.spawn_squad(1, Vector2(24.5, 5.5))
	var e2 := wd.spawn_squad(1, Vector2(23.5, 7.5))
	wd.requisition[1] = 55.0
	var e1_start := e1.pos
	var e2_start := e2.pos
	_step(wd, 9.0)
	check(e1.pos.distance_to(e1_start) > 1.0 or e2.pos.distance_to(e2_start) > 1.0, "OPFOR squads received attack-move orders")
	check(wd.team_squad_count(1) >= 3, "OPFOR commander called in a reinforcement (squads=%d)" % wd.team_squad_count(1))
