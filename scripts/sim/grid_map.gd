class_name GridMapSim
extends RefCounted
## Authoritative grid for the grey-box slice.
## Simulation coordinates are float cell coordinates: (0,0) is the top-left
## cell's corner, cell (x, y) spans [x, x+1) x [y, y+1).

enum Terrain { GROUND, ROAD, FOREST, BUILDING, WATER, CRATES, SANDBAGS }

const COVER_NONE := 0
const COVER_HALF := 1
const COVER_FULL := 2

const ROAD_SPEED_MULT := 1.2
const FOREST_SPEED_MULT := 0.75

var w: int
var h: int
var terrain := PackedByteArray()
var cover := PackedByteArray()
var blocked := PackedByteArray()
var astar := AStarGrid2D.new()


func _init(p_w: int, p_h: int) -> void:
	w = p_w
	h = p_h
	terrain.resize(w * h)
	cover.resize(w * h)
	blocked.resize(w * h)
	terrain.fill(Terrain.GROUND)
	cover.fill(COVER_NONE)
	blocked.fill(0)
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()


func idx(x: int, y: int) -> int:
	return y * w + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h


func set_tile(x: int, y: int, t: int) -> void:
	if not in_bounds(x, y):
		return
	var i := idx(x, y)
	terrain[i] = t
	match t:
		Terrain.GROUND:
			blocked[i] = 0
			cover[i] = COVER_NONE
			astar.set_point_weight_scale(Vector2i(x, y), 1.0)
		Terrain.ROAD:
			blocked[i] = 0
			cover[i] = COVER_NONE
			astar.set_point_weight_scale(Vector2i(x, y), 1.0 / ROAD_SPEED_MULT)
		Terrain.FOREST:
			blocked[i] = 0
			cover[i] = COVER_HALF
			astar.set_point_weight_scale(Vector2i(x, y), 1.0 / FOREST_SPEED_MULT)
		Terrain.BUILDING:
			blocked[i] = 1
			cover[i] = COVER_FULL
			astar.set_point_weight_scale(Vector2i(x, y), 1.0)
		Terrain.WATER:
			blocked[i] = 1
			cover[i] = COVER_NONE
			astar.set_point_weight_scale(Vector2i(x, y), 1.0)
		Terrain.CRATES:
			blocked[i] = 0
			cover[i] = COVER_HALF
			astar.set_point_weight_scale(Vector2i(x, y), 1.0)
		Terrain.SANDBAGS:
			blocked[i] = 0
			cover[i] = COVER_FULL
			astar.set_point_weight_scale(Vector2i(x, y), 1.0)
	astar.set_point_solid(Vector2i(x, y), blocked[i] == 1)


func terrain_at(p: Vector2) -> int:
	var c := cell_of(p)
	if not in_bounds(c.x, c.y):
		return Terrain.WATER
	return terrain[idx(c.x, c.y)]


func cover_at(p: Vector2) -> int:
	var c := cell_of(p)
	if not in_bounds(c.x, c.y):
		return COVER_NONE
	return cover[idx(c.x, c.y)]


func speed_mult_at(p: Vector2) -> float:
	match terrain_at(p):
		Terrain.ROAD:
			return ROAD_SPEED_MULT
		Terrain.FOREST:
			return FOREST_SPEED_MULT
		_:
			return 1.0


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)), 0, w - 1), clampi(int(floor(p.y)), 0, h - 1))


func cell_center(c: Vector2i) -> Vector2:
	return Vector2(float(c.x) + 0.5, float(c.y) + 0.5)


func is_walkable_cell(x: int, y: int) -> bool:
	return in_bounds(x, y) and blocked[idx(x, y)] == 0


func is_walkable_at(p: Vector2) -> bool:
	if p.x < 0.0 or p.y < 0.0 or p.x >= float(w) or p.y >= float(h):
		return false
	return blocked[idx(int(floor(p.x)), int(floor(p.y)))] == 0


func nearest_walkable_cell(c: Vector2i) -> Vector2i:
	var cc := Vector2i(clampi(c.x, 0, w - 1), clampi(c.y, 0, h - 1))
	if is_walkable_cell(cc.x, cc.y):
		return cc
	for r in range(1, maxi(w, h)):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var x := cc.x + dx
				var y := cc.y + dy
				if is_walkable_cell(x, y):
					return Vector2i(x, y)
	return cc


func clamp_to_map(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 0.05, float(w) - 0.05), clampf(p.y, 0.05, float(h) - 0.05))


## Path of cell-centre waypoints from `from` to the walkable cell nearest `to`.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := nearest_walkable_cell(cell_of(from))
	var b := nearest_walkable_cell(cell_of(to))
	if a == b:
		out.append(cell_center(b))
		return out
	var ids: Array[Vector2i] = astar.get_id_path(a, b)
	for c in ids:
		out.append(cell_center(c))
	return out


## Straight-line line of sight. Blocked terrain (buildings, water) blocks it.
func has_los(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	if d < 0.001:
		return true
	var steps := int(ceil(d / 0.2))
	for i in range(1, steps):
		var p := a.lerp(b, float(i) / float(steps))
		var c := cell_of(p)
		if blocked[idx(c.x, c.y)] == 1:
			return false
	return true


## Best cover cell within `radius` cells of `around` (Chebyshev). Optionally
## prefers cells within `prefer_radius` of `prefer_center` (e.g. a zone the
## squad is holding). Returns (-1, -1) if nothing suitable is found.
func nearest_cover_cell(around: Vector2, radius: int, prefer_center := Vector2.INF, prefer_radius := 0.0) -> Vector2i:
	var cc := cell_of(around)
	var best := Vector2i(-1, -1)
	var best_score := -INF
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var x := cc.x + dx
			var y := cc.y + dy
			if not is_walkable_cell(x, y):
				continue
			var cv := cover[idx(x, y)]
			if cv <= COVER_NONE:
				continue
			if dx == 0 and dy == 0:
				continue
			var cp := cell_center(Vector2i(x, y))
			var d := cp.distance_to(around)
			if d > float(radius) + 0.25:
				continue
			var score := float(cv) * 2.0 - d
			if prefer_center != Vector2.INF and cp.distance_to(prefer_center) <= prefer_radius:
				score += 3.0
			if score > best_score:
				best_score = score
				best = Vector2i(x, y)
	return best
