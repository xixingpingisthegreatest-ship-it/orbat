class_name Squad
extends RefCounted
## Base squad AI — one simulated entity with a member count.
##
## Handles: formation-order movement along a grid path, autonomous target
## acquisition and fire, cover preference, suppression / pinning, morale and
## auto-rout to the nearest held zone (rallies only when that zone is safe,
## disperses when cut off), and the capture channel.

enum State { IDLE, MOVING, ATTACKING, CAPTURING, PINNED, ROUTING, DEAD }

const MAX_STRENGTH := 6
const MOVE_SPEED := 1.55          # cells / second
const ROUT_SPEED := 2.05
const ATTACK_RANGE := 8.0         # cells
const FIRE_INTERVAL := 1.0        # seconds between shots
const DAMAGE := 0.34              # strength (members) per hit at full firepower
const ACCURACY := 0.78
const SUPPRESSION_ON_HIT := 0.24
const SUPPRESSION_ON_MISS := 0.07
const SUPPRESSION_DECAY := 0.26   # per second when not under fire
const PIN_ENTER := 1.0
const PIN_EXIT := 0.5
const MORALE_RECOVER := 0.028
const MORALE_LOSS_PER_HIT := 0.015
const MORALE_LOSS_PER_MEMBER := 0.19
const MORALE_SUPPRESSED_DRAIN := 0.025
const RALLY_MORALE := 0.55
const RALLY_TIME := 1.2
const ROUT_SAFE_ZONE_MARGIN := 2.5   # enemies this close to the held zone keep it unsafe
const ROUT_SAFE_SELF_RADIUS := 4.0   # enemies this close to the squad keep it unsafe
const COVER_HIT_MULT := [1.0, 0.85, 0.70]
const COVER_DMG_MULT := [1.0, 0.75, 0.55]
const COVER_SUPP_MULT := [1.0, 0.75, 0.55]

var team := 0
var id := 0
var pos := Vector2.ZERO
var facing_dir := Vector2(1.0, 1.0).normalized()
var strength := float(MAX_STRENGTH)
var max_strength := float(MAX_STRENGTH)
var morale := 1.0
var suppression := 0.0
var pinned := false
var routing := false
var state: int = State.IDLE

# Orders: order_kind is what the player/commander asked for; move_mode tracks
# what the squad is actually doing about it.
var order_kind: StringName = &"hold"       # hold / move / attack_move
var move_mode: StringName = &"none"        # none / order_move / order_attack_move / seek_cover
var path := PackedVector2Array()
var path_i := 0
var target: Squad = null

var cover_now := GridMapSim.COVER_NONE
var channeling := false
var under_fire_timer := 0.0
var channel_break_timer := 0.0
var attack_cd := 0.0
var shot_flash := 0.0
var hit_flash := 0.0
var reposition_cd := 0.0
var rally_timer := 0.0
var rout_zone: Zone = null
var moving_now := false
var passive := false   # test hook: never acquires targets / fires


func _init(p_team: int, p_id: int, p_pos: Vector2) -> void:
	team = p_team
	id = p_id
	pos = p_pos
	facing_dir = Vector2(1.0, 1.0).normalized() if team == 0 else Vector2(-1.0, -1.0).normalized()


func is_dead() -> bool:
	return strength <= 0.0


## Visible members = how many soldiers the squad still has.
func member_count() -> int:
	if is_dead():
		return 0
	return clampi(int(ceil(strength - 0.05)), 0, int(max_strength))


func firepower() -> float:
	return 0.6 + 0.4 * clampf(strength / max_strength, 0.0, 1.0)


# --------------------------------------------------------------------------
# Orders
# --------------------------------------------------------------------------

func order_move(dest: Vector2, map: GridMapSim) -> bool:
	if is_dead() or routing:
		return false
	order_kind = &"move"
	move_mode = &"order_move"
	_set_path(map, map.clamp_to_map(dest))
	return true


func order_attack_move(dest: Vector2, map: GridMapSim) -> bool:
	if is_dead() or routing:
		return false
	order_kind = &"attack_move"
	move_mode = &"order_attack_move"
	_set_path(map, map.clamp_to_map(dest))
	return true


func order_hold() -> void:
	if is_dead() or routing:
		return
	order_kind = &"hold"
	move_mode = &"none"
	path = PackedVector2Array()
	path_i = 0


func _set_path(map: GridMapSim, dest: Vector2) -> void:
	path = map.find_path(pos, dest)
	path_i = 0


# --------------------------------------------------------------------------
# Tick
# --------------------------------------------------------------------------

func step(dt: float, world: SimWorld) -> void:
	if is_dead():
		state = State.DEAD
		channeling = false
		moving_now = false
		return

	under_fire_timer = maxf(0.0, under_fire_timer - dt)
	channel_break_timer = maxf(0.0, channel_break_timer - dt)
	attack_cd = maxf(0.0, attack_cd - dt)
	shot_flash = maxf(0.0, shot_flash - dt)
	hit_flash = maxf(0.0, hit_flash - dt)
	reposition_cd = maxf(0.0, reposition_cd - dt)
	cover_now = world.map.cover_at(pos)

	# Pin / unpin thresholds first (a hit clamps suppression at 1.0 and should
	# pin on the very next tick, before any decay), then decay when fire lets up.
	if not pinned and suppression >= PIN_ENTER:
		pinned = true
	elif pinned and suppression <= PIN_EXIT:
		pinned = false
	if under_fire_timer <= 0.0:
		suppression = maxf(0.0, suppression - SUPPRESSION_DECAY * dt)
	else:
		suppression = maxf(0.0, suppression - SUPPRESSION_DECAY * 0.2 * dt)

	# Morale trickle.
	if not routing:
		if under_fire_timer <= 0.0:
			morale = minf(1.0, morale + MORALE_RECOVER * dt)
		elif suppression > 0.7:
			add_morale(-MORALE_SUPPRESSED_DRAIN * dt, world)
			if is_dead() or routing:
				return

	if routing:
		_step_routing(dt, world)
		return

	# --- Acquire target --------------------------------------------------
	target = null if passive else _pick_target(world)
	var in_range: bool = target != null and _target_in_range(target, world)

	# --- Fire (even while moving or capturing, with accuracy penalties) ---
	if in_range and attack_cd <= 0.0:
		_fire(world, target)

	# --- Movement ----------------------------------------------------------
	moving_now = false
	if pinned:
		# Pinned units cannot advance; the path is kept for when they recover.
		channeling = false
	else:
		if move_mode != &"none":
			var hold_for_target: bool = move_mode == &"order_attack_move" and in_range
			if not hold_for_target:
				var still_moving := _advance(dt, world.map, -1.0)
				moving_now = still_moving
				if not still_moving:
					if move_mode == &"seek_cover":
						_cover_seek_done()
					else:
						order_kind = &"hold"
						move_mode = &"none"
		# If caught in the open while stationary, move to the nearest cover.
		if not moving_now and move_mode == &"none" and under_fire_timer > 0.0 \
				and cover_now == GridMapSim.COVER_NONE and reposition_cd <= 0.0:
			_begin_cover_seek(world)

	# --- Capture channel ---------------------------------------------------
	channeling = false
	if not pinned and not moving_now and move_mode == &"none" and channel_break_timer <= 0.0:
		var z: Zone = world.zone_at(pos)
		if z != null and z.capturable and z.owner != team:
			channeling = true

	# --- Facing & state ----------------------------------------------------
	if moving_now and not pinned and path_i < path.size():
		var to_next: Vector2 = path[path_i] - pos
		if to_next.length_squared() > 0.0001:
			facing_dir = to_next.normalized()
	if target != null and world.map.has_los(pos, target.pos):
		facing_dir = (target.pos - pos).normalized()

	if pinned:
		state = State.PINNED
	elif moving_now:
		state = State.MOVING
	elif channeling:
		state = State.CAPTURING
	elif in_range:
		state = State.ATTACKING
	else:
		state = State.IDLE


## Moves along `path`. Returns true while still moving, false when the path is
## finished (or there was none).
func _advance(dt: float, map: GridMapSim, speed_override: float) -> bool:
	if path.is_empty() or path_i >= path.size():
		path = PackedVector2Array()
		path_i = 0
		return false
	var speed: float = (speed_override if speed_override > 0.0 else MOVE_SPEED) * map.speed_mult_at(pos)
	var budget := speed * dt
	while budget > 0.0 and path_i < path.size():
		var tgt: Vector2 = path[path_i]
		var to := tgt - pos
		var d := to.length()
		if d <= budget + 0.0005:
			pos = tgt
			budget -= d
			path_i += 1
		else:
			pos += (to / d) * budget
			facing_dir = to / d
			budget = 0.0
	if path_i >= path.size():
		path = PackedVector2Array()
		path_i = 0
		return false
	return true


func _pick_target(world: SimWorld) -> Squad:
	var cur := target
	if cur != null and not cur.is_dead() and cur.team != team \
			and pos.distance_to(cur.pos) <= ATTACK_RANGE and world.map.has_los(pos, cur.pos):
		return cur
	var best: Squad = null
	var best_score := INF
	for s: Squad in world.squads:
		if s.team == team or s.is_dead():
			continue
		var d := pos.distance_to(s.pos)
		if d > ATTACK_RANGE:
			continue
		if not world.map.has_los(pos, s.pos):
			continue
		var score := d + s.strength * 0.4
		if score < best_score:
			best_score = score
			best = s
	return best


func _target_in_range(t: Squad, world: SimWorld) -> bool:
	return t != null and not t.is_dead() and pos.distance_to(t.pos) <= ATTACK_RANGE + 0.25 \
		and world.map.has_los(pos, t.pos)


func _fire(world: SimWorld, t: Squad) -> void:
	attack_cd = FIRE_INTERVAL
	shot_flash = 0.25
	var fp := firepower()
	var hit_chance := ACCURACY * fp
	if pinned:
		hit_chance *= 0.6
	if moving_now:
		hit_chance *= 0.55
	hit_chance *= COVER_HIT_MULT[t.cover_now]
	if world.rng.randf() <= hit_chance:
		var dmg: float = DAMAGE * fp * float(COVER_DMG_MULT[t.cover_now])
		var supp_hit: float = SUPPRESSION_ON_HIT * fp * float(COVER_SUPP_MULT[t.cover_now])
		t.take_damage(dmg, supp_hit, world)
	else:
		t.apply_suppression(SUPPRESSION_ON_MISS * fp * COVER_SUPP_MULT[t.cover_now], world)


# --------------------------------------------------------------------------
# Damage, suppression, morale
# --------------------------------------------------------------------------

func take_damage(amount: float, supp: float, world: SimWorld) -> void:
	if is_dead():
		return
	under_fire_timer = maxf(under_fire_timer, 1.4)
	channel_break_timer = maxf(channel_break_timer, 0.7)
	channeling = false
	hit_flash = 0.18
	suppression = minf(1.0, suppression + supp)
	var before := member_count()
	strength -= amount
	if is_dead():
		_die(world)
		return
	add_morale(-MORALE_LOSS_PER_HIT, world)
	if routing:
		return
	var after := member_count()
	if after < before:
		var lost := before - after
		world.on_members_lost(self, lost)
		add_morale(-MORALE_LOSS_PER_MEMBER * float(lost), world)


func apply_suppression(supp: float, world: SimWorld) -> void:
	if is_dead():
		return
	under_fire_timer = maxf(under_fire_timer, 1.0)
	channel_break_timer = maxf(channel_break_timer, 0.35)
	channeling = false
	suppression = minf(1.0, suppression + supp)


func add_morale(delta: float, world: SimWorld) -> void:
	if is_dead():
		return
	morale = clampf(morale + delta, 0.0, 1.0)
	if morale <= 0.0 and not routing:
		break_morale(world)


## Forces a morale break (also used by tests).
func break_morale(world: SimWorld) -> void:
	if is_dead() or routing:
		return
	routing = true
	morale = 0.0
	order_kind = &"hold"
	move_mode = &"none"
	path = PackedVector2Array()
	path_i = 0
	target = null
	channeling = false
	moving_now = false
	rally_timer = 0.0
	rout_zone = null
	_choose_rout_zone(world)
	if rout_zone == null:
		_disperse(world)


func _die(world: SimWorld) -> void:
	strength = 0.0
	routing = false
	pinned = false
	channeling = false
	moving_now = false
	target = null
	path = PackedVector2Array()
	path_i = 0
	state = State.DEAD
	world.on_squad_killed(self)


func _disperse(world: SimWorld) -> void:
	strength = 0.0
	routing = false
	pinned = false
	channeling = false
	moving_now = false
	target = null
	path = PackedVector2Array()
	path_i = 0
	rout_zone = null
	state = State.DEAD
	world.on_squad_dispersed(self)


# --------------------------------------------------------------------------
# Rout / rally
# --------------------------------------------------------------------------

func _choose_rout_zone(world: SimWorld) -> void:
	rout_zone = null
	path = PackedVector2Array()
	path_i = 0
	var best_d := INF
	for z: Zone in world.zones:
		if z.owner != team:
			continue
		var dest: Vector2 = world.map.cell_center(world.map.nearest_walkable_cell(world.map.cell_of(z.center)))
		var p := world.map.find_path(pos, dest)
		if p.is_empty():
			continue
		if p[p.size() - 1].distance_to(dest) > 1.5:
			continue  # unreachable
		var d := pos.distance_to(dest)
		if d < best_d:
			best_d = d
			rout_zone = z
			path = p
			path_i = 0


func _step_routing(dt: float, world: SimWorld) -> void:
	moving_now = false
	channeling = false
	target = null

	if rout_zone == null or rout_zone.owner != team:
		_choose_rout_zone(world)
		if rout_zone == null:
			_disperse(world)
			return

	if rout_zone.contains(pos):
		# At a held zone: rally only once the zone is safe.
		if _zone_is_safe(world, rout_zone):
			rally_timer += dt
			if rally_timer >= RALLY_TIME:
				routing = false
				pinned = false
				suppression = minf(suppression, 0.25)
				morale = RALLY_MORALE
				order_kind = &"hold"
				move_mode = &"none"
				rally_timer = 0.0
				state = State.IDLE
				return
		else:
			rally_timer = 0.0
		state = State.ROUTING
		return

	if path.is_empty():
		var dest: Vector2 = world.map.cell_center(world.map.nearest_walkable_cell(world.map.cell_of(rout_zone.center)))
		path = world.map.find_path(pos, dest)
		path_i = 0
		if path.is_empty():
			_disperse(world)
			return

	var still_moving := _advance(dt, world.map, ROUT_SPEED)
	moving_now = still_moving
	if not still_moving and not rout_zone.contains(pos):
		# Path ended short (e.g. zone snapped to another cell) — try once more.
		var dest2: Vector2 = world.map.cell_center(world.map.nearest_walkable_cell(world.map.cell_of(rout_zone.center)))
		path = world.map.find_path(pos, dest2)
		path_i = 0
		if path.is_empty():
			_disperse(world)
			return
	if moving_now and path_i < path.size():
		var to_next: Vector2 = path[path_i] - pos
		if to_next.length_squared() > 0.0001:
			facing_dir = to_next.normalized()
	state = State.ROUTING


func _zone_is_safe(world: SimWorld, z: Zone) -> bool:
	for s: Squad in world.squads:
		if s.team == team or s.is_dead():
			continue
		if s.pos.distance_to(z.center) <= z.radius + ROUT_SAFE_ZONE_MARGIN:
			return false
		if s.pos.distance_to(pos) <= ROUT_SAFE_SELF_RADIUS:
			return false
	return true


# --------------------------------------------------------------------------
# Cover seeking
# --------------------------------------------------------------------------

func _begin_cover_seek(world: SimWorld) -> void:
	reposition_cd = 5.0
	var z: Zone = world.zone_at(pos)
	var prefer_c := Vector2.INF
	var prefer_r := 0.0
	if z != null and z.capturable and z.owner != team:
		prefer_c = z.center
		prefer_r = z.radius
	var cell := world.map.nearest_cover_cell(pos, 3, prefer_c, prefer_r)
	if cell.x < 0:
		return
	var dest := world.map.cell_center(cell)
	if dest.distance_to(pos) < 0.3:
		return
	path = world.map.find_path(pos, dest)
	path_i = 0
	if path.is_empty():
		return
	move_mode = &"seek_cover"
	order_kind = &"hold"


func _cover_seek_done() -> void:
	move_mode = &"none"
	order_kind = &"hold"
	reposition_cd = 5.0


# --------------------------------------------------------------------------
# Rendering helpers
# --------------------------------------------------------------------------

## 8-way iso facing derived from the grid-space direction the squad faces.
## Facing 0 looks toward the camera (screen-down, grid direction +x+y).
func facing_index() -> int:
	if facing_dir.length_squared() < 0.0001:
		return 0
	var ang := atan2(facing_dir.x - facing_dir.y, facing_dir.x + facing_dir.y)
	return posmod(roundi(ang / (PI / 4.0)), 8)


func state_name() -> String:
	match state:
		State.IDLE: return "IDLE"
		State.MOVING: return "MOVING"
		State.ATTACKING: return "ATTACKING"
		State.CAPTURING: return "CAPTURING"
		State.PINNED: return "PINNED"
		State.ROUTING: return "ROUTING"
		State.DEAD: return "DEAD"
	return "?"
