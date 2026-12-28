class_name SquadView
extends Node2D
## Draws one simulated squad as a handful of baked-soldier sprites plus a team
## marker and selection ring. The number of visible soldiers = squad strength.

const ISO_TW := 72.0
const ISO_TH := 36.0
const SOLDIER_SCALE := 0.58
## Screen-pixel offsets of the (cosmetic) members around the squad's ground point.
const MEMBER_OFFSETS := [
	Vector2(2, -3), Vector2(-16, 3), Vector2(16, 5),
	Vector2(-8, 10), Vector2(11, 12), Vector2(-25, -4),
]

var squad: Squad
var members: Array[Sprite2D] = []
var anim := "idle"
var anim_t := 0.0
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var _tint := Color.WHITE
var _was_dead := false
var _death_t := 0.0


static func iso(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * ISO_TW * 0.5, (p.x + p.y) * ISO_TH * 0.5)


func setup(p_squad: Squad) -> void:
	squad = p_squad
	_tint = Color(0.84, 0.92, 1.0, 1.0) if squad.team == 0 else Color(1.0, 0.64, 0.56, 1.0)
	var pivot_px := SoldierSprites.pivot()
	var info := SoldierSprites.clip_info("idle")
	for i in int(squad.max_strength):
		var sp := Sprite2D.new()
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.scale = Vector2(SOLDIER_SCALE, SOLDIER_SCALE)
		sp.offset = -pivot_px
		sp.texture = SoldierSprites.texture_for("idle")
		sp.hframes = int(info.frames)
		sp.vframes = SoldierSprites.facings()
		sp.position = MEMBER_OFFSETS[i % MEMBER_OFFSETS.size()]
		sp.self_modulate = _tint
		add_child(sp)
		members.append(sp)
	position = iso(squad.pos)


func _process(delta: float) -> void:
	if squad == null:
		return
	position = iso(squad.pos)

	if squad.is_dead():
		if not _was_dead:
			_was_dead = true
			_death_t = 0.0
			anim = "death"
		_death_t += delta
		_set_clip("death", _death_t)
		_update_visibility(true)
		return
	_was_dead = false

	var want := "idle"
	if squad.routing or squad.state == Squad.State.MOVING:
		want = "walk"
	elif squad.shot_flash > 0.0:
		want = "fire"
	elif squad.hit_flash > 0.0 and (squad.pinned or squad.state == Squad.State.ATTACKING):
		want = "hit"

	if want != anim:
		anim = want
		anim_t = 0.0
	anim_t += delta
	_set_clip(anim, anim_t)
	_update_visibility(false)


func _set_clip(clip_name: String, t: float) -> void:
	var info := SoldierSprites.clip_info(clip_name)
	var frames: int = info.frames
	var fps: float = info.fps
	var loop: bool = info.loop
	var tex := SoldierSprites.texture_for(clip_name)
	var facing := squad.facing_index()
	var facings := SoldierSprites.facings()
	for i in members.size():
		var sp := members[i]
		if not sp.visible:
			continue
		if sp.texture != tex:
			sp.texture = tex
		if sp.hframes != frames:
			sp.hframes = frames
		if sp.vframes != facings:
			sp.vframes = facings
		var tt := t + float(i % 3) * 0.09
		var col := int(tt * fps)
		if loop:
			col = posmod(col, frames)
		else:
			col = clampi(col, 0, frames - 1)
		sp.frame = facing * frames + col


func _update_visibility(dead: bool) -> void:
	var n := squad.member_count()
	for i in members.size():
		if dead:
			members[i].visible = (i == 0)
		else:
			members[i].visible = i < n


func _draw() -> void:
	# Team-coloured ground diamond so sides are readable at a glance.
	var col := Color(0.37, 0.64, 0.86) if squad.team == 0 else Color(0.86, 0.42, 0.36)
	var diamond := PackedVector2Array([
		Vector2(-13, 1), Vector2(0, -5.5), Vector2(13, 1), Vector2(0, 7.5),
	])
	draw_colored_polygon(diamond, Color(col.r, col.g, col.b, 0.62))
	if selected:
		var ring := PackedVector2Array([
			Vector2(-24, 1), Vector2(0, -11), Vector2(24, 1), Vector2(0, 13), Vector2(-24, 1),
		])
		draw_polyline(ring, Color(1.0, 0.86, 0.45, 0.95), 2.0, true)
