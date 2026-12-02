extends Node
## Windowed visual check: captures screenshots of the menu and both modes to /tmp/mm_shots.
## Run: ~/.agents/bin/heavy 180 godot --path . res://tests/capture.tscn

const OUT := "/tmp/mm_shots"
var only := OS.get_environment("CAP_ONLY")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	if OS.get_environment("CAP_TOUCH") == "1":
		Game.settings.touch_controls = 1
	get_tree().create_timer(170.0).timeout.connect(func(): get_tree().quit())
	_run.call_deferred()


func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [OUT, n])
	print("shot ", n)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	if only == "" or only == "menu":
		var menu := MainMenu.new()
		add_child(menu)
		await wait(2.5)
		await shot("menu")
		menu.queue_free()
		await wait(0.3)
	if only == "" or only == "murder":
		await _murder()
	if only == "" or only == "cham":
		await _chameleon()
	get_tree().quit()


func _start(cfg: Dictionary) -> MatchBase:
	Game.match_config = cfg
	var m: MatchBase = MurderMatch.new() if cfg.mode == "murder" else ChameleonMatch.new()
	add_child(m)
	await m.start(cfg)
	return m


func _murder() -> void:
	var m := await _start({"mode": "murder", "map": "mansion", "bots": 7, "difficulty": 1, "player_role": "sheriff"})
	await wait(1.0)
	await shot("mm_reveal")
	await wait(4.5)
	m.cam.yaw = PI
	m.cam.pitch = -0.25
	await wait(1.0)
	await shot("mm_play")
	m.player_action("secondary", true)
	await wait(0.8)
	await shot("mm_aim")
	m.player_action("secondary", false)
	# overview from the garden
	m.cam.set_target(null)
	m.cam.target = null
	m.cam.global_position = Vector3(0, 9, 34)
	m.cam.rotation = Vector3(-0.35, 0, 0)
	m.cam.arm.spring_length = 0.0
	await wait(0.8)
	await shot("mm_garden")
	# look at a bot up close
	var b: Actor = m.actors[3]
	m.cam.set_target(b)
	m.cam.arm.spring_length = 3.0
	m.cam.yaw = b.rotation.y + PI
	await wait(1.5)
	await shot("mm_bot")
	m.queue_free()
	await wait(0.5)


func _chameleon() -> void:
	var m := await _start({"mode": "chameleon", "map": "factory", "bots": 5, "difficulty": 2, "player_role": "hider", "rounds": 1, "prep_time": 40.0})
	var cm := m as ChameleonMatch
	await wait(2.0)
	await shot("ch_start")
	cm.player_action("paint_mode", true)
	await wait(1.0)
	cm.pick_color(Color(0.25, 0.4, 0.6))
	await wait(0.5)
	await shot("ch_paint")
	cm.player_action("paint_mode", true)
	Engine.time_scale = 3.0
	await wait(24.0)
	Engine.time_scale = 1.0
	# look at each hider bot that has painted
	var i := 0
	for h in cm.hiders:
		if h == cm.player:
			continue
		cm.cam.set_target(h)
		var n: Vector3 = h.brain.spot.get("normal", Vector3.FORWARD) if h.brain.spot.size() > 0 else Vector3.FORWARD
		cm.cam.yaw = atan2(n.x, n.z)
		cm.cam.pitch = -0.15
		cm.cam.distance = 4.0
		await wait(1.2)
		await shot("ch_hider_%d" % i)
		i += 1
		if i >= 4:
			break
	m.queue_free()
	await wait(0.5)
