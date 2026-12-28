class_name Hud
extends Control
## Canvas-layer HUD for the grey-box slice. Everything is custom drawn so the
## slice needs no theme/assets.

const COL_PANEL := Color(0.04, 0.06, 0.08, 0.84)
const COL_BORDER := Color(0.2, 0.27, 0.32, 0.9)
const COL_TEXT := Color(0.86, 0.9, 0.93)
const COL_MUTED := Color(0.55, 0.63, 0.68)
const COL_DIM := Color(0.42, 0.49, 0.54)
const COL_AMBER := Color(0.9, 0.66, 0.24)
const COL_BLUE := Color(0.37, 0.64, 0.86)
const COL_RED := Color(0.86, 0.42, 0.36)
const COL_GREEN := Color(0.51, 0.68, 0.49)

const ZONE_ROW_H := 22.0
const SQUAD_BLOCK_H := 70.0

var demo: Node
var font: Font


func setup(p_demo: Node) -> void:
	demo = p_demo
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = ThemeDB.fallback_font


func _process(_delta: float) -> void:
	queue_redraw()


func _panel(r: Rect2) -> void:
	draw_rect(r, COL_PANEL)
	draw_rect(r, COL_BORDER, false, 1.0)


func _bar(pos: Vector2, sz: Vector2, frac: float, col: Color) -> void:
	draw_rect(Rect2(pos, sz), Color(0.02, 0.03, 0.04, 0.92))
	draw_rect(Rect2(pos, Vector2(sz.x * clampf(frac, 0.0, 1.0), sz.y)), col)
	draw_rect(Rect2(pos, sz), Color(0.25, 0.32, 0.37, 0.9), false, 1.0)


func _text(pos: Vector2, txt: String, fsize: int, col: Color = COL_TEXT) -> void:
	draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


func _text_outlined(pos: Vector2, txt: String, fsize: int, col: Color) -> void:
	draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 4, Color(0.02, 0.03, 0.04, 0.85))
	draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


func _state_color(s: int) -> Color:
	match s:
		Squad.State.ATTACKING, Squad.State.CAPTURING:
			return COL_AMBER
		Squad.State.MOVING:
			return COL_BLUE
		Squad.State.PINNED, Squad.State.ROUTING:
			return COL_RED
		Squad.State.DEAD:
			return COL_DIM
		_:
			return COL_GREEN


func _cover_name(c: int) -> String:
	match c:
		GridMapSim.COVER_HALF:
			return "half"
		GridMapSim.COVER_FULL:
			return "full"
		_:
			return "open"


func _draw() -> void:
	if demo == null:
		return
	var world: SimWorld = demo.world
	var vp := size
	_draw_team_panel(world)
	_draw_zone_panel(world, vp)
	_draw_selection_panel(vp)
	_draw_controls_panel(vp)
	_draw_events(world, vp)
	_draw_banners(vp)


# --------------------------------------------------------------------------
# Top-left: title + team economy
# --------------------------------------------------------------------------

func _draw_team_panel(world: SimWorld) -> void:
	var p := Rect2(18.0, 16.0, 606.0, 124.0)
	_panel(p)
	draw_string(font, Vector2(34.0, 43.0), "ORBAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, COL_AMBER)
	_text(Vector2(114.0, 43.0), "· grey-box slice  ·  base squad AI", 12, COL_MUTED)

	var held := [0, 0]
	var neutral := 0
	for z: Zone in world.zones:
		if not z.capturable:
			continue
		if z.owner < 0:
			neutral += 1
		else:
			held[z.owner] += 1

	for t in 2:
		var y := 70.0 + float(t) * 24.0
		var col := COL_BLUE if t == 0 else COL_RED
		_text(Vector2(34.0, y), SimWorld.TEAM_NAMES[t], 13, col)
		_text(Vector2(108.0, y), "requisition %3d" % int(world.requisition[t]), 13, COL_TEXT)
		_text(Vector2(238.0, y), "(+%.1f/s)" % world.income_rate[t], 12, COL_MUTED)
		_text(Vector2(330.0, y), "squads %d" % world.team_squad_count(t), 12, COL_TEXT)
		_text(Vector2(420.0, y), "zones %d" % held[t], 12, COL_MUTED)
		_text(Vector2(494.0, y), "lost %d" % world.squads_lost[t], 12, COL_MUTED)

	_text(Vector2(34.0, 124.0), "ZONES", 11, COL_AMBER)
	_text(Vector2(86.0, 124.0), "BLUFOR %d  ·  NEUTRAL %d  ·  OPFOR %d" % [held[0], neutral, held[1]], 11, COL_MUTED)
	_text(Vector2(370.0, 124.0), "C call-in 50 req  ·  no pop cap", 11, COL_MUTED)


# --------------------------------------------------------------------------
# Top-right: zone list
# --------------------------------------------------------------------------

func _draw_zone_panel(world: SimWorld, vp: Vector2) -> void:
	var w := 344.0
	var h := 46.0 + float(world.zones.size()) * ZONE_ROW_H + 8.0
	var x := vp.x - 18.0 - w
	var p := Rect2(x, 16.0, w, h)
	_panel(p)
	_text(Vector2(x + 14.0, 37.0), "OBJECTIVES", 11, COL_AMBER)
	_text(Vector2(x + 110.0, 37.0), "channel capture · home staging", 11, COL_DIM)

	var i := 0
	for z: Zone in world.zones:
		var y := 62.0 + float(i) * ZONE_ROW_H
		i += 1
		var col := COL_AMBER
		if z.owner == 0:
			col = COL_BLUE
		elif z.owner == 1:
			col = COL_RED
		draw_rect(Rect2(x + 14.0, y - 9.0, 8.0, 8.0), col)
		_text(Vector2(x + 28.0, y), z.name, 12, COL_TEXT if z.owner >= 0 else COL_MUTED)

		var status := ""
		var scol := COL_MUTED
		if not z.capturable:
			status = "STAGING"
			scol = col
		elif z.owner < 0:
			status = "NEUTRAL"
		else:
			status = "BLUFOR" if z.owner == 0 else "OPFOR"
			scol = col
		if z.capturable and absf(z.capture) > 0.005:
			var ct := "BLUFOR" if z.capture < 0.0 else "OPFOR"
			status = "%s %d%%" % [ct, roundi(absf(z.capture) * 100.0)]
			scol = COL_BLUE if z.capture < 0.0 else COL_RED
		draw_string(font, Vector2(x + 150.0, y), status, HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 11, scol)
		if z.capturable:
			var frac: float = clampf(absf(z.capture), 0.0, 1.0)
			var bcol := COL_BLUE if z.capture < 0.0 else COL_RED
			_bar(Vector2(x + 280.0, y - 6.0), Vector2(50.0, 5.0), frac, bcol)
			if z.contested:
				_text(Vector2(x + 232.0, y), "!", 12, COL_AMBER)


# --------------------------------------------------------------------------
# Bottom-left: selected squads
# --------------------------------------------------------------------------

func _draw_selection_panel(vp: Vector2) -> void:
	var sel: Array = demo.selected
	var shown: int = mini(sel.size(), 3)
	var h := 46.0
	if shown == 0:
		h = 62.0
	else:
		h = 44.0 + float(shown) * SQUAD_BLOCK_H + (20.0 if sel.size() > 3 else 0.0)
	var p := Rect2(18.0, vp.y - 18.0 - h, 430.0, h)
	_panel(p)
	_text(Vector2(32.0, p.position.y + 24.0), "SELECTED", 11, COL_AMBER)
	if shown == 0:
		_text(Vector2(32.0, p.position.y + 46.0), "No squad selected — click a friendly squad or drag a box.", 12, COL_MUTED)
		return

	for i in shown:
		var s: Squad = sel[i]
		var y0 := p.position.y + 44.0 + float(i) * SQUAD_BLOCK_H
		var x0 := p.position.x + 14.0
		_text(Vector2(x0, y0 + 9.0), "Squad %02d" % s.id, 13, COL_TEXT)
		var scol := _state_color(s.state)
		_text(Vector2(x0 + 76.0, y0 + 9.0), s.state_name(), 12, scol)
		var order_txt := String(s.order_kind)
		if s.move_mode == &"seek_cover":
			order_txt = "seek cover"
		draw_string(font, Vector2(x0 + 286.0, y0 + 9.0), "order: %s" % order_txt, HORIZONTAL_ALIGNMENT_RIGHT, 116.0, 11, COL_MUTED)

		# STR
		_text(Vector2(x0, y0 + 27.0), "STR", 10, COL_MUTED)
		_bar(Vector2(x0 + 38.0, y0 + 20.0), Vector2(120.0, 7.0), s.strength / s.max_strength, COL_GREEN)
		_text(Vector2(x0 + 164.0, y0 + 27.0), "%d/%d" % [s.member_count(), int(s.max_strength)], 11, COL_TEXT)
		# SUPP
		_text(Vector2(x0, y0 + 42.0), "SUPP", 10, COL_MUTED)
		_bar(Vector2(x0 + 38.0, y0 + 35.0), Vector2(120.0, 7.0), s.suppression, COL_AMBER if s.suppression < 1.0 else COL_RED)
		_text(Vector2(x0 + 164.0, y0 + 42.0), "%d%%" % roundi(s.suppression * 100.0), 11, COL_TEXT)
		# MOR
		_text(Vector2(x0 + 228.0, y0 + 27.0), "MOR", 10, COL_MUTED)
		_bar(Vector2(x0 + 264.0, y0 + 20.0), Vector2(108.0, 7.0), s.morale, COL_BLUE if s.morale > 0.35 else COL_RED)
		_text(Vector2(x0 + 378.0, y0 + 27.0), "%d%%" % roundi(s.morale * 100.0), 11, COL_TEXT)
		# cover / magazine
		_text(Vector2(x0 + 228.0, y0 + 42.0), "cover", 10, COL_MUTED)
		_text(Vector2(x0 + 270.0, y0 + 42.0), _cover_name(s.cover_now), 11, COL_TEXT)
		if s.channeling:
			_text(Vector2(x0 + 330.0, y0 + 42.0), "CHANNELING", 10, COL_AMBER)
		elif s.pinned:
			_text(Vector2(x0 + 330.0, y0 + 42.0), "PINNED", 10, COL_RED)
		elif s.routing:
			_text(Vector2(x0 + 330.0, y0 + 42.0), "ROUTING", 10, COL_RED)

	if sel.size() > 3:
		_text(Vector2(p.position.x + 14.0, p.position.y + h - 8.0), "+%d more selected" % (sel.size() - 3), 11, COL_MUTED)


# --------------------------------------------------------------------------
# Bottom-right: controls
# --------------------------------------------------------------------------

func _draw_controls_panel(vp: Vector2) -> void:
	var w := 404.0
	var lines := [
		"LMB select  ·  drag box-select  ·  Shift adds",
		"RMB move selected squads in formation",
		"A then LMB attack-move   ·   S stop / hold",
		"C call in a rifle squad at home staging (50 req)",
		"Arrow keys pan  ·  wheel zoom  ·  Space focus selection",
		"Esc cancel attack-move / clear selection",
	]
	var h := 34.0 + float(lines.size()) * 18.0 + 8.0
	var p := Rect2(vp.x - 18.0 - w, vp.y - 18.0 - h, w, h)
	_panel(p)
	_text(Vector2(p.position.x + 14.0, p.position.y + 24.0), "CONTROLS", 11, COL_AMBER)
	for i in lines.size():
		_text(Vector2(p.position.x + 14.0, p.position.y + 44.0 + float(i) * 18.0), lines[i], 11, COL_MUTED)


# --------------------------------------------------------------------------
# Events, banners, drag box
# --------------------------------------------------------------------------

func _draw_events(world: SimWorld, vp: Vector2) -> void:
	var n := world.events.size()
	var start := maxi(0, n - 3)
	var k := 0
	for i in range(start, n):
		var y := vp.y - 96.0 + float(k) * 19.0
		k += 1
		draw_string_outline(font, Vector2(vp.x * 0.5 - 260.0, y), world.events[i], HORIZONTAL_ALIGNMENT_CENTER, 520.0, 12, 4, Color(0.02, 0.03, 0.04, 0.8))
		draw_string(font, Vector2(vp.x * 0.5 - 260.0, y), world.events[i], HORIZONTAL_ALIGNMENT_CENTER, 520.0, 12, Color(0.86, 0.9, 0.93, 0.92))


func _draw_banners(vp: Vector2) -> void:
	if demo.attack_mode:
		var r := Rect2(vp.x * 0.5 - 230.0, 16.0, 460.0, 34.0)
		draw_rect(r, Color(0.2, 0.14, 0.04, 0.9))
		draw_rect(r, Color(0.9, 0.66, 0.24, 0.9), false, 1.0)
		draw_string(font, Vector2(r.position.x, r.position.y + 22.0), "ATTACK-MOVE — left-click a destination · RMB / Esc cancels", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, COL_AMBER)

	if demo.dragging and demo.drag_start.distance_to(demo.drag_now) > 8.0:
		var rect := Rect2(demo.drag_start, Vector2.ZERO).expand(demo.drag_now)
		draw_rect(rect, Color(0.4, 0.7, 1.0, 0.12))
		draw_rect(rect, Color(0.62, 0.82, 1.0, 0.85), false, 1.0)
