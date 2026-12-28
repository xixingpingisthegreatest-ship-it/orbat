class_name SimWorld
extends RefCounted
## Pure simulation for the grey-box slice: map, zones, squads, economy, and a
## simple OPFOR commander. No rendering here — Demo drives `step()` at 20 Hz
## and the view layer reads the resulting state.

const SIM_DT := 0.05
const CALL_IN_COST := 50.0
const CALL_IN_COOLDOWN := 2.5
const MAX_SQUADS_PER_TEAM := 8
const AI_MAX_SQUADS := 6
const BASE_TRICKLE := 1.0
const AI_INTERVAL := 3.0
const CHANNEL_RATE_BASE := 0.15
const CHANNEL_RATE_PER_EXTRA := 0.04
const TEAM_NAMES := ["BLUFOR", "OPFOR"]

var map: GridMapSim
var zones: Array[Zone] = []
var squads: Array[Squad] = []
var requisition := [60.0, 60.0]
var income_rate := [BASE_TRICKLE, BASE_TRICKLE]
var call_in_cd := [0.0, 0.0]
var rng := RandomNumberGenerator.new()
var time := 0.0
var ai_enabled := true
var ai_timer := AI_INTERVAL
var squads_lost := [0, 0]
var squads_dispersed := [0, 0]
var events: Array[String] = []
var _next_id := 0


func _init(p_map: GridMapSim) -> void:
	map = p_map
	rng.seed = 0xC0FFEE


func add_zone(z: Zone) -> void:
	z.capture = 0.0
	z.id = zones.size()
	zones.append(z)


func zone_at(p: Vector2) -> Zone:
	for z in zones:
		if z.contains(p):
			return z
	return null


func home_zone(team: int) -> Zone:
	for z in zones:
		if not z.capturable and z.owner == team:
			return z
	return null


func spawn_squad(team: int, p: Vector2) -> Squad:
	var s := Squad.new(team, _next_id, map.clamp_to_map(p))
	_next_id += 1
	squads.append(s)
	return s


func team_squad_count(team: int) -> int:
	var n := 0
	for s in squads:
		if s.team == team and not s.is_dead():
			n += 1
	return n


func log_event(text: String) -> void:
	events.append(text)
	if events.size() > 5:
		events.pop_front()


## Spends requisition to call a fresh rifle squad in at the team's staging zone.
func call_in(team: int) -> Squad:
	if call_in_cd[team] > 0.0:
		return null
	if requisition[team] < CALL_IN_COST:
		return null
	if team_squad_count(team) >= MAX_SQUADS_PER_TEAM:
		return null
	var home := home_zone(team)
	if home == null:
		return null
	var spot := _free_spot_near(home.center, home.radius - 0.3)
	requisition[team] -= CALL_IN_COST
	call_in_cd[team] = CALL_IN_COOLDOWN
	var s := spawn_squad(team, spot)
	log_event("%s called in a rifle squad" % TEAM_NAMES[team])
	return s


func _free_spot_near(center: Vector2, _radius: float) -> Vector2:
	for ring in 6:
		for i in 12:
			var a := TAU * float(i) / 12.0 + float(ring) * 0.4
			var p := center + Vector2(cos(a), sin(a)) * (0.9 + float(ring) * 0.55)
			if not map.is_walkable_at(p):
				continue
			var occupied := false
			for s in squads:
				if not s.is_dead() and s.pos.distance_to(p) < 0.8:
					occupied = true
					break
			if not occupied:
				return p
	return center


# --------------------------------------------------------------------------
# Events
# --------------------------------------------------------------------------

func on_members_lost(s: Squad, lost: int) -> void:
	log_event("%s squad lost %d member%s" % [TEAM_NAMES[s.team], lost, "" if lost == 1 else "s"])


func on_squad_killed(s: Squad) -> void:
	squads_lost[s.team] += 1
	log_event("%s squad destroyed" % TEAM_NAMES[s.team])


func on_squad_dispersed(s: Squad) -> void:
	squads_dispersed[s.team] += 1
	log_event("%s squad dispersed (cut off)" % TEAM_NAMES[s.team])


# --------------------------------------------------------------------------
# Tick
# --------------------------------------------------------------------------

func step(dt: float) -> void:
	time += dt
	for t in 2:
		call_in_cd[t] = maxf(0.0, call_in_cd[t] - dt)

	# Income: base trickle + every held zone.
	for t in 2:
		var inc: float = BASE_TRICKLE
		for z in zones:
			if z.owner == t:
				inc += z.income
		income_rate[t] = inc
		requisition[t] += inc * dt

	# Squads (iterate a copy; dead squads stay in the list as corpses).
	for s: Squad in squads.duplicate():
		if s.is_dead():
			continue
		s.step(dt, self)

	_separate_squads()
	_update_zones(dt)

	if ai_enabled:
		ai_timer -= dt
		if ai_timer <= 0.0:
			ai_timer = AI_INTERVAL
			_commander_tick(1)


func _separate_squads() -> void:
	const MIN_DIST := 0.85
	for i in squads.size():
		var a := squads[i]
		if a.is_dead():
			continue
		for j in range(i + 1, squads.size()):
			var b := squads[j]
			if b.is_dead():
				continue
			var d := a.pos - b.pos
			var dist := d.length()
			if dist >= MIN_DIST:
				continue
			var dir := d / dist if dist > 0.001 else Vector2(1.0, 0.0)
			var push := (MIN_DIST - dist) * 0.5
			var pa := a.pos + dir * push
			var pb := b.pos - dir * push
			# Pinned/routing squads are not pushed around.
			if not a.pinned and not a.routing and map.is_walkable_at(pa):
				a.pos = pa
			if not b.pinned and not b.routing and map.is_walkable_at(pb):
				b.pos = pb


func _update_zones(dt: float) -> void:
	for z in zones:
		z.channeling[0] = 0
		z.channeling[1] = 0
		z.contested = false
		if not z.capturable:
			continue
		for s in squads:
			if s.is_dead() or not s.channeling:
				continue
			if z.contains(s.pos):
				z.channeling[s.team] += 1
		var c0: int = z.channeling[0]
		var c1: int = z.channeling[1]
		if c0 > 0 and c1 > 0:
			z.contested = true
			continue
		if c0 > 0:
			_channel(z, 0, _channel_rate(c0), dt)
		elif c1 > 0:
			_channel(z, 1, _channel_rate(c1), dt)
		else:
			# Interrupted channel: progress decays, it does not reset.
			z.capture = move_toward(z.capture, 0.0, Zone.DECAY_RATE * dt)


func _channel_rate(count: int) -> float:
	return CHANNEL_RATE_BASE + CHANNEL_RATE_PER_EXTRA * minf(2.0, float(count - 1))


func _channel(z: Zone, team: int, rate: float, dt: float) -> void:
	if z.owner == team:
		z.capture = move_toward(z.capture, 0.0, rate * 2.0 * dt)
		return
	var sign_t := -1.0 if team == 0 else 1.0
	if z.capture * sign_t < 0.0:
		# Erase the other team's partial progress first.
		z.capture = move_toward(z.capture, 0.0, Zone.ERASE_RATE * dt)
	else:
		z.capture = clampf(z.capture + sign_t * rate * dt, -1.0, 1.0)
	if absf(z.capture) >= 0.999:
		z.owner = team
		z.capture = 0.0
		log_event("%s captured %s" % [TEAM_NAMES[team], z.name])


# --------------------------------------------------------------------------
# OPFOR commander (simple skirmish brain; player is expected to do the rest)
# --------------------------------------------------------------------------

func _commander_tick(team: int) -> void:
	if requisition[team] >= CALL_IN_COST and team_squad_count(team) < AI_MAX_SQUADS and call_in_cd[team] <= 0.0:
		call_in(team)

	var owned: Array[Zone] = []
	var targets: Array[Zone] = []
	for z in zones:
		if not z.capturable:
			continue
		if z.owner == team:
			owned.append(z)
		else:
			targets.append(z)

	var assignments: Dictionary = {}
	var idle: Array[Squad] = []
	for s in squads:
		if s.team != team or s.is_dead() or s.routing or s.pinned:
			continue
		if s.move_mode == &"seek_cover":
			continue
		var waiting: bool = s.order_kind == &"hold" and s.move_mode == &"none"
		if s.state == Squad.State.IDLE or (s.state == Squad.State.ATTACKING and waiting):
			idle.append(s)
		elif s.order_kind == &"attack_move" and s.move_mode == &"none":
			idle.append(s)

	for s in idle:
		var best_z: Zone = null
		var best_score := INF
		if not targets.is_empty():
			for z in targets:
				var assigned: int = assignments.get(z.id, 0)
				var score := s.pos.distance_to(z.center) + 5.0 * float(assigned)
				if score < best_score:
					best_score = score
					best_z = z
		else:
			# Nothing left to take: regroup on the nearest owned zone if far from it.
			for z in owned:
				var score := s.pos.distance_to(z.center)
				if score > 4.0 and score < best_score:
					best_score = score
					best_z = z
		if best_z != null:
			s.order_attack_move(best_z.center + _zone_jitter(best_z, s.id), map)
			assignments[best_z.id] = assignments.get(best_z.id, 0) + 1


func _zone_jitter(z: Zone, seed_id: int) -> Vector2:
	var a := float(seed_id) * 2.399963
	var off := Vector2(cos(a), sin(a)) * z.radius * 0.45
	var p := z.center + off
	if not map.is_walkable_at(p):
		return Vector2.ZERO
	return off
