class_name ChameleonBot
extends BotBrain
## Mecha Chameleon bot.
## Hider: scouts a spot, poses, eyedrops the backdrop and paints itself block by block
## (skill = block size, colour error, coverage), freezes, fidgets, sometimes panics or taunts.
## Seeker: sweeps rooms looking along walls; perceives hiders through colour mismatch vs. the
## real backdrop behind them, motion, distance and focus; double-takes, inspects, bonks,
## sometimes bonks nothing; follows pings and taunts.

var cm: ChameleonMatch
var state := "idle"
var state_t := 0.0
var spot: Dictionary = {}
var spot_i := -1
var _paint_queue: Array = []
var _paint_err := Color(0, 0, 0)
var _paint_block := 8
var _paint_cov := 1.0
var _paint_rate := 40
var chosen_pose := 0

# seeker memory
var suspicion := {}
var focus: Actor = null
var checked := {} # spot index -> time
var visited_rooms := {}
var clue: Variant = null
var clue_until := 0.0
var _gaze_t := 0.0
var _false_bonk_t := 0.0
var _no_find_t := 0.0
var _search_goal_t := 0.0
var _color_cache := {}


func init(a: Actor, m: Node) -> void:
	super.init(a, m)
	cm = m
	think_rate = randf_range(0.1, 0.15)


# ================================================================== static paint helpers
## Nearest backdrop surface around an actor (wall/prop; floor for flat pose).
static func backdrop_for(a: Actor, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var best := {}
	var bd := 1.4
	if a.rig.pose == RobotRig.Pose.FLAT:
		var rq := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 0.6, 0), a.global_position + Vector3(0, -0.6, 0), 1 | 16)
		var h := space.intersect_ray(rq)
		if not h.is_empty():
			return {"surf": h.collider.get_meta("surf", ""), "color": SurfaceLib.hit_color(h), "point": h.position, "normal": h.normal}
	for i in 12:
		var ang := TAU * i / 12.0
		var d := Vector3(sin(ang), 0, cos(ang))
		for y in [0.6, 1.2]:
			var o: Vector3 = a.global_position + Vector3(0, y, 0)
			var rq := PhysicsRayQueryParameters3D.create(o, o + d * bd, 1 | 16)
			var h := space.intersect_ray(rq)
			if h.is_empty() or absf(h.normal.y) > 0.6:
				continue
			var dist: float = o.distance_to(h.position)
			if dist < bd:
				bd = dist
				best = {"surf": h.collider.get_meta("surf", ""), "color": SurfaceLib.hit_color(h), "point": h.position, "normal": h.normal}
	return best


static func block_color(rig: RobotRig, sp: Dictionary, px: int, py: int) -> Color:
	var region := "core"
	if px >= 448: region = "leg_r"
	elif px >= 384: region = "leg_l"
	elif px >= 320: region = "arm_r"
	elif px >= 256: region = "arm_l"
	var rest := rig.atlas_to_rest(region, px, py)
	var part := rig.part_for_rest(region, rest.y)
	var w := rig.rest_to_world(rest, part)
	var surf: String = sp.get("surf", "")
	var n: Vector3 = sp.normal
	# look straight back from in front of this body point: catches multi-coloured props,
	# edges, door frames and whatever else really sits behind the robot
	var space := rig.get_world_3d().direct_space_state
	var from := w + n * 0.6
	var rq := PhysicsRayQueryParameters3D.create(from, from - n * 2.4, 1 | 16)
	var hit := space.intersect_ray(rq)
	if not hit.is_empty():
		return SurfaceLib.hit_color(hit)
	if surf == "":
		return sp.color
	var q: Vector3 = w - n * (w - (sp.point as Vector3)).dot(n)
	return SurfaceLib.color_at(surf, q, n)


## Paint the whole atlas at once by projecting the backdrop (used by the player's Camo Fill).
static func project_paint(rig: RobotRig, sp: Dictionary, block: int, err: float, coverage: float, _seed: int) -> void:
	var off := Color(randf_range(-err, err), randf_range(-err, err), randf_range(-err, err))
	var y := 0
	while y < RobotRig.ATLAS_H:
		var x := 0
		while x < RobotRig.ATLAS_W:
			if randf() <= coverage:
				var c := block_color(rig, sp, x + block / 2, y + block / 2)
				rig.fill_block(x, y, block, _jitter(c + off, err * 0.5))
			x += block
		y += block


static func _jitter(c: Color, e: float) -> Color:
	var j := randf_range(-e, e)
	return Color(clampf(c.r + j + randf_range(-e, e) * 0.3, 0, 1), clampf(c.g + j, 0, 1), clampf(c.b + j + randf_range(-e, e) * 0.3, 0, 1))


# ================================================================== events
func on_round_start() -> void:
	stop()
	state = "wait" if actor.role == "seeker" else "choose"
	state_t = 0.0
	spot = {}
	spot_i = -1
	_paint_queue.clear()
	suspicion.clear()
	focus = null
	checked.clear()
	visited_rooms.clear()
	clue = null
	look_actor = null
	look_point = null
	actor.rig.pose = RobotRig.Pose.STAND
	if actor.role == "seeker":
		if randf() < chatty * 0.7:
			say(["ready or not", "counting...", "im seeker", "u guys better hide well", "1 2 3 4 5...", "here i come soon"].pick_random(), randf_range(1, 6))
	elif randf() < chatty * 0.5:
		say(["where do i hide", "dont look at me", "i know the best spot", "im gonna be a lamp", "this map is so good for hiding", "brb painting"].pick_random(), randf_range(2, 10))


func on_hunt_start() -> void:
	if actor.role == "seeker":
		state = "search"
		state_t = 0.0
		if randf() < chatty * 0.5:
			say(["here i come", "ready or not here i come", "time to find u", "hmm"].pick_random(), randf_range(0.5, 3))
	elif state != "hidden" and state != "paint":
		# didn't finish in time: hide wherever
		if spot.is_empty():
			_choose_spot(true)


func on_found(by: Actor) -> void:
	stop()
	var lines := ["noooo", "how", "how did u see me", "gg", "my paint was perfect", "bruh", "was it the shoes", "NOOO", "lol", "i moved didnt i"]
	if by == cm.player:
		lines += ["nice eyes", "u cheater lol", "how did u find me"]
	var msg := humanize(lines.pick_random())
	if randf() < 0.4 + chatty * 0.5:
		cm.after(randf_range(0.6, 2.0), func(): cm.chat(actor, msg))


func on_i_found(h: Actor) -> void:
	focus = null
	suspicion.erase(h)
	_no_find_t = 0.0
	if randf() < chatty * 0.6:
		say(["found u", "gotcha", "found %s" % h.display_name.to_lower(), "i see u", "EZ", "lol found"].pick_random(), 0.3)


func on_become_seeker() -> void:
	state = "search"
	_paint_queue.clear()
	actor.rig.pose = RobotRig.Pose.STAND
	stop()
	if randf() < chatty:
		say(["time for revenge", "im seeker now", "im coming for u", "lets find them"].pick_random(), 1.0)


func on_ping(pos: Vector3, mine: bool) -> void:
	if not mine and randf() > 0.5:
		return
	var err := lerpf(4.0, 1.5, skill)
	clue = pos + Vector3(randf_range(-err, err), 0, randf_range(-err, err))
	clue_until = now + 14.0


func on_taunt(pos: Vector3) -> void:
	if actor.role != "seeker":
		return
	if pos.distance_to(actor.global_position) > 30.0:
		return
	var err := lerpf(6.0, 2.5, skill)
	react(func():
		clue = pos + Vector3(randf_range(-err, err), 0, randf_range(-err, err))
		clue_until = now + 12.0)
	if randf() < chatty * 0.3:
		say(["i heard that", "lol u taunted", "im coming", "where was that"].pick_random(), 0.6)


func on_round_end(winner: String) -> void:
	stop()
	_paint_queue.clear()
	actor.rig.hold("hammer" if actor.role == "seeker" else "")
	var mine := (winner == "seekers") == (actor.role == "seeker")
	if randf() < 0.3 + chatty * 0.5:
		say((["gg", "ez", "lets go", "gg wp", "yesss"] if mine else ["gg", "nooo", "gg next round", "rip"]).pick_random(), randf_range(0.3, 2.5))


# ================================================================== think
func think(dt: float) -> void:
	state_t += dt
	if cm.phase == "intermission":
		return
	if actor.role == "seeker":
		_think_seeker(dt)
	elif actor.role == "hider":
		_think_hider(dt)


# ---------------------------------------------------------------- hider
func _think_hider(dt: float) -> void:
	match state:
		"choose":
			if state_t > randf_range(0.3, 2.5) or cm.phase == "hunt":
				_choose_spot(false)
		"travel":
			if not has_goal:
				_arrive_spot()
			elif state_t > 30.0:
				_choose_spot(true)
		"pose":
			if state_t > 0.9:
				_start_painting()
		"paint":
			_paint_step()
			if randf() < 0.05:
				actor.rig.play_action("spray")
			if _paint_queue.is_empty():
				actor.rig.hold("")
				state = "hidden"
				state_t = 0.0
				if randf() < chatty * 0.25 and cm.phase == "prep":
					say(["done", "ok im hidden", "perfect", "they will never find me", "im literally invisible"].pick_random(), 0.5)
		"hidden":
			_hidden_behaviour(dt)
		"flee":
			if not has_goal:
				actor.want_sprint = false
				_choose_spot(true)


func _choose_spot(urgent: bool) -> void:
	var spots: Array = cm.map.hide_spots
	if spots.is_empty():
		state = "hidden"
		return
	var best := -1
	var bs := -INF
	var me := actor.global_position
	var time_avail: float = cm.time_left if cm.phase == "prep" else 8.0
	for i in spots.size():
		if cm.claimed_spots.has(i):
			continue
		var s: Dictionary = spots[i]
		var dist := me.distance_to(s.pos)
		if dist > time_avail * 4.0 * 0.6 and not urgent:
			continue
		if urgent and dist > 14.0:
			continue
		var sc := randf() * lerpf(1.6, 0.6, skill)
		sc += (0.6 if s.busy < 0.1 else (0.25 if s.busy < 0.25 else 0.0)) * skill
		sc += clampf(s.pos.distance_to(cm.map.seeker_spawn) / 25.0, 0.0, 1.0) * 0.5
		if not s.tall and s.kind != "floor":
			sc -= 0.35 * skill
		if s.kind == "prop":
			sc += 0.25
		if s.kind == "floor":
			sc += 0.15 if fidget > 0.6 else -0.2
		# avoid crowding other hiders
		for j in cm.claimed_spots:
			if (spots[j].pos as Vector3).distance_to(s.pos) < 3.0:
				sc -= 0.5
		sc -= dist / 60.0
		if sc > bs:
			bs = sc
			best = i
	if best < 0:
		state = "hidden"
		return
	if spot_i >= 0:
		cm.claimed_spots.erase(spot_i)
	spot_i = best
	cm.claimed_spots[best] = actor
	spot = spots[best]
	go_to(spot.pos, urgent or randf() < 0.5)
	arrive_dist = 0.25
	state = "travel"
	state_t = 0.0
	actor.rig.pose = RobotRig.Pose.STAND


func _arrive_spot() -> void:
	actor.move_dir = Vector3.ZERO
	var n: Vector3 = spot.normal
	if spot.kind == "floor":
		chosen_pose = RobotRig.Pose.FLAT
		actor.face_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	else:
		actor.face_dir = Vector3(n.x, 0, n.z)
		if not spot.tall:
			chosen_pose = [RobotRig.Pose.BALL, RobotRig.Pose.CROUCH, RobotRig.Pose.SIT].pick_random()
		else:
			var opts := [RobotRig.Pose.STAND, RobotRig.Pose.SPREAD, RobotRig.Pose.LEAN, RobotRig.Pose.CROUCH, RobotRig.Pose.STATUE]
			if skill > 0.6:
				opts = [RobotRig.Pose.SPREAD, RobotRig.Pose.STAND, RobotRig.Pose.CROUCH, RobotRig.Pose.BALL]
			chosen_pose = opts.pick_random()
	actor.rig.pose = chosen_pose
	state = "pose"
	state_t = 0.0


func _start_painting() -> void:
	actor.face_dir = null
	var sp := backdrop_for(actor, actor.get_world_3d().direct_space_state)
	if sp.is_empty():
		sp = {"surf": spot.get("surf", ""), "color": spot.color, "point": spot.back_point, "normal": spot.back_normal}
	spot["paint"] = sp
	_paint_block = 8 if skill > 0.7 else (16 if skill > 0.35 else 32)
	var e := lerpf(0.14, 0.02, skill)
	_paint_err = Color(randf_range(-e, e), randf_range(-e, e), randf_range(-e, e))
	_paint_cov = clampf(lerpf(0.82, 1.0, skill) + randf_range(-0.05, 0.05), 0.7, 1.0)
	_paint_queue.clear()
	var y := 0
	while y < RobotRig.ATLAS_H:
		var x := 0
		while x < RobotRig.ATLAS_W:
			_paint_queue.append(Vector2i(x, y))
			x += _paint_block
		y += _paint_block
	_paint_queue.shuffle()
	var total_time := lerpf(16.0, 7.0, skill) * randf_range(0.8, 1.2)
	if cm.phase == "hunt" or cm.time_left < total_time:
		total_time = maxf(2.0, minf(total_time, cm.time_left - 2.0)) if cm.phase == "prep" else 2.5
	_paint_rate = maxi(1, int(ceil(_paint_queue.size() / (total_time / think_rate))))
	actor.rig.hold("spray")
	state = "paint"
	state_t = 0.0


func _paint_step() -> void:
	var sp: Dictionary = spot.get("paint", {})
	if sp.is_empty():
		_paint_queue.clear()
		return
	var e := lerpf(0.06, 0.012, skill)
	for i in _paint_rate:
		if _paint_queue.is_empty():
			return
		var b: Vector2i = _paint_queue.pop_back()
		if randf() > _paint_cov:
			continue
		var c := block_color(actor.rig, sp, b.x + _paint_block / 2, b.y + _paint_block / 2)
		actor.rig.fill_block(b.x, b.y, _paint_block, _jitter(c + _paint_err, e))


func _hidden_behaviour(_dt: float) -> void:
	actor.move_dir = Vector3.ZERO
	if cm.phase != "hunt":
		return
	var near_seeker: Actor = null
	var nd := 99.0
	for s in cm.actors:
		if s.role == "seeker" and s.alive:
			var d := s.global_position.distance_to(actor.global_position)
			if d < nd:
				nd = d
				near_seeker = s
	if near_seeker == null:
		return
	var watched: bool = near_seeker.brain != null and near_seeker.brain.get("focus") == actor
	if near_seeker == cm.player and nd < 4.0:
		var to := actor.center_pos() - cm.cam.cam.global_position
		watched = cm.cam.look_dir().angle_to(to) < 0.25
	# panic run
	if watched and nd < 3.5 and bravery < 0.35 and randf() < 0.25:
		state = "flee"
		cm.claimed_spots.erase(spot_i)
		actor.rig.pose = RobotRig.Pose.STAND
		var away := actor.global_position + (actor.global_position - near_seeker.global_position).normalized() * 10.0
		go_to(cm.map.nav_point(away), true)
		arrive_dist = 1.0
		if randf() < 0.5:
			say(["AAAA", "nope", "RUN", "bye"].pick_random(), 0.0, true)
		return
	# fidgets when nobody is close
	if nd > 9.0 and randf() < 0.03 * fidget * (1.2 - skill):
		look_point = actor.eye_pos() + Vector3(randf_range(-3, 3), randf_range(-1, 1), randf_range(-3, 3))
		later(randf_range(0.6, 1.6), func(): look_point = null)
	# taunts
	if nd > 15.0 and bravery > 0.5 and randf() < 0.004 * (0.5 + bravery):
		cm.try_taunt(actor)


# ---------------------------------------------------------------- seeker
func _think_seeker(dt: float) -> void:
	if state == "wait" or cm.phase != "hunt":
		stop()
		return
	_no_find_t += dt
	_perceive(dt)
	if focus and is_instance_valid(focus):
		_inspect(dt)
		return
	focus = null
	look_actor = null
	# pulse when stuck
	if actor.data.get("pulse_cd", 1.0) <= 0.0 and (_no_find_t > 18.0 or randf() < 0.02):
		cm.try_pulse(actor)
		_no_find_t = 8.0
	# follow clues
	if clue != null and now < clue_until:
		var c: Vector3 = clue
		if actor.global_position.distance_to(c) > 2.5:
			if not has_goal or goal.distance_to(c) > 2.0:
				go_to(cm.map.nav_point(c), true)
				arrive_dist = 1.5
		else:
			clue = cm.map.nav_point(c + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
		_gaze_at_spots(dt, 8.0)
		return
	clue = null
	# sweep rooms
	_search_goal_t -= dt
	if not has_goal or _search_goal_t <= 0.0:
		_next_search_goal()
	_gaze_at_spots(dt, 12.0)
	# human mistakes: bonk a suspicious-looking empty spot
	_false_bonk_t -= dt
	if _false_bonk_t <= 0.0:
		_false_bonk_t = randf_range(6.0, 14.0)
		if randf() < (1.0 - skill) * 0.35:
			var sp := _nearest_unchecked_spot(4.0)
			if sp >= 0:
				var p: Vector3 = cm.map.hide_spots[sp].pos
				actor.face_dir = p - actor.global_position
				later(0.4, func(): cm.try_bonk(actor, p - actor.global_position))
				if randf() < 0.3:
					say(["hmm", "thought that was u", "huh", "nvm"].pick_random(), 1.0)


func _next_search_goal() -> void:
	_search_goal_t = randf_range(6.0, 12.0)
	var rooms: Array = cm.map.rooms
	# least recently visited room, biased to nearby
	var best := -1
	var bs := -INF
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		var c := Vector3(r.rect.get_center().x, 0, r.rect.get_center().y)
		var last: float = visited_rooms.get(i, -100.0)
		var sc := (now - last) * 0.05 - actor.global_position.distance_to(c) / 15.0 + randf() * 0.8
		if sc > bs:
			bs = sc
			best = i
	var target := Vector3.ZERO
	if best >= 0 and randf() < 0.8:
		visited_rooms[best] = now
		target = cm.map.random_point_in_room(best)
	else:
		target = cm.map.random_nav_point()
	go_to(target, randf() < 0.3)
	arrive_dist = 1.0


func _nearest_unchecked_spot(max_d: float) -> int:
	var spots: Array = cm.map.hide_spots
	var best := -1
	var bd := max_d
	for i in spots.size():
		if checked.has(i) and now - checked[i] < 30.0:
			continue
		var d := actor.global_position.distance_to(spots[i].pos)
		if d < bd:
			bd = d
			best = i
	return best


func _gaze_at_spots(dt: float, radius: float) -> void:
	_gaze_t -= dt
	if _gaze_t > 0.0:
		return
	_gaze_t = randf_range(0.35, 1.1)
	var spots: Array = cm.map.hide_spots
	var fwd := actor.forward()
	var cand := []
	for i in spots.size():
		var p: Vector3 = spots[i].pos
		var to := p - actor.global_position
		var d := to.length()
		if d > radius or d < 1.0:
			continue
		if fwd.angle_to(Vector3(to.x, 0, to.z)) > 1.6:
			continue
		var w := 1.0 if not checked.has(i) else 0.3
		cand.append([i, w])
	if cand.is_empty() or randf() < 0.15:
		look_point = null
		return
	var pick: Array = cand.pick_random()
	var sp: Dictionary = spots[pick[0]]
	look_point = (sp.pos as Vector3) + Vector3(0, randf_range(0.4, 1.4), 0)
	checked[pick[0]] = now


## Colour mismatch of hider h as seen from this seeker's eye, plus backdrop distance.
func _mismatch(h: Actor, eye: Vector3) -> Vector2:
	var space := actor.get_world_3d().direct_space_state
	var center := h.center_pos()
	var dir := (center - eye).normalized()
	var rq := PhysicsRayQueryParameters3D.create(eye, center + dir * 25.0, 1 | 16)
	var hit := space.intersect_ray(rq)
	if hit.is_empty():
		return Vector2(0.5, 10.0)
	var back := SurfaceLib.hit_color(hit)
	# include a second, lower sample (floor/wall below) for a fairer backdrop estimate
	var low := h.global_position + Vector3(0, 0.35, 0)
	var rq2 := PhysicsRayQueryParameters3D.create(eye, low + (low - eye).normalized() * 25.0, 1 | 16)
	var hit2 := space.intersect_ray(rq2)
	if not hit2.is_empty():
		back = back.lerp(SurfaceLib.hit_color(hit2), 0.3)
	var bucket := int(round(atan2(eye.x - center.x, eye.z - center.z) / (TAU / 16.0)))
	var key := str(h.get_instance_id()) + ":" + str(bucket)
	var vis: Color
	if _color_cache.has(key) and not h.rig.cells_dirty and _color_cache[key][1] == h.rig.cells_version:
		vis = _color_cache[key][0]
	else:
		vis = h.rig.visible_color(eye)
		_color_cache[key] = [vis, h.rig.cells_version]
	var back_dist: float = (hit.position as Vector3).distance_to(center)
	return Vector2(SurfaceLib.color_dist(vis, back), back_dist)


func _perceive(dt: float) -> void:
	var eye := actor.eye_pos()
	var vd := view_dir()
	var skill_f := lerpf(0.6, 1.35, skill)
	for h in cm.actors:
		if not cm.is_hider(h):
			continue
		var to := h.center_pos() - eye
		var d := to.length()
		var s: float = suspicion.get(h, 0.0)
		var ang := vd.angle_to(to)
		var visible := d < 24.0 and (ang < deg_to_rad(52) or d < 2.0)
		if visible:
			visible = line_clear(eye, h.center_pos()) or line_clear(eye, h.eye_pos())
		if not visible:
			suspicion[h] = maxf(0.0, s - dt * 0.12)
			continue
		var mm := _mismatch(h, eye)
		var mis: float = mm.x
		var tol := 0.055
		var rate := maxf(0.0, mis - tol) * 3.2
		if mm.y > 2.2 and h.rig.pose != RobotRig.Pose.FLAT:
			rate += 0.22 # silhouette stands out against a distant background
		var spd := h.hspeed()
		if spd > 0.3:
			rate += 1.6 + spd * 0.3
		elif Time.get_ticks_msec() / 1000.0 - h.last_moved_time < 1.5:
			rate += 0.45
		if h.rig.action != "":
			rate += 0.8 # taunting / spraying
		match h.rig.pose:
			RobotRig.Pose.BALL, RobotRig.Pose.FLAT:
				rate *= 0.7
			RobotRig.Pose.STATUE:
				rate *= 1.1
		var dist_f := clampf(1.45 - d / 13.0, 0.1, 1.25)
		var ang_f := clampf(1.0 - ang / deg_to_rad(60), 0.25, 1.0)
		var focus_f := 1.8 if focus == h else (1.4 if clue != null else 1.0)
		suspicion[h] = maxf(0.0, s + (rate * dist_f * ang_f * focus_f * skill_f - 0.06) * dt)
		if focus == null and suspicion[h] > 0.38:
			react(func(): _start_focus(h), 0.0)


func _start_focus(h: Actor) -> void:
	if not cm.is_hider(h) or focus != null:
		return
	focus = h
	state_t = 0.0
	stop()
	look_point = h.center_pos()
	if randf() < chatty * 0.25:
		say(["hmm", "wait", "is that someone", "sus", "?"].pick_random(), 0.2)


func _inspect(_dt: float) -> void:
	var h := focus
	if not cm.is_hider(h):
		focus = null
		return
	var s: float = suspicion.get(h, 0.0)
	look_point = h.center_pos() + Vector3(0, randf_range(-0.2, 0.3), 0)
	var d := actor.global_position.distance_to(h.global_position)
	if s < 0.15 or state_t > 14.0:
		# false alarm
		focus = null
		suspicion[h] = 0.0
		look_point = null
		return
	if s > 1.0 or (s > 0.7 and d < 2.0):
		if d < 1.9:
			stop()
			actor.face_dir = h.global_position - actor.global_position
			if actor.data.get("bonk_cd", 1.0) <= 0.0:
				cm.try_bonk(actor, h.global_position - actor.global_position)
		else:
			go_to(cm.map.nav_point(h.global_position), s > 1.4)
			arrive_dist = 1.3
	else:
		# approach slowly, strafing a bit for parallax
		if d > 3.0:
			if not has_goal or state_t > 2.0:
				var side := actor.global_basis.x * randf_range(-1.5, 1.5)
				go_to(cm.map.nav_point(h.global_position + side), false)
				arrive_dist = 2.5
		else:
			stop()
