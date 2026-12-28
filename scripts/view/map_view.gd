class_name MapView
extends Node2D
## Static isometric terrain layer. Draws once (canvas commands are retained);
## the dynamic stuff (zones, markers) lives in MapOverlay.

const ISO_TW := 72.0
const ISO_TH := 36.0

const COL_GROUND_A := Color("#313d2d")
const COL_GROUND_B := Color("#2c3729")
const COL_ROAD_A := Color("#655d4d")
const COL_ROAD_B := Color("#5d5646")
const COL_FOREST_A := Color("#223424")
const COL_FOREST_B := Color("#1f3021")
const COL_FOREST_TOP := Color("#3e6140")
const COL_WATER_A := Color("#223847")
const COL_WATER_B := Color("#1f3341")
const COL_BUILDING_BASE := Color("#37414b")
const COL_BUILDING_ROOF := Color("#586572")
const COL_BUILDING_WALL := Color("#2a323a")
const COL_CRATES := Color("#7c6a46")
const COL_SANDBAGS := Color("#98865c")

var map: GridMapSim


func setup(p_map: GridMapSim) -> void:
	map = p_map
	queue_redraw()


func _draw() -> void:
	if map == null:
		return
	var hw := ISO_TW * 0.5 - 0.6
	var hh := ISO_TH * 0.5 - 0.6
	for y in map.h:
		for x in map.w:
			var c := Vector2(float(x - y) * (ISO_TW * 0.5), float(x + y + 1) * (ISO_TH * 0.5))
			_draw_tile(c, map.terrain[map.idx(x, y)], x, y, hw, hh)


func _diamond(c: Vector2, hw: float, hh: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(-hw, 0.0), c + Vector2(0.0, -hh), c + Vector2(hw, 0.0), c + Vector2(0.0, hh),
	])


func _draw_tile(c: Vector2, t: int, x: int, y: int, hw: float, hh: float) -> void:
	var checker := ((x + y) & 1) == 0
	var d := _diamond(c, hw, hh)
	match t:
		GridMapSim.Terrain.ROAD:
			draw_colored_polygon(d, COL_ROAD_A if checker else COL_ROAD_B)
		GridMapSim.Terrain.FOREST:
			draw_colored_polygon(d, COL_FOREST_A if checker else COL_FOREST_B)
			draw_circle(c + Vector2(-9.0, -5.0), 5.2, COL_FOREST_TOP)
			draw_circle(c + Vector2(8.0, 1.0), 4.4, COL_FOREST_TOP.darkened(0.12))
			draw_circle(c + Vector2(-1.0, -9.0), 3.8, COL_FOREST_TOP.lightened(0.06))
		GridMapSim.Terrain.WATER:
			draw_colored_polygon(d, COL_WATER_A if checker else COL_WATER_B)
			draw_line(c + Vector2(-15.0, 0.0), c + Vector2(9.0, -2.0), Color(0.45, 0.62, 0.72, 0.3), 1.5, true)
			draw_line(c + Vector2(-3.0, 5.0), c + Vector2(14.0, 3.0), Color(0.45, 0.62, 0.72, 0.2), 1.5, true)
		GridMapSim.Terrain.BUILDING:
			draw_colored_polygon(d, COL_BUILDING_BASE)
			# little iso block: roof diamond + hinted walls
			var roof_c := c + Vector2(0.0, -7.0)
			var roof := _diamond(roof_c, hw * 0.74, hh * 0.74)
			draw_colored_polygon(roof, COL_BUILDING_ROOF)
			draw_colored_polygon(PackedVector2Array([
				roof_c + Vector2(hw * 0.74, 0.0), roof_c + Vector2(0.0, hh * 0.74),
				c + Vector2(0.0, hh - 1.0), c + Vector2(hw - 2.0, -1.0),
			]), COL_BUILDING_WALL)
		GridMapSim.Terrain.CRATES:
			draw_colored_polygon(d, COL_GROUND_A if checker else COL_GROUND_B)
			draw_colored_polygon(_diamond(c + Vector2(0.0, 1.0), hw * 0.46, hh * 0.46), COL_CRATES)
			draw_line(c + Vector2(-hw * 0.46, 1.0), c + Vector2(hw * 0.46, 1.0), COL_CRATES.darkened(0.35), 1.2)
		GridMapSim.Terrain.SANDBAGS:
			draw_colored_polygon(d, COL_GROUND_A if checker else COL_GROUND_B)
			draw_colored_polygon(_diamond(c + Vector2(0.0, 1.0), hw * 0.56, hh * 0.56), COL_SANDBAGS)
			draw_colored_polygon(_diamond(c + Vector2(0.0, 1.0), hw * 0.28, hh * 0.28), COL_SANDBAGS.lightened(0.16))
		_:
			draw_colored_polygon(d, COL_GROUND_A if checker else COL_GROUND_B)
