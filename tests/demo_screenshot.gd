extends SceneTree
## Boots the demo scene, runs a scripted opening, saves a screenshot and quits.
## Needs a rendering context (not --headless):
##   Godot --path . --resolution 1440x900 --script res://tests/demo_screenshot.gd -- /tmp/orbat_demo.png

func _initialize() -> void:
	_run()


func _run() -> void:
	var out := "/tmp/orbat_demo.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]

	var packed: PackedScene = load("res://scenes/demo.tscn")
	var demo: Node = packed.instantiate()
	get_root().add_child(demo)
	for i in 4:
		await process_frame

	# Let OPFOR's commander wake up and start moving; send BLUFOR to CROSSROADS.
	demo.advance_sim(5.0)
	demo.select_squads([demo.world.squads[0], demo.world.squads[1]])
	demo._issue_group_order(Vector2(10.5, 12.5), false)
	demo.advance_sim(6.0)
	demo.focus_camera(Vector2(10.5, 11.5))
	demo.cam_zoom = 0.82
	demo.select_squads([demo.world.squads[0], demo.world.squads[1]])

	for i in 6:
		await process_frame
	var img: Image = get_root().get_texture().get_image()
	var err := img.save_png(out)
	print("screenshot ", out, " err=", err, " size=", img.get_size())
	quit(0 if err == OK else 1)
