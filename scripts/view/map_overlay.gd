class_name MapOverlay
extends Node2D
## Dynamic ground overlay: capture zones, channel bars, order markers.

const ISO_TW := 72.0
const ISO_TH := 36.0
const COL_BLUE := Color(0.37, 0.64, 0.86)
const COL_RED := Color(0.86, 0.42, 0.36)
const COL_AMBER := Color(0.90, 0.66, 0.24)

var demo: Node
var world: SimWorld
var font: Font


func setup(p_demo: Node, p_world: SimWorld) -> void:
	demo = p_demo
	world = p_world
	font = ThemeDB.fallback_font


static func iso(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * ISO_TW * 0.5, (p.x + p.y) * ISO_TH * 0.5)


func _process(_delta: float) -> void:
	queue_redraw()


func _team_color(owner: int) -> Color:
	match owner:
		0:
			return COL_BLUE
		1:
			return COL_RED
		_:
			return COL_AMBER


func _draw() -> void:
	if world == null:
		return
	for z: Zone in world.zones:
		_draw_zone(z)
	if demo != null:
		var now: float = demo.now
		for m: Dictionary in demo.markers:
			_draw_marker(m, now)


func _draw_zone(z: Zone) -> void:
	var col := _team_color(z.owner)
	var pts := PackedVector2Array()
	const N := 44
	for i in N:
		var a := TAU * float(i) / float(N)
		pts.append(iso(z.center + Vector2(cos(a), sin(a)) * z.radius))
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.13 if z.owner >= 0 else 0.08))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(col.r, col.g, col.b, 0.85), 2.0, true)

	var top := iso(z.center) + Vector2(0.0, -24.0)
	var title: String = z.name
	var sub := ""
	if z.capturable:
		sub = "NEUTRAL" if z.owner == -1 else ("BLUFOR" if z.owner == 0 else "OPFOR")
	else:
		sub = "STAGING"
	var tc := col.lerp(Color.WHITE, 0.4)
	draw_string_outline(font, Vector2(top.x - 150.0, top.y), title, HORIZONTAL_ALIGNMENT_CENTER, 300, 13, 4, Color(0.03, 0.05, 0.06, 0.85))
	draw_string(font, Vector2(top.x - 150.0, top.y), title, HORIZONTAL_ALIGNMENT_CENTER, 300, 13, tc)
	draw_string_outline(font, Vector2(top.x - 150.0, top.y + 14.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 300, 10, 3, Color(0.03, 0.05, 0.06, 0.75))
	draw_string(font, Vector2(top.x - 150.0, top.y + 14.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 300, 10, Color(col.r, col.g, col.b, 0.98))

	if z.capturable and absf(z.capture) > 0.004:
		var bw := 72.0
		var bh := 5.0
		var bx := top.x - bw * 0.5
		var by := top.y + 21.0
		draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0.03, 0.05, 0.06, 0.88))
		var ccol := COL_BLUE if z.capture < 0.0 else COL_RED
		draw_rect(Rect2(bx, by, bw * clampf(absf(z.capture), 0.0, 1.0), bh), ccol)
		if z.contested:
			draw_string_outline(font, Vector2(top.x - 150.0, by + 18.0), "CONTESTED", HORIZONTAL_ALIGNMENT_CENTER, 300, 10, 3, Color(0.03, 0.05, 0.06, 0.75))
			draw_string(font, Vector2(top.x - 150.0, by + 18.0), "CONTESTED", HORIZONTAL_ALIGNMENT_CENTER, 300, 10, Color(1.0, 0.92, 0.75))


func _draw_marker(m: Dictionary, now: float) -> void:
	var age: float = now - float(m["t0"])
	if age < 0.0 or age > 0.8:
		return
	var p := iso(m["pos"] as Vector2)
	var alpha: float = 1.0 - age / 0.8
	var is_attack: bool = String(m["kind"]) == "attack"
	var col := Color(1.0, 0.56, 0.4) if is_attack else Color(0.82, 0.95, 1.0)
	var r := 8.0 + age * 46.0
	draw_arc(p, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha), 2.0, true)
	var c2 := Color(col.r, col.g, col.b, alpha * 0.9)
	draw_line(p + Vector2(-7.0, 0.0), p + Vector2(7.0, 0.0), c2, 2.0, true)
	draw_line(p + Vector2(0.0, -7.0), p + Vector2(0.0, 7.0), c2, 2.0, true)
