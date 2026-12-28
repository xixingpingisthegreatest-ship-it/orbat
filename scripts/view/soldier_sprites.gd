class_name SoldierSprites
extends RefCounted
## Loads the baked soldier sprite sheets + manifest (see tools/sprite_bake).
## Sheets are grids: columns = frames, rows = 8 iso facings.

const META_PATH := "res://assets/units/soldier/sprites/soldier_sprites.json"

static var _meta: Dictionary = {}
static var _textures: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _meta.is_empty():
		return
	if not FileAccess.file_exists(META_PATH):
		push_error("SoldierSprites: missing %s — run tools/sprite_bake/bake_soldier.gd" % META_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SoldierSprites: cannot parse " + META_PATH)
		return
	_meta = parsed
	for cname: String in _meta["clips"].keys():
		var clip: Dictionary = _meta["clips"][cname]
		_textures[cname] = load(String(clip["sheet"]))


static func clip_info(cname: String) -> Dictionary:
	_ensure_loaded()
	if _meta.is_empty():
		return {"frames": 1, "fps": 1.0, "loop": true}
	var clips: Dictionary = _meta["clips"]
	var key: String = cname if clips.has(cname) else "idle"
	var info: Dictionary = (clips[key] as Dictionary).duplicate()
	info["frames"] = int(info["frames"])
	info["fps"] = float(info["fps"])
	info["loop"] = bool(info["loop"])
	return info


static func texture_for(cname: String) -> Texture2D:
	_ensure_loaded()
	if _textures.is_empty():
		return null
	if _textures.has(cname):
		return _textures[cname]
	return _textures["idle"]


static func facings() -> int:
	_ensure_loaded()
	return int(_meta.get("facings", 8))


## Ground-pivot position inside a cell, in source pixels.
static func pivot() -> Vector2:
	_ensure_loaded()
	var p: Dictionary = _meta.get("pivot", {"x": 0.5, "y": 0.8})
	var cell := float(_meta.get("cell", 128))
	return Vector2(float(p["x"]), float(p["y"])) * cell
