extends Node2D
## ORBAT — playable grey-box slice.
##
## Builds the map + simulation + views. The player commands BLUFOR (blue);
## OPFOR (red) is run by the simple commander in SimWorld. Every squad on both
## sides is driven by the base squad AI in scripts/sim/squad.gd.

const ISO_TW := 72.0
const ISO_TH := 36.0
const SIM_DT := 0.05
const SELECT_PX := 30.0
const CAM_ZOOM_MIN := 0.55
const CAM_ZOOM_MAX := 1.7
const CAM_ZOOM_START := 0.82

var world: SimWorld
var map: GridMapSim
var camera: Camera2D
var overlay: MapOverlay
var units_root: Node2D
var hud: Hud
var views: Dictionary = {}          # Squad -> SquadView
var selected: Array[Squad] = []
var markers: Array[Dictionary] = [] # {pos: Vector2 (grid), kind: "move"/"attack", t0: float}
var now := 0.0
var dragging := false
var drag_start := Vector2.ZERO
var drag_now := Vector2.ZERO
var attack_mode := false
var cam_zoom := CAM_ZOOM_START
var _sim_acc := 0.0


func _ready() -> void:
	_build_world()
	_build_scene()
	if not world.squads.is_empty():
		_select_only(world.squads[0])
		camera.position = SquadView.iso(world.squads[0].pos) + Vector2(80.0, 40.0)


# ==========================================================================
# World construction
# ==========================================================================

func _fill(m: GridMapSim, x: int, y: int, w: int, h: int, t: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			m.set_tile(xx, yy, t)


func _cover_tile(m: GridMapSim, c: Vector2i, t: int) -> void:
	if not m.in_bounds(c.x, c.y) or m.blocked[m.idx(c.x, c.y)] == 1:
		return
	m.set_tile(c.x, c.y, t)


func _build_world() -> void:
	var m := GridMapSim.new(36, 24)

	# --- natural terrain ---------------------------------------------------
	_fill(m, 2, 3, 5, 4, GridMapSim.Terrain.FOREST)
	_fill(m, 12, 19, 4, 3, GridMapSim.Terrain.FOREST)
	_fill(m, 20, 2, 4, 3, GridMapSim.Terrain.FOREST)
	_fill(m, 31, 10, 4, 4, GridMapSim.Terrain.FOREST)
	_fill(m, 3, 9, 2, 3, GridMapSim.Terrain.FOREST)
	_fill(m, 13, 3, 3, 2, GridMapSim.Terrain.WATER)

	# --- roads ---------------------------------------------------------------
	_fill(m, 5, 12, 28, 1, GridMapSim.Terrain.ROAD)   # main road y=12
	_fill(m, 18, 4, 1, 15, GridMapSim.Terrain.ROAD)   # x=18, y=4..18
	_fill(m, 10, 12, 1, 7, GridMapSim.Terrain.ROAD)   # x=10, y=12..18
	_fill(m, 5, 18, 6, 1, GridMapSim.Terrain.ROAD)    # y=18, x=5..10
	_fill(m, 26, 5, 1, 7, GridMapSim.Terrain.ROAD)    # x=26, y=5..11
	_fill(m, 26, 5, 5, 1, GridMapSim.Terrain.ROAD)    # y=5, x=26..30
	_fill(m, 26, 12, 1, 7, GridMapSim.Terrain.ROAD)   # x=26, y=12..18
	_fill(m, 18, 18, 9, 1, GridMapSim.Terrain.ROAD)   # y=18, x=18..26

	# --- buildings (blocked, block LOS; cover full) --------------------------
	var houses := [
		Vector2i(15, 10), Vector2i(15, 11), Vector2i(16, 16), Vector2i(21, 16),
		Vector2i(21, 11), Vector2i(23, 15), Vector2i(24, 19), Vector2i(28, 16),
		Vector2i(8, 10), Vector2i(12, 15), Vector2i(7, 4), Vector2i(29, 19),
		Vector2i(31, 14), Vector2i(14, 8), Vector2i(22, 3),
	]
	for h in houses:
		m.set_tile(h.x, h.y, GridMapSim.Terrain.BUILDING)

	# --- cover (walkable) -----------------------------------------------------
	var sandbags := [
		Vector2i(24, 7), Vector2i(25, 6), Vector2i(26, 8), Vector2i(4, 17),
		Vector2i(6, 19), Vector2i(29, 4), Vector2i(31, 6), Vector2i(8, 11),
		Vector2i(11, 10), Vector2i(10, 14), Vector2i(17, 13), Vector2i(20, 15),
		Vector2i(25, 16), Vector2i(27, 15), Vector2i(18, 9), Vector2i(14, 12),
		Vector2i(15, 14), Vector2i(23, 9),
	]
	for c in sandbags:
		_cover_tile(m, c, GridMapSim.Terrain.SANDBAGS)
	var crates := [
		Vector2i(9, 13), Vector2i(19, 12), Vector2i(16, 14), Vector2i(24, 17),
		Vector2i(27, 18), Vector2i(22, 14), Vector2i(13, 11), Vector2i(6, 13),
		Vector2i(28, 8), Vector2i(11, 13),
	]
	for c in crates:
		_cover_tile(m, c, GridMapSim.Terrain.CRATES)

	map = m
	world = SimWorld.new(m)

	# --- zones ---------------------------------------------------------------
	_add_zone("BLUFOR STAGING", Vector2(5.5, 18.5), 3.4, 0, false, 1.5)
	_add_zone("OPFOR STAGING", Vector2(30.5, 5.5), 3.4, 1, false, 1.5)
	_add_zone("CROSSROADS", Vector2(10.5, 12.5), 2.6, -1, true, 2.0)
	_add_zone("VILLAGE", Vector2(19.5, 14.5), 3.0, -1, true, 2.4)
	_add_zone("HILL", Vector2(24.5, 8.5), 2.8, -1, true, 2.2)
	_add_zone("DEPOT", Vector2(27.5, 17.5), 2.8, -1, true, 2.6)

	# --- starting forces ------------------------------------------------------
	world.requisition[0] = 60.0
	world.requisition[1] = 60.0
	world.spawn_squad(0, Vector2(6.8, 17.4))
	world.spawn_squad(0, Vector2(8.6, 14.4))
	world.spawn_squad(1, Vector2(28.8, 6.6))
	world.spawn_squad(1, Vector2(26.8, 9.2))
	world.log_event("BLUFOR holds the south-west. Take the zones.")


func _add_zone(zname: String, center: Vector2, radius: float, owner: int, capturable: bool, income: float) -> void:
	var z := Zone.new()
	z.name = zname
	z.center = center
	z.radius = radius
	z.owner = owner
	z.capturable = capturable
	z.income = income
	world.add_zone(z)


func _build_scene() -> void:
	var map_layer := MapView.new()
	map_layer.z_index = -20
	map_layer.setup(map)
	add_child(map_layer)

	overlay = MapOverlay.new()
	overlay.z_index = -10
	overlay.setup(self, world)
	add_child(overlay)

	units_root = Node2D.new()
	units_root.name = "Units"
	units_root.y_sort_enabled = true
	add_child(units_root)

	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	hud.name = "Hud"
	layer.add_child(hud)
	hud.setup(self)

	camera = Camera2D.new()
	camera.position = SquadView.iso(Vector2(14.0, 13.0))
	camera.zoom = Vector2(cam_zoom, cam_zoom)
	add_child(camera)
	camera.make_current()

	_sync_views()


func _sync_views() -> void:
	for s: Squad in world.squads:
		if views.has(s):
			continue
		var v := SquadView.new()
		units_root.add_child(v)
		v.setup(s)
		views[s] = v
	_apply_selection_to_views()


# ==========================================================================
# Frame loop
# ==========================================================================

func _process(delta: float) -> void:
	now += delta
	_sim_acc += delta
	var steps := 0
	while _sim_acc >= SIM_DT and steps < 8:
		world.step(SIM_DT)
		_sim_acc -= SIM_DT
		steps += 1
	if steps >= 8:
		_sim_acc = 0.0

	_update_camera(delta)
	_sync_views()

	for s in selected.duplicate():
		if s.is_dead():
			selected.erase(s)
	_apply_selection_to_views()

	if not markers.is_empty():
		var keep: Array[Dictionary] = []
		for mk in markers:
			if now - float(mk["t0"]) < 0.8:
				keep.append(mk)
		markers = keep


func _update_camera(delta: float) -> void:
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_UP):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN):
		pan.y += 1.0
	if pan != Vector2.ZERO:
		camera.position += pan.normalized() * (720.0 / cam_zoom) * delta
	camera.position.x = clampf(camera.position.x, -980.0, 1400.0)
	camera.position.y = clampf(camera.position.y, -140.0, 1260.0)
	camera.zoom = Vector2(cam_zoom, cam_zoom)


# ==========================================================================
# Input
# ==========================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if attack_mode:
					attack_mode = false
					_issue_group_order(_mouse_grid(), true)
				else:
					dragging = true
					drag_start = mb.position
					drag_now = mb.position
			elif dragging:
				dragging = false
				drag_now = mb.position
				if drag_start.distance_to(mb.position) > 8.0:
					_box_select(Rect2(drag_start, Vector2.ZERO).expand(mb.position), mb.shift_pressed)
				else:
					_click_select(mb.position, mb.shift_pressed)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if attack_mode:
				attack_mode = false
			elif not selected.is_empty():
				_issue_group_order(_mouse_grid(), false)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_zoom = clampf(cam_zoom * 1.1, CAM_ZOOM_MIN, CAM_ZOOM_MAX)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_zoom = clampf(cam_zoom / 1.1, CAM_ZOOM_MIN, CAM_ZOOM_MAX)
	elif event is InputEventMouseMotion and dragging:
		drag_now = (event as InputEventMouseMotion).position
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		match k.keycode:
			KEY_A:
				if not selected.is_empty():
					attack_mode = true
			KEY_S:
				for s in selected:
					s.order_hold()
			KEY_C:
				_call_in_player()
			KEY_ESCAPE:
				attack_mode = false
				dragging = false
				_clear_selection()
			KEY_SPACE:
				if not selected.is_empty():
					camera.position = SquadView.iso(selected[0].pos)


func _mouse_grid() -> Vector2:
	var w := get_global_mouse_position()
	return Vector2(w.y / ISO_TH + w.x / ISO_TW, w.y / ISO_TH - w.x / ISO_TW)


func _squad_screen_pos(s: Squad) -> Vector2:
	return get_viewport().get_canvas_transform() * SquadView.iso(s.pos)


# ==========================================================================
# Selection
# ==========================================================================

func _apply_selection_to_views() -> void:
	for key in views.keys():
		var v: SquadView = views[key]
		v.selected = selected.has(key) and not (key as Squad).is_dead()


func _select_only(s: Squad) -> void:
	selected.clear()
	if s != null and not s.is_dead():
		selected.append(s)
	_apply_selection_to_views()


func _select_add(s: Squad) -> void:
	if s != null and not s.is_dead() and not selected.has(s):
		selected.append(s)
	_apply_selection_to_views()


func _clear_selection() -> void:
	selected.clear()
	_apply_selection_to_views()


func _click_select(screen_pos: Vector2, shift: bool) -> void:
	var best: Squad = null
	var best_d := SELECT_PX
	for s: Squad in world.squads:
		if s.team != 0 or s.is_dead():
			continue
		var d := _squad_screen_pos(s).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = s
	if best == null:
		if not shift:
			_clear_selection()
		return
	if shift:
		if selected.has(best):
			selected.erase(best)
			_apply_selection_to_views()
		else:
			_select_add(best)
	else:
		_select_only(best)


func _box_select(rect: Rect2, shift: bool) -> void:
	var hits: Array[Squad] = []
	for s: Squad in world.squads:
		if s.team != 0 or s.is_dead():
			continue
		if rect.has_point(_squad_screen_pos(s)):
			hits.append(s)
	if not shift:
		selected.clear()
	for s in hits:
		if not selected.has(s):
			selected.append(s)
	_apply_selection_to_views()


# ==========================================================================
# Orders
# ==========================================================================

func _issue_group_order(target: Vector2, is_attack: bool) -> void:
	var list: Array[Squad] = []
	for s in selected:
		if not s.is_dead() and not s.routing:
			list.append(s)
	if list.is_empty():
		return
	var dest := map.clamp_to_map(target)
	var n := list.size()
	var slots: Array[Vector2] = []
	if n <= 1:
		slots.append(dest)
	else:
		var radius := minf(3.2, 1.5 + 0.55 * float(n - 1))
		for i in n:
			var a := TAU * float(i) / float(n)
			var p := dest + Vector2(cos(a), sin(a)) * radius
			if not map.is_walkable_at(p):
				p = map.cell_center(map.nearest_walkable_cell(map.cell_of(p)))
			slots.append(p)
	var remaining := slots.duplicate()
	for s in list:
		var best_i := 0
		var best_d := INF
		for i in remaining.size():
			var d := s.pos.distance_to(remaining[i])
			if d < best_d:
				best_d = d
				best_i = i
		var slot: Vector2 = remaining[best_i]
		remaining.remove_at(best_i)
		if is_attack:
			s.order_attack_move(slot, map)
		else:
			s.order_move(slot, map)
	markers.append({"pos": dest, "kind": "attack" if is_attack else "move", "t0": now})


func _call_in_player() -> void:
	var sq := world.call_in(0)
	if sq != null:
		_sync_views()
		_select_only(sq)


# ==========================================================================
# Helpers for tests / screenshot driver
# ==========================================================================

func advance_sim(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		world.step(SIM_DT)
		t += SIM_DT
	_sync_views()


func select_squads(list: Array) -> void:
	selected.clear()
	for s in list:
		if s is Squad and not (s as Squad).is_dead():
			selected.append(s)
	_apply_selection_to_views()


func focus_camera(grid_pos: Vector2) -> void:
	camera.position = SquadView.iso(grid_pos)
