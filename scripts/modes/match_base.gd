class_name MatchBase
extends Node3D
## Common match plumbing: map build, actor spawning, camera, HUD, chat, spectating.

signal finished(summary: Dictionary)
signal load_progress(text: String, frac: float)

var config := {}
var map: GameMap
var actors: Array[Actor] = []
var player: Actor
var pc: PlayerController
var cam: CameraRig
var hud: Hud
var time_left := 0.0
var phase := "loading"
var allow_dead_chat := true
var spectate_i := 0
var spectating: Actor = null
var over := false
var headless_sim := false # tests: player is a bot
var fx: Fx
var _used_names := {}


func mode_name() -> String:
	return "match"


func start(cfg: Dictionary) -> void:
	config = cfg
	headless_sim = cfg.get("sim", false)
	load_progress.emit("Building map...", 0.1)
	await get_tree().process_frame
	map = GameMap.new()
	map.name = "Map"
	add_child(map)
	map.build(cfg.get("map", "mansion"))
	fx = Fx.new()
	fx.name = "Fx"
	add_child(fx)
	load_progress.emit("Baking navigation...", 0.35)
	await get_tree().process_frame
	await get_tree().physics_frame
	var nav_map := map.get_world_3d().navigation_map
	var it := NavigationServer3D.map_get_iteration_id(nav_map)
	map.bake_navigation()
	# navigation maps sync asynchronously: wait until the baked region is live
	for i in 300:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(nav_map) != it and map.random_nav_point() != Vector3.ZERO:
			break
	load_progress.emit("Scouting hiding spots...", 0.6)
	await get_tree().process_frame
	map.analyze()
	load_progress.emit("Spawning robots...", 0.75)
	await get_tree().process_frame
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)
	_spawn_actors()
	hud = Hud.new()
	hud.name = "Hud"
	hud.game_match = self
	add_child(hud)
	if not headless_sim:
		load_progress.emit("Warming up shaders...", 0.9)
		await _prewarm()
	load_progress.emit("Ready!", 1.0)
	setup_mode()


## Override: spawns roles, starts timers.
func setup_mode() -> void:
	pass


func _spawn_actors() -> void:
	var n: int = 1 + int(config.get("bots", 7))
	var spawns := map.spawn_points.duplicate()
	spawns.shuffle()
	for i in n:
		var a := Actor.new()
		var is_p := i == 0 and not headless_sim
		var nm: String = Game.player_name if is_p else Game.random_bot_name(_used_names)
		var col: Color
		if is_p:
			col = Game.color_of(Game.equipped.color)
		else:
			col = Color.from_hsv(randf(), randf_range(0.35, 0.8), randf_range(0.55, 0.95))
		a.name = "Actor_%d" % i
		add_child(a)
		a.setup(nm, col, is_p)
		a.game_match = self
		a.global_position = spawns[i % spawns.size()] + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		a.rotation.y = randf() * TAU
		a.died.connect(_on_actor_died)
		if is_p:
			player = a
			a.rig.set_hat(Game.HATS[Game.equipped.hat][1])
			pc = PlayerController.new()
			pc.name = "PlayerController"
			pc.actor = a
			pc.cam = cam
			pc.game_match = self
			a.add_child(pc)
		else:
			if randf() < 0.45:
				var hats := Game.HATS.keys()
				a.rig.set_hat(Game.HATS[hats.pick_random()][1])
		actors.append(a)
	if player == null:
		player = actors[0]
	cam.set_target(player)
	cam.yaw = player.rotation.y


func make_brain(_a: Actor) -> BotBrain:
	return BotBrain.new()


func attach_brains() -> void:
	for a in actors:
		if a.is_player:
			continue
		if a.brain:
			a.brain.queue_free()
		var b := make_brain(a)
		b.name = "Brain"
		a.add_child(b)
		b.init(a, self)
		a.brain = b


func _prewarm() -> void:
	# look around from above so every material/light variant is drawn once
	var c := Vector3(map.building.get_center().x, 0, map.building.get_center().y)
	var saved_target := cam.target
	cam.target = null
	var probes := [Vector3(0, 2, 0), Vector3(-10, 2, 6), Vector3(10, 2, -6), Vector3(0, 12, 20), Vector3(0, 2, 18)]
	fx.prewarm(c + Vector3(0, 1.5, 0))
	for p in probes:
		cam.global_position = c + p
		cam.rotation = Vector3(-0.3, randf() * TAU, 0)
		await get_tree().process_frame
		await get_tree().process_frame
	cam.target = saved_target


func _process(delta: float) -> void:
	if over or phase == "loading":
		return
	process_match(delta)
	if spectating and not is_instance_valid(spectating):
		spectating = null


## Override for per-frame mode logic.
func process_match(_delta: float) -> void:
	pass


func player_action(_a: String, _pressed: bool) -> void:
	pass


func is_visible_actor(_o: Actor) -> bool:
	return true


func alive_actors() -> Array[Actor]:
	var out: Array[Actor] = []
	for a in actors:
		if a.alive:
			out.append(a)
	return out


# ------------------------------------------------------------------ chat & feed
func chat(a: Actor, msg: String) -> void:
	if hud:
		hud.add_chat(a.display_name, a.body_color, msg, not a.alive)
	if a != player:
		Sfx.play("chat", -14.0, randf_range(0.9, 1.15))
	for o in actors:
		if o.brain and o != a and o.brain.has_method("on_chat"):
			o.brain.on_chat(a, msg)


func system(msg: String, col := Color(1, 0.85, 0.4)) -> void:
	if hud:
		hud.add_system(msg, col)


func _on_actor_died(_a: Actor, _killer: Actor, _cause: String) -> void:
	pass


# ------------------------------------------------------------------ spectate
func spectate_next(dir := 1) -> void:
	var alive := alive_actors()
	if alive.is_empty():
		return
	spectate_i = posmod(spectate_i + dir, alive.size())
	spectating = alive[spectate_i]
	cam.set_target(spectating)
	if hud:
		hud.set_spectate(spectating.display_name)


func finish(summary: Dictionary) -> void:
	if over:
		return
	over = true
	phase = "over"
	if pc:
		pc.enabled = false
		pc.capture_mouse(false)
	finished.emit(summary)


## Delayed callback owned by the match (dies with it, pauses with it).
func after(delay: float, cb: Callable) -> void:
	create_tween().tween_callback(cb).set_delay(maxf(delay, 0.0))
