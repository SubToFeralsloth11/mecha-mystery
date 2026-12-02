class_name ChameleonMatch
extends MatchBase
## Mecha Chameleon: hiders paint their white robot bodies to blend in; seekers bonk them.
## Rounds rotate seekers. Optional infection: found hiders join the seekers.

const PREP_TIME := 50.0
const HUNT_TIME := 150.0
const BONK_RANGE := 2.2
const PULSE_CD := 30.0
const PULSE_RADIUS := 14.0
const TAUNT_CD := 12.0
const SEEKER_COLOR := Color(0.95, 0.38, 0.18)

var round_i := 0
var rounds := 3
var seekers: Array[Actor] = []
var hiders: Array[Actor] = []
var scores := {} # Actor -> int
var round_found := []
var _seeker_queue: Array = []
var infection := false
var intermission_t := 0.0
var claimed_spots := {}

# player paint state
var paint_on := false
var tool := "brush"
var brush_size := 0.07
var cur_color := Color(0.9, 0.9, 0.9)
var shade := 0.0
var palette: Array[Color] = []
var gloss := 0.45
var camo_uses := 1
var _painting := false
var _pick_mode := false
var _last_dab := Vector3.INF
var _spray_t := 0.0
var _player_bonk_cd := 0.0


func mode_name() -> String:
	return "chameleon"


func make_brain(_a: Actor) -> BotBrain:
	return ChameleonBot.new()


func setup_mode() -> void:
	infection = config.get("infection", false)
	rounds = int(config.get("rounds", 3))
	for a in actors:
		scores[a] = 0
	_seeker_queue = actors.duplicate()
	_seeker_queue.shuffle()
	attach_brains()
	_start_round()


func is_visible_actor(o: Actor) -> bool:
	return o.role == "seeker"


func is_hider(a: Actor) -> bool:
	return a.role == "hider" and a.alive


func hiders_left() -> int:
	var n := 0
	for a in actors:
		if is_hider(a):
			n += 1
	return n


# ================================================================== rounds
func _start_round() -> void:
	round_i += 1
	claimed_spots.clear()
	round_found.clear()
	var n_seek := 1 if actors.size() <= 6 else 2
	var want: String = config.get("player_role", "random")
	seekers.clear()
	hiders.clear()
	var order := _seeker_queue.duplicate()
	if not headless_sim and want == "seeker":
		order.erase(player)
		order.push_front(player)
	elif not headless_sim and want == "hider":
		order.erase(player)
		order.append(player)
	for i in actors.size():
		var a: Actor = order[i]
		if i < n_seek:
			seekers.append(a)
		else:
			hiders.append(a)
	# rotate queue for next round
	for i in n_seek:
		_seeker_queue.append(_seeker_queue.pop_front())
	var spawns := map.spawn_points.duplicate()
	spawns.shuffle()
	var si := 0
	for a in actors:
		_reset_actor(a)
		if a in seekers:
			a.role = "seeker"
			a.rig.set_scheme(SEEKER_COLOR)
			a.rig.hold("hammer")
			a.global_position = map.seeker_spawn + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
			a.frozen = true
			a.nametag.visible = a != player
			a.nametag.modulate = Color(1, 0.55, 0.4)
		else:
			a.role = "hider"
			a.rig.fill_all(Color(0.94, 0.94, 0.94))
			a.rig.hold("")
			a.global_position = spawns[si % spawns.size()]
			si += 1
			a.frozen = false
			a.nametag.visible = false
		a.data = {"pulse_cd": 8.0, "taunt_cd": 0.0, "bonk_cd": 0.0, "found_time": -1.0, "taunts": 0, "finds": 0}
		if a.brain:
			a.brain.on_round_start()
	camo_uses = 1
	palette.clear()
	cur_color = Color(0.9, 0.9, 0.9)
	phase = "prep"
	time_left = float(config.get("prep_time", PREP_TIME))
	if not headless_sim:
		cam.set_target(player)
		spectating = null
		hud.show_role(player.role, round_i, rounds)
		Sfx.play("role_reveal", -4.0)
		Sfx.music("music_chameleon")
		if pc:
			pc.enabled = true
			pc.capture_mouse(true)
		_set_paint_mode(false)
	system("Round %d/%d - Seekers: %s" % [round_i, rounds, ", ".join(seekers.map(func(s): return s.display_name))], Color(1, 0.7, 0.4))


func _reset_actor(a: Actor) -> void:
	a.alive = true
	a.visible = true
	a.collision_layer = 2
	a.velocity = Vector3.ZERO
	a.rig.pose = RobotRig.Pose.STAND
	a.rig.set_gloss(0.45)
	a.rig.undo_stack.clear()
	a.move_dir = Vector3.ZERO
	a.face_dir = null
	a.want_crouch = false


func process_match(delta: float) -> void:
	match phase:
		"prep":
			time_left -= delta
			if time_left <= 0.0:
				_begin_hunt()
		"hunt":
			time_left -= delta
			if time_left <= 0.0:
				_end_round("hiders")
		"intermission":
			intermission_t -= delta
			if intermission_t <= 0.0:
				if round_i >= rounds:
					_final()
				else:
					_start_round()
			return
		_:
			return
	for a in actors:
		if not a.alive:
			continue
		for k in ["pulse_cd", "taunt_cd", "bonk_cd"]:
			a.data[k] = maxf(0.0, a.data.get(k, 0.0) - delta)
	if not headless_sim:
		_update_player_paint(delta)
		if player.role == "seeker" and player.alive:
			player.face_dir = cam.flat_forward() if player.rig.action == "swing" else null
			player.look_point = cam.cam.global_position + cam.look_dir() * 20.0


func _begin_hunt() -> void:
	phase = "hunt"
	time_left = float(config.get("hunt_time", HUNT_TIME))
	for s in seekers:
		s.frozen = false
	Sfx.play("go", -4.0)
	Sfx.music("music_hunt")
	system("Seekers released! Ready or not...", Color(1, 0.55, 0.4))
	if not headless_sim:
		hud.set_blind(false)
	for a in actors:
		if a.brain:
			a.brain.on_hunt_start()


# ================================================================== actions
func player_action(a: String, pressed: bool) -> void:
	if player == null:
		return
	if not player.alive or phase == "intermission":
		if pressed and a in ["primary", "secondary"]:
			spectate_next(1 if a == "primary" else -1)
		return
	if not pressed:
		if a == "primary":
			_painting = false
		return
	if player.role == "seeker":
		match a:
			"primary":
				if phase == "hunt":
					player.face_dir = cam.flat_forward()
					try_bonk(player, cam.flat_forward())
			"pulse":
				if phase == "hunt":
					try_pulse(player)
			"taunt":
				player.rig.play_action("wave")
		return
	# hider
	match a:
		"paint_mode":
			_set_paint_mode(not paint_on)
		"eyedrop":
			if paint_on:
				_pick_mode = true
				hud.paint_status("Click a surface to pick its colour")
			else:
				_eyedrop_center()
		"pose_next":
			cycle_pose(1)
		"taunt":
			try_taunt(player)
		"undo":
			if player.rig.undo():
				Sfx.play("ui_click", -8.0)
		"primary":
			if paint_on:
				_painting = true
				_last_dab = Vector3.INF
				player.rig.push_undo()


func cycle_pose(d: int) -> void:
	set_player_pose(posmod(player.rig.pose + d, RobotRig.POSE_NAMES.size()))


func set_player_pose(p: int) -> void:
	player.rig.pose = p
	Sfx.play("pose", -6.0)
	hud.set_pose(RobotRig.POSE_NAMES[p])


func try_bonk(a: Actor, dir: Vector3) -> void:
	if a.data.get("bonk_cd", 0.0) > 0.0 or phase != "hunt":
		return
	a.data.bonk_cd = 0.85
	a.rig.play_action("swing")
	Sfx.play3d("hammer_swing", a.center_pos(), -3.0)
	dir.y = 0
	dir = dir.normalized()
	var hit_pos := a.global_position + Vector3(0, 0.9, 0) + dir * 1.4
	after(0.16, func():
		if not a.alive or phase != "hunt":
			return
		var best: Actor = null
		var bd := BONK_RANGE
		for h in actors:
			if not is_hider(h):
				continue
			var to := h.global_position - a.global_position
			to.y = 0
			var d := to.length()
			if d < bd and (d < 0.8 or rad_to_deg(dir.angle_to(to)) < 60.0) and absf(h.global_position.y - a.global_position.y) < 1.8:
				bd = d
				best = h
		if best:
			_found(best, a)
		else:
			Sfx.play3d("hammer_hit", hit_pos, -6.0)
			fx.sparks(hit_pos, 6)
		if a == player:
			cam.shake = 0.25)


func _found(h: Actor, by: Actor) -> void:
	if h.role != "hider":
		return
	var t := float(config.get("hunt_time", HUNT_TIME)) - time_left
	h.data.found_time = t
	h.role = "found"
	h.frozen = true
	if headless_sim:
		var mm := Vector2.ZERO
		if by.brain:
			mm = by.brain._mismatch(h, by.eye_pos())
		print("    found %s by %s at %.0fs pose=%s mismatch=%.3f backdist=%.1f" % [h.display_name, by.display_name, t, RobotRig.POSE_NAMES[h.rig.pose], mm.x, mm.y])
	Sfx.play3d("found", h.center_pos(), 2.0)
	fx.confetti(h.center_pos())
	h.rig.flash(Color(1, 0.3, 0.3), 1.0)
	scores[by] = scores.get(by, 0) + 60
	by.data.finds = by.data.get("finds", 0) + 1
	scores[h] = scores.get(h, 0) + int(t * 0.5)
	round_found.append(h)
	hud.add_kill(by.display_name, h.display_name, "found", SEEKER_COLOR, Color(0.9, 0.9, 0.9))
	if h.brain:
		h.brain.on_found(by)
	if by.brain:
		by.brain.on_i_found(h)
	if h == player and not headless_sim:
		_set_paint_mode(false)
		hud.flash_text("FOUND!", Color(1, 0.5, 0.4))
	if by == player and not headless_sim:
		hud.flash_text("FOUND %s!" % h.display_name.to_upper(), Color(1, 0.8, 0.3))
		Game.stats.ch_found += 1
	if infection:
		h.role = "seeker"
		seekers.append(h)
		hiders.erase(h)
		h.rig.set_scheme(SEEKER_COLOR)
		h.rig.hold("hammer")
		h.rig.pose = RobotRig.Pose.STAND
		h.nametag.visible = h != player
		h.nametag.modulate = Color(1, 0.55, 0.4)
		h.data.bonk_cd = 2.0
		if h.brain:
			h.brain.on_become_seeker()
	else:
		after(1.0, func(): _eliminate(h))
	if hiders_left() == 0:
		_end_round("seekers")


func _eliminate(h: Actor) -> void:
	if h.role != "found" or phase == "intermission":
		return
	h.alive = false
	h.visible = false
	h.collision_layer = 0
	h.role = "found"
	if h == player and not headless_sim:
		after(0.6, func(): spectate_next())


func try_pulse(a: Actor) -> void:
	if a.data.get("pulse_cd", 0.0) > 0.0:
		return
	a.data.pulse_cd = PULSE_CD
	Sfx.play3d("pulse", a.center_pos(), 0.0, 0.0)
	fx.ring(a.global_position + Vector3(0, 0.3, 0), Color(0.3, 0.9, 1.0), PULSE_RADIUS)
	for h in actors:
		if not is_hider(h):
			continue
		if h.global_position.distance_to(a.global_position) <= PULSE_RADIUS:
			var hp := h.center_pos()
			after(0.5 + randf() * 0.6, func():
				Sfx.play3d("ping", hp, 0.0, 0.0)
				fx.ring(hp, Color(1.0, 0.85, 0.3), 1.4, 0.5))
			for s in actors:
				if s.role == "seeker" and s.brain:
					s.brain.on_ping(hp, s == a)
	if a == player:
		hud.flash_small("PULSE!")


func try_taunt(a: Actor) -> void:
	if a.data.get("taunt_cd", 0.0) > 0.0 or phase != "hunt":
		return
	a.data.taunt_cd = TAUNT_CD
	a.data.taunts = a.data.get("taunts", 0) + 1
	scores[a] = scores.get(a, 0) + 15
	Sfx.play3d("taunt", a.center_pos(), 2.0, 0.15)
	for s in actors:
		if s.role == "seeker" and s.brain:
			s.brain.on_taunt(a.center_pos())
	if a == player:
		hud.flash_small("+15 TAUNT")


# ================================================================== round end
func _end_round(winner: String) -> void:
	if phase == "intermission":
		return
	phase = "intermission"
	intermission_t = 7.0 if not headless_sim else 0.3
	for h in actors:
		if is_hider(h):
			scores[h] = scores.get(h, 0) + 100
			if h == player:
				Game.stats.ch_survived += 1
	if winner == "seekers":
		for s in seekers:
			scores[s] = scores.get(s, 0) + 40
	var text := "Seekers found everyone!" if winner == "seekers" else "%d hider(s) survived!" % hiders_left()
	Sfx.play("win" if (winner == "seekers") == (player.role == "seeker") else "lose", -4.0)
	for a in actors:
		if a.brain:
			a.brain.on_round_end(winner)
	if not headless_sim:
		_set_paint_mode(false)
		hud.set_blind(false)
		hud.show_round_end(text, _rows())
		Sfx.music("")


func _rows() -> Array:
	var rows := []
	for a in actors:
		rows.append({"name": a.display_name, "score": scores.get(a, 0), "role": a.role, "color": a.body_color, "you": a == player})
	rows.sort_custom(func(x, y): return x.score > y.score)
	return rows


func _final() -> void:
	var rows := _rows()
	var rank := 1
	for r in rows:
		if r.you:
			break
		rank += 1
	var my: int = scores.get(player, 0)
	var coins_earned := int(my / 6) + (30 if rank == 1 else 10)
	var xp := 50 + int(my / 4)
	if not headless_sim:
		Game.add_coins(coins_earned)
		Game.add_xp(xp)
		Game.stats.ch_games += 1
		Game.save_game()
	var summary := {"mode": "chameleon", "won": rank == 1, "text": "%s wins with %d points!" % [rows[0].name, rows[0].score],
		"coins": coins_earned, "xp": xp, "rows": rows, "rank": rank}
	finish(summary)


# ================================================================== player painting
func _set_paint_mode(on: bool) -> void:
	if headless_sim:
		return
	if on and (player.role != "hider" or not player.alive):
		return
	paint_on = on
	pc.paint_mode = on
	cam.paint_mode = on
	player.frozen = on
	player.rig.enable_paint_colliders(on)
	player.rig.hold("spray" if on else "")
	pc.capture_mouse(not on)
	_pick_mode = false
	hud.show_paint_panel(on)
	if on:
		cam.yaw = player.rotation.y
		cam.pitch = -0.15
		hud.set_paint_color(_shaded(cur_color))


func _shaded(c: Color) -> Color:
	if shade > 0.0:
		return c.lightened(shade)
	if shade < 0.0:
		return c.darkened(-shade)
	return c


func set_tool(t: String) -> void:
	tool = t
	if t == "fill_all":
		player.rig.push_undo()
		player.rig.fill_all(_shaded(cur_color))
		Sfx.play("spray", -4.0)
		tool = "brush"
		hud.set_tool("brush")
	elif t == "camo":
		camo_fill()
		tool = "brush"
		hud.set_tool("brush")


func set_shade(v: float) -> void:
	shade = v
	hud.set_paint_color(_shaded(cur_color))


func set_gloss(v: float) -> void:
	gloss = v
	player.rig.set_gloss(v)


func set_brush(v: float) -> void:
	brush_size = clampf(v, 0.02, 0.25)


func pick_color(c: Color) -> void:
	cur_color = c
	shade = 0.0
	hud.set_paint_color(c)
	hud.set_shade(0.0)
	Sfx.play("eyedrop", -4.0)
	for p in palette:
		if SurfaceLib.color_dist(p, c) < 0.02:
			return
	palette.push_front(c)
	if palette.size() > 8:
		palette.pop_back()
	hud.set_palette(palette)


func _eyedrop_center() -> void:
	var from := cam.cam.global_position
	var to := from + cam.look_dir() * 40.0
	var rq := PhysicsRayQueryParameters3D.create(from, to, 1 | 16)
	var hit := get_world_3d().direct_space_state.intersect_ray(rq)
	if not hit.is_empty():
		pick_color(SurfaceLib.hit_color(hit))
		fx.paint_mist(hit.position, SurfaceLib.hit_color(hit))


## Smart fill: projects the backdrop behind the robot onto it (one use per round).
func camo_fill() -> void:
	if camo_uses <= 0:
		hud.paint_status("Camo Fill already used this round")
		return
	var spot := ChameleonBot.backdrop_for(player, get_world_3d().direct_space_state)
	if spot.is_empty():
		hud.paint_status("Stand right next to a wall or object first!")
		return
	camo_uses -= 1
	player.rig.push_undo()
	ChameleonBot.project_paint(player.rig, spot, 12, 0.05, 1.0, 0)
	Sfx.play("spray", -2.0)
	hud.paint_status("Camo Fill applied! Touch up the details yourself.")


func _update_player_paint(delta: float) -> void:
	if not paint_on:
		return
	var vp := get_viewport()
	var mp := vp.get_mouse_position()
	var from := cam.cam.project_ray_origin(mp)
	var dir := cam.cam.project_ray_normal(mp)
	var space := get_world_3d().direct_space_state
	var mouse_down: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Game.touch_buttons.get("paint_touch", false)
	if _pick_mode and mouse_down:
		var rq := PhysicsRayQueryParameters3D.create(from, from + dir * 40.0, 1 | 16 | 128)
		var hit := space.intersect_ray(rq)
		if not hit.is_empty():
			pick_color(SurfaceLib.hit_color(hit))
		_pick_mode = false
		_painting = false
		hud.paint_status("")
		return
	if not (_painting or Game.touch_buttons.get("paint_touch", false)) or not mouse_down:
		return
	if hud.mouse_over_panel():
		return
	var rq2 := PhysicsRayQueryParameters3D.create(from, from + dir * 10.0, 128)
	var hit2 := space.intersect_ray(rq2)
	if hit2.is_empty():
		return
	var pname: String = hit2.collider.get_meta("part", "")
	var c := _shaded(cur_color)
	match tool:
		"fill_part":
			player.rig.fill_part(pname, c)
			_painting = false
			Sfx.play("spray", -8.0)
		"brush", "spray":
			if _last_dab != Vector3.INF and _last_dab.distance_to(hit2.position) < brush_size * 0.3:
				return
			_last_dab = hit2.position
			player.rig.paint_dab(hit2.position, pname, c, brush_size, tool)
			_spray_t -= delta
			if _spray_t <= 0.0:
				_spray_t = 0.45
				Sfx.play("spray", -12.0, randf_range(0.9, 1.1))
				player.rig.play_action("spray")
