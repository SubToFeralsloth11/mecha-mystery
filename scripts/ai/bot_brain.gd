class_name BotBrain
extends Node
## Shared bot behaviour: navigation with human-ish steering, gaze, perception, reaction
## delays, idle fidgets and chat with personality (typos, slang, typing time).

var actor: Actor
var gm: Node # match
var map: GameMap

# personality 0..1
var skill := 0.5
var reaction := 0.45 # seconds
var bravery := 0.5
var social := 0.5
var chatty := 0.5
var fidget := 0.5
var style := "lower" # lower, caps, proper, emoji, kid
var typo_rate := 0.08

# navigation
var path := PackedVector3Array()
var path_i := 0
var goal := Vector3.ZERO
var has_goal := false
var run := false
var crouch_walk := false
var arrive_dist := 0.6
var _repath_t := 0.0
var _stuck_t := 0.0
var _stuck_check_pos := Vector3.ZERO
var _wobble := randf() * 10.0

# gaze
var look_actor: Actor = null
var look_point: Variant = null
var _scan_t := 0.0
var _scan_target: Variant = null
var _glance_t := 0.0

# timing
var _think_acc := randf() * 0.15
var think_rate := 0.12
var _events: Array = [] # [time, Callable]
var typing_until := 0.0
var now := 0.0


func init(a: Actor, m: Node) -> void:
	actor = a
	gm = m
	map = m.map
	_randomize_personality()


func _randomize_personality() -> void:
	var diff: int = Game.match_config.get("difficulty", 1)
	var base: float = [0.3, 0.55, 0.8][clampi(diff, 0, 2)]
	skill = clampf(base + randf_range(-0.2, 0.2), 0.05, 1.0)
	reaction = lerpf(0.75, 0.22, skill) + randf_range(-0.05, 0.12)
	bravery = randf()
	social = randf()
	chatty = randf_range(0.15, 1.0)
	fidget = randf()
	style = ["lower", "lower", "lower", "caps", "proper", "emoji", "kid"].pick_random()
	typo_rate = randf_range(0.0, 0.14)


# ------------------------------------------------------------------ loop
func _physics_process(delta: float) -> void:
	if actor == null or not actor.alive:
		return
	now += delta
	# delayed reactions
	var i := 0
	while i < _events.size():
		if _events[i][0] <= now:
			var cb: Callable = _events[i][1]
			_events.remove_at(i)
			if cb.is_valid():
				cb.call()
		else:
			i += 1
	_think_acc += delta
	if _think_acc >= think_rate:
		think(_think_acc)
		_think_acc = 0.0
	_steer(delta)
	_update_gaze(delta)


## Override in subclasses. dt = time since last think.
func think(_dt: float) -> void:
	pass


func later(delay: float, cb: Callable) -> void:
	_events.append([now + delay, cb])


func react(cb: Callable, extra := 0.0) -> void:
	later(reaction * randf_range(0.8, 1.35) + extra, cb)


# ------------------------------------------------------------------ navigation
func go_to(p: Vector3, sprint := false) -> void:
	goal = p
	has_goal = true
	run = sprint
	_repath()


func stop() -> void:
	has_goal = false
	path = PackedVector3Array()
	actor.move_dir = Vector3.ZERO


func arrived() -> bool:
	return not has_goal


func dist_to_goal() -> float:
	return actor.global_position.distance_to(goal)


func _repath() -> void:
	_repath_t = 0.0
	var from := actor.global_position
	path = NavigationServer3D.map_get_path(map.nav_map, from, goal, true)
	path_i = 1 if path.size() > 1 else 0


func _steer(delta: float) -> void:
	if typing_until > now and not run:
		actor.move_dir = Vector3.ZERO
		return
	if not has_goal or path.is_empty():
		actor.move_dir = actor.move_dir.move_toward(Vector3.ZERO, delta * 6.0)
		return
	_repath_t += delta
	if _repath_t > 1.5:
		_repath()
		if path.is_empty():
			has_goal = false
			return
	var pos := actor.global_position
	while path_i < path.size() - 1 and Vector2(path[path_i].x - pos.x, path[path_i].z - pos.z).length() < 0.45:
		path_i += 1
	var wp := path[mini(path_i, path.size() - 1)]
	var to := Vector3(wp.x - pos.x, 0, wp.z - pos.z)
	var flat_goal := Vector2(goal.x - pos.x, goal.z - pos.z).length()
	if flat_goal < arrive_dist or (path_i >= path.size() - 1 and to.length() < 0.35):
		has_goal = false
		actor.move_dir = Vector3.ZERO
		return
	var dir := to.normalized()
	# human imperfection: gentle weave, stronger for low skill
	_wobble += delta * 1.7
	var weave := sin(_wobble) * lerpf(0.22, 0.06, skill)
	dir = dir.rotated(Vector3.UP, weave)
	# separation from nearby robots
	for o in gm.actors:
		if o == actor or not o.alive:
			continue
		var d: Vector3 = pos - o.global_position
		d.y = 0
		var l := d.length()
		if l < 1.0 and l > 0.01:
			dir += d / l * (1.0 - l) * 0.9
	dir.y = 0
	var slow := clampf(flat_goal / 1.2, 0.35, 1.0)
	actor.move_dir = dir.normalized() * slow
	actor.want_sprint = run
	actor.want_crouch = crouch_walk
	# stuck handling
	_stuck_t += delta
	if _stuck_t > 1.2:
		if pos.distance_to(_stuck_check_pos) < 0.35:
			actor.want_jump = true
			var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.8
			path = NavigationServer3D.map_get_path(map.nav_map, pos + side, goal, true)
			path_i = 0
		_stuck_check_pos = pos
		_stuck_t = 0.0


# ------------------------------------------------------------------ gaze
func _update_gaze(delta: float) -> void:
	var target: Variant = null
	if look_actor and is_instance_valid(look_actor) and look_actor.alive:
		target = look_actor.eye_pos()
	elif look_point != null:
		target = look_point
	else:
		# natural scanning: look down the path, glance at things
		_scan_t -= delta
		if _scan_t <= 0.0:
			_scan_t = randf_range(0.6, 2.4)
			_scan_target = _pick_glance()
		target = _scan_target
	actor.look_point = target
	# stationary bots turn their whole body toward what they look at sometimes
	if not has_goal and target != null:
		var tp: Vector3 = target
		var d := tp - actor.global_position
		d.y = 0
		if d.length() > 0.5:
			var fwd := actor.forward()
			if fwd.angle_to(d) > 1.0:
				actor.face_dir = d
	elif has_goal:
		actor.face_dir = null


func _pick_glance() -> Variant:
	var r := randf()
	if r < 0.45:
		# nearest robot in front
		var best: Actor = null
		var bd := 14.0
		for o in gm.actors:
			if o == actor or not o.alive or not gm.is_visible_actor(o):
				continue
			var d: float = o.global_position.distance_to(actor.global_position)
			if d < bd:
				bd = d
				best = o
		if best:
			return best.eye_pos()
	if r < 0.75 and has_goal and path.size() > 0:
		var wp := path[mini(path_i + 1, path.size() - 1)]
		return wp + Vector3(0, 1.5, 0)
	var a := randf() * TAU
	return actor.eye_pos() + Vector3(sin(a) * 5.0, randf_range(-1.5, 1.0), cos(a) * 5.0)


func view_dir() -> Vector3:
	if actor.look_point != null:
		var d: Vector3 = (actor.look_point as Vector3) - actor.eye_pos()
		if d.length() > 0.1:
			return d.normalized()
	return actor.forward()


# ------------------------------------------------------------------ perception
func can_see_point(p: Vector3, fov_deg := 110.0, max_dist := 30.0) -> bool:
	var eye := actor.eye_pos()
	var d := p - eye
	var l := d.length()
	if l > max_dist:
		return false
	if l > 1.2 and rad_to_deg(view_dir().angle_to(d)) > fov_deg * 0.5:
		return false
	var rq := PhysicsRayQueryParameters3D.create(eye, p, 1)
	return actor.get_world_3d().direct_space_state.intersect_ray(rq).is_empty()


func can_see(o: Actor, fov_deg := 110.0, max_dist := 30.0) -> bool:
	if o == null or not o.alive:
		return false
	return can_see_point(o.center_pos() + Vector3(0, 0.4, 0), fov_deg, max_dist)


func line_clear(a: Vector3, b: Vector3) -> bool:
	var rq := PhysicsRayQueryParameters3D.create(a, b, 1)
	return actor.get_world_3d().direct_space_state.intersect_ray(rq).is_empty()


# ------------------------------------------------------------------ chat
func say(text: String, extra_delay := 0.0, urgent := false) -> void:
	if text == "":
		return
	var msg := humanize(text)
	var type_time := 0.35 + msg.length() * lerpf(0.09, 0.045, skill) * (0.5 if urgent else 1.0)
	var start := reaction + extra_delay
	if not urgent and msg.length() > 14:
		later(start, func(): typing_until = now + type_time)
	later(start + type_time, func():
		if actor.alive or gm.allow_dead_chat:
			gm.chat(actor, msg)
			if randf() < typo_rate * 0.5 and msg.length() > 8:
				var w: PackedStringArray = text.split(" ")
				var fix: String = w[randi() % w.size()]
				if fix.length() > 3:
					later(1.0 + randf(), func(): gm.chat(actor, "*" + fix.to_lower()))
	)


func humanize(text: String) -> String:
	var t := text
	if style != "proper":
		var subs := {"you": "u", "are": "r", "really": "rly", "because": "bc", "okay": "ok", "people": "ppl", "please": "pls",
			"what": "wat", "why": "y", "though": "tho", "probably": "prob", "something": "smth", "going to": "gonna", "i don't know": "idk"}
		for k in subs:
			if randf() < 0.6:
				t = t.replace(k, subs[k])
	var words := t.split(" ")
	for i in words.size():
		var w := words[i]
		if w.length() > 3 and randf() < typo_rate:
			var j := randi_range(1, w.length() - 2)
			if randf() < 0.5:
				w = w.substr(0, j) + w[j + 1] + w[j] + w.substr(j + 2)
			else:
				w = w.substr(0, j) + w.substr(j + 1)
			words[i] = w
	t = " ".join(words)
	match style:
		"lower":
			t = t.to_lower().replace(".", "").replace(",", "")
			if t.ends_with("?") and randf() < 0.5:
				t = t.trim_suffix("?")
		"caps":
			if randf() < 0.55:
				t = t.to_upper()
		"proper":
			t = t.capitalize() if t.length() < 3 else t[0].to_upper() + t.substr(1)
		"emoji":
			t = t.to_lower() + " " + [":)", "xD", "lol", ":P", ":O", "<3", "haha"].pick_random()
		"kid":
			t = t.to_lower()
			if randf() < 0.4:
				t += ["!!!", "!!", " lol", " bruh", " omg"].pick_random()
	return t


# ------------------------------------------------------------------ fidgets
func idle_fidget() -> void:
	var r := randf()
	if r < 0.25 * fidget:
		actor.want_jump = true
	elif r < 0.33:
		actor.rig.play_action("wave")
	elif r < 0.38 * (0.5 + fidget):
		# crouch spam
		actor.want_crouch = true
		later(0.25, func(): actor.want_crouch = false)
		later(0.5, func(): actor.want_crouch = true)
		later(0.75, func(): actor.want_crouch = false)
	elif r < 0.45:
		actor.face_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
