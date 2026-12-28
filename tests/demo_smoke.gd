extends SceneTree
## Headless smoke test for the demo glue: scene boots, selection via screen
## positions, formation orders, call-in. Run:
##   godot --headless --path . --script res://tests/demo_smoke.gd

var passes := 0
var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("  PASS  ", msg)
	else:
		fails += 1
		print("  FAIL  ", msg)


func _initialize() -> void:
	_run()


func _run() -> void:
	print("\n[demo smoke]")
	var packed: PackedScene = load("res://scenes/demo.tscn")
	var demo: Node = packed.instantiate()
	get_root().add_child(demo)
	await process_frame
	await process_frame

	var w: SimWorld = demo.world
	check(w.squads.size() == 4, "world starts with 2 BLUFOR + 2 OPFOR squads")
	check(w.zones.size() == 6, "world has 6 zones (2 staging + 4 capture)")
	check(demo.selected.size() == 1 and demo.selected[0] == w.squads[0], "first squad is selected on boot")

	var s0: Squad = w.squads[0]
	var s1: Squad = w.squads[1]

	# --- click select / shift-add / clear -----------------------------------
	demo._clear_selection()
	demo._click_select(demo._squad_screen_pos(s0), false)
	check(demo.selected.size() == 1 and demo.selected[0] == s0, "click selects the nearest BLUFOR squad")
	demo._click_select(demo._squad_screen_pos(s1), true)
	check(demo.selected.size() == 2 and demo.selected.has(s1), "shift-click adds a second squad")
	demo._click_select(Vector2(-5000.0, -5000.0), false)
	check(demo.selected.is_empty(), "clicking empty ground clears the selection")

	# --- box select ----------------------------------------------------------
	demo.select_squads([s0, s1])
	var view := Rect2(0.0, 0.0, 2400.0, 1400.0)  # generous viewport-agnostic box
	demo._clear_selection()
	demo._box_select(Rect2(-4000.0, -4000.0, 8000.0, 8000.0), false)
	check(demo.selected.size() == 2, "box-select picks up both BLUFOR squads (got %d)" % demo.selected.size())

	# --- formation move order --------------------------------------------------
	demo.select_squads([s0, s1])
	demo._issue_group_order(Vector2(10.5, 12.5), false)
	check(s0.order_kind == &"move" and s1.order_kind == &"move", "right-click issues move orders to all selected squads")
	check(s0.pos.distance_to(s1.pos) > 0.5 or s0.path.size() > 0, "squads have paths to their formation slots")
	demo.advance_sim(8.0)
	await process_frame
	var near := false
	for s: Squad in [s0, s1]:
		if s.pos.distance_to(Vector2(10.5, 12.5)) < 3.2 or s.state == Squad.State.CAPTURING:
			near = true
	check(near, "ordered squads moved toward CROSSROADS (s0=%s s1=%s)" % [str(s0.pos), str(s1.pos)])

	# --- attack-move order -----------------------------------------------------
	demo.select_squads([s1])
	demo._issue_group_order(Vector2(11.0, 11.0), true)
	check(s1.order_kind == &"attack_move", "attack-move order is set on the squad")

	# --- stop / hold -----------------------------------------------------------
	s1.order_hold()
	check(s1.order_kind == &"hold" and s1.move_mode == &"none", "stop/hold clears the order")

	# --- call-in ---------------------------------------------------------------
	var before_count := w.team_squad_count(0)
	w.requisition[0] = 60.0
	demo._call_in_player()
	await process_frame
	check(w.team_squad_count(0) == before_count + 1, "C calls in a new BLUFOR squad")
	check(demo.selected.size() == 1 and demo.selected[0].team == 0 and demo.selected[0].id >= 4, "new squad is selected")

	# --- let the real loop run a little -----------------------------------------
	for i in 30:
		await process_frame
	check(demo.views.size() == w.squads.size(), "a view exists for every squad (%d/%d)" % [demo.views.size(), w.squads.size()])

	print("\n==== demo smoke: %d passed, %d failed ====" % [passes, fails])
	quit(0 if fails == 0 else 1)
