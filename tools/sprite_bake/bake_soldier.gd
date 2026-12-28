extends SceneTree
## ORBAT — soldier sprite baker.
##
## Renders every animation clip of res://assets/units/soldier/soldier.glb from a
## fixed isometric camera (orthographic, 30° elevation, 45° azimuth) at 8 facings
## and writes one horizontal sprite sheet per clip plus a JSON manifest.
##
## Needs a GPU/rendering context (SubViewport rendering does not work with
## --headless). Run from the project root:
##
##   Godot --path . --script res://tools/sprite_bake/bake_soldier.gd
##
## Output:
##   assets/units/soldier/sprites/<clip>.png   rows = facings, columns = frames
##   assets/units/soldier/sprites/soldier_sprites.json
##
## Sheet layout: cell (col, row) = frame `col` of facing `row`.
## Facing i = model rotated i * 45° about +Y; facing 0 faces the camera
## (screen-down / south in game terms).

const MODEL_PATH := "res://assets/units/soldier/soldier.glb"
const OUT_DIR := "res://assets/units/soldier/sprites"
const OUT_JSON := "res://assets/units/soldier/sprites/soldier_sprites.json"

const CELL := 128
const FACINGS := 8
const ELEVATION_DEG := 30.0
const AZIMUTH_DEG := 45.0
const ORTHO_SIZE := 2.6
const CAMERA_TARGET := Vector3(0.0, 0.92, 0.0)
const CAMERA_DIST := 12.0
const MODEL_YAW_OFFSET_DEG := 90.0

# frames = number of sampled columns; fps = playback speed in game; loop = sample
# [t0, t1) so the last column does not duplicate the first frame.
const CLIPS := [
	{"name": "idle", "frames": 6, "loop": true, "fps": 8.0},
	{"name": "walk", "frames": 8, "loop": true, "fps": 8.0},
	{"name": "fire", "frames": 8, "loop": false, "fps": 8.0},
	{"name": "hit", "frames": 6, "loop": false, "fps": 8.0},
	{"name": "death", "frames": 8, "loop": false, "fps": 6.0},
	{"name": "reload", "frames": 8, "loop": false, "fps": 8.0, "t0": 0.0, "t1": 3.0},
]

func _initialize() -> void:
	_run()

func _run() -> void:
	var out_abs := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)

	var packed: PackedScene = load(MODEL_PATH)
	if packed == null:
		push_error("bake_soldier: cannot load " + MODEL_PATH)
		quit(1)
		return

	# --- Offscreen render target -------------------------------------------
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL, CELL)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_hdr_2d = false
	get_root().add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.84, 0.92)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.light_energy = 1.3
	key.light_color = Color(1.0, 0.96, 0.88)
	key.rotation_degrees = Vector3(-42.0, -38.0, 0.0)
	key.shadow_enabled = false
	vp.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.light_energy = 0.5
	rim.light_color = Color(0.62, 0.76, 1.0)
	rim.rotation_degrees = Vector3(-24.0, 140.0, 0.0)
	rim.shadow_enabled = false
	vp.add_child(rim)

	var yaw := deg_to_rad(AZIMUTH_DEG)
	var pitch := deg_to_rad(ELEVATION_DEG)
	var cam_dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = ORTHO_SIZE
	cam.near = 0.05
	cam.far = 60.0
	vp.add_child(cam)
	cam.look_at_from_position(CAMERA_TARGET + cam_dir * CAMERA_DIST, CAMERA_TARGET, Vector3.UP)
	cam.current = true

	# --- Model + animation player ------------------------------------------
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	vp.add_child(pivot)
	var model: Node3D = packed.instantiate()
	pivot.add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		push_error("bake_soldier: no AnimationPlayer in " + MODEL_PATH)
		quit(1)
		return
	var ap: AnimationPlayer = aps[0]
	ap.playback_default_blend_time = 0.0

	# Let textures, shaders and the first frames settle before capturing.
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw

	var meta := {
		"source": MODEL_PATH,
		"cell": CELL,
		"facings": FACINGS,
		"facing_order": "facing i = model rotated i*45° about +Y; 0 faces the camera (screen-down / south)",
		"camera": {
			"elevation_deg": ELEVATION_DEG,
			"azimuth_deg": AZIMUTH_DEG,
			"ortho_size": ORTHO_SIZE,
			"target": [CAMERA_TARGET.x, CAMERA_TARGET.y, CAMERA_TARGET.z],
		},
		"clips": {},
	}

	for clip in CLIPS:
		var cname: String = clip.name
		if not ap.has_animation(cname):
			push_warning("bake_soldier: animation '%s' missing from %s" % [cname, MODEL_PATH])
			continue
		var anim := ap.get_animation(cname)
		var t0: float = float(clip.get("t0", 0.0))
		var t1: float = float(clip.get("t1", anim.length))
		var frames: int = int(clip.frames)
		var sheet := Image.create(frames * CELL, FACINGS * CELL, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0, 0, 0, 0))

		for f in FACINGS:
			pivot.rotation.y = deg_to_rad(MODEL_YAW_OFFSET_DEG) + TAU * float(f) / float(FACINGS)
			for i in frames:
				var t: float
				if clip.loop:
					t = t0 + (t1 - t0) * float(i) / float(frames)
				else:
					t = t0 + (t1 - t0) * float(i) / float(maxi(1, frames - 1))
				ap.play(cname)
				ap.seek(t, true)
				ap.pause()
				await process_frame
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(i * CELL, f * CELL))

		sheet.generate_mipmaps()
		var file := "%s/%s.png" % [OUT_DIR, cname]
		var err := sheet.save_png(ProjectSettings.globalize_path(file))
		if err != OK:
			push_error("bake_soldier: failed to save " + file)
			quit(1)
			return
		meta.clips[cname] = {
			"sheet": file,
			"frames": frames,
			"loop": clip.loop,
			"fps": clip.fps,
		}
		print("baked %-6s %d frames x %d facings -> %s" % [cname, frames, FACINGS, file])

	# Ground pivot: where the model origin (feet, y = 0) lands inside a cell.
	var pivot_y: float = 0.5 + (CAMERA_TARGET.y) * cos(pitch) / ORTHO_SIZE
	meta["pivot"] = {"x": 0.5, "y": pivot_y}

	var jf := FileAccess.open(OUT_JSON, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(meta, "  "))
		jf.close()
		print("manifest -> ", OUT_JSON)
	await process_frame
	quit(0)
