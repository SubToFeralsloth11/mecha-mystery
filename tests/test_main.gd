extends Node
## Headless tests: paint/surface maths, then full bot-only simulations of both modes on both maps.

var failures := 0
var _finished := false
var _summary := {}


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("== unit checks")
	_unit()
	var only := OS.get_environment("MM_ONLY")
	for spec in [["murder", "mansion"], ["chameleon", "factory"], ["murder", "factory"], ["chameleon", "mansion"]]:
		if only != "" and only != spec[0] + "_" + spec[1]:
			continue
		await _sim(spec[0], spec[1])
	if only == "" or only == "flow":
		await _flow()
	print("== done, failures: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Menu -> murder (real player HUD) -> results -> play again -> chameleon -> menu.
func _flow() -> void:
	print("== flow")
	var main := Main.new()
	add_child(main)
	await get_tree().process_frame
	check(main.menu != null, "menu shown")
	main.start_match({"mode": "murder", "map": "mansion", "bots": 5, "difficulty": 1, "round_time": 12.0, "player_role": "innocent"})
	var res: ResultsScreen = await _wait_results(main, 60.0)
	check(res != null, "murder match reached results")
	if res:
		res.again.emit()
		await get_tree().process_frame
		check(main.current != null, "play again started a new match")
		res = await _wait_results(main, 60.0)
		check(res != null, "second match reached results")
	# chameleon with the human as hider: paint mode, eyedrop, camo, poses, then quit via pause path
	if res:
		res.to_menu.emit()
		await get_tree().process_frame
	main.start_match({"mode": "chameleon", "map": "factory", "bots": 4, "difficulty": 1, "rounds": 1, "prep_time": 6.0, "hunt_time": 6.0, "player_role": "hider"})
	while main.current == null or main.current.phase == "loading":
		await get_tree().process_frame
	var cm := main.current as ChameleonMatch
	cm.player_action("paint_mode", true)
	check(cm.paint_on, "paint mode opens")
	cm.pick_color(Color(0.3, 0.5, 0.2))
	cm.set_tool("fill_all")
	check(SurfaceLib.color_dist(cm.player.rig.atlas.get_pixel(100, 100), Color(0.3, 0.5, 0.2)) < 0.02, "fill all paints the body")
	cm.player.rig.undo()
	cm.set_player_pose(RobotRig.Pose.BALL)
	cm.player_action("paint_mode", true)
	check(not cm.paint_on, "paint mode closes")
	res = await _wait_results(main, 60.0)
	check(res != null, "chameleon match reached results")
	if res:
		res.to_menu.emit()
		await get_tree().process_frame
		check(main.menu != null, "back to menu")
	main.queue_free()
	await get_tree().process_frame


func _wait_results(main: Main, timeout: float) -> ResultsScreen:
	Engine.time_scale = 4.0
	var t := 0.0
	while t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
		for c in main.get_children():
			if c is ResultsScreen and not c.is_queued_for_deletion():
				Engine.time_scale = 1.0
				return c
	Engine.time_scale = 1.0
	return null


func _unit() -> void:
	# surface pattern mirror sanity
	var c1 := SurfaceLib.color_at("floor_marble", Vector3(0.4, 0, 0.4), Vector3.UP)
	var c2 := SurfaceLib.color_at("floor_marble", Vector3(1.2, 0, 0.4), Vector3.UP)
	check(SurfaceLib.color_dist(c1, c2) > 0.3, "checker alternates between tiles")
	var b := SurfaceLib.color_at("ext_brick", Vector3(0.2, 0.08, 0), Vector3.BACK)
	check(b.r > b.b, "brick is reddish")
	# rig paint mapping round trip
	var holder := Node3D.new()
	add_child(holder)
	var rig := RobotRig.new()
	holder.add_child(rig)
	for reg in RobotRig.REGIONS:
		var r: Rect2i = RobotRig.REGIONS[reg][0]
		var px := Vector2(r.position.x + r.size.x * 0.3, r.position.y + r.size.y * 0.6)
		var rest := rig.atlas_to_rest(reg, px.x, px.y)
		var back := rig.rest_to_atlas(reg, rest)
		check(back.distance_to(px) < 1.5, "atlas<->rest round trip %s" % reg)
	rig.fill_all(Color(0.2, 0.6, 0.3))
	var vc := rig.visible_color(Vector3(0, 1.2, 5))
	check(SurfaceLib.color_dist(vc, Color(0.2, 0.6, 0.3)) < 0.05, "visible colour matches uniform paint")
	check(rig.parts.size() == 19, "robot has 19 parts (got %d)" % rig.parts.size())
	holder.queue_free()


func _on_finished(s: Dictionary) -> void:
	_finished = true
	_summary = s


func _sim(mode: String, map: String) -> void:
	print("== sim %s on %s" % [mode, map])
	_finished = false
	_summary = {}
	var cfg := {"mode": mode, "map": map, "bots": 7 if mode == "murder" else 5, "difficulty": 1, "sim": true,
		"round_time": 150.0, "prep_time": 40.0, "hunt_time": 100.0, "rounds": 1, "infection": false}
	Game.match_config = cfg
	var m: MatchBase = MurderMatch.new() if mode == "murder" else ChameleonMatch.new()
	m.finished.connect(_on_finished)
	add_child(m)
	var t0 := Time.get_ticks_msec()
	await m.start(cfg)
	print("  load ms: %d  spots: %d  coins: %d" % [Time.get_ticks_msec() - t0, m.map.hide_spots.size(), m.map.coin_points.size()])
	check(m.map.hide_spots.size() > 40, "map has hide spots")
	check(m.map.coin_points.size() > 20, "map has coin points")
	var path := NavigationServer3D.map_get_path(m.map.nav_map, m.map.spawn_points[0], m.map.random_nav_point(), true)
	check(path.size() > 1, "navmesh path exists")
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 16
	var chats := [0]
	var hud_add := func(): pass
	var steps := 0
	var max_steps := 60 * 60 * 3
	var painted_checked := false
	while not _finished and steps < max_steps:
		await get_tree().physics_frame
		steps += 1
		if mode == "chameleon" and not painted_checked and m.phase == "hunt":
			painted_checked = true
			var painted := 0
			var cm := m as ChameleonMatch
			for h in cm.hiders:
				var px := h.rig.atlas.get_pixel(128, 128)
				if SurfaceLib.color_dist(px, Color(0.94, 0.94, 0.94)) > 0.04:
					painted += 1
			print("  hiders painted at hunt start: %d/%d" % [painted, cm.hiders.size()])
			var sb: ChameleonBot = cm.seekers[0].brain
			for h in cm.hiders:
				if h.brain == null or h.brain.spot.is_empty():
					continue
				var n: Vector3 = h.brain.spot.normal
				var eye: Vector3 = h.center_pos() + Vector3(n.x, 0, n.z).normalized() * 4.0 + Vector3(0, 0.6, 0)
				var mmv := sb._mismatch(h, eye)
				var sp: Dictionary = h.brain.spot.get("paint", {})
				print("    camo %s pose=%s surf=%s front-mismatch=%.3f backdist=%.2f vis=%s state=%s" % [h.display_name, RobotRig.POSE_NAMES[h.rig.pose], sp.get("surf", "?"), mmv.x, mmv.y, h.rig.visible_color(eye).to_html(false), h.brain.state])
			check(painted >= cm.hiders.size() - 1, "bot hiders painted themselves")
	Engine.time_scale = 1.0
	var sim_s := steps / 60.0
	check(_finished, "%s match finished (sim %.0fs)" % [mode, sim_s])
	if mode == "murder":
		var mm := m as MurderMatch
		var coins := 0
		for a in mm.actors:
			coins += a.data.get("coins", 0)
		print("  winner: %s  kills: %d  coins collected: %d  chat lines: %d" % [_summary.get("winner", "?"), mm.kill_log.size(), coins, m.hud.chat_box.get_child_count()])
		for k in mm.kill_log:
			print("    %s -> %s (%s)" % [k[0].display_name + "[" + k[0].role + "]" if k[0] else "-", k[1].display_name + "[" + k[1].role + "]", k[2]])
		check(coins > 0, "bots collected coins")
		check(mm.kill_log.size() > 0, "murderer bot got at least one kill")
	else:
		var cm := m as ChameleonMatch
		print("  found: %d  scores: %s" % [cm.round_found.size(), str(cm._rows().map(func(r): return r.score))])
	m.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
