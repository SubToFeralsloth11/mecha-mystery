class_name MurderBot
extends BotBrain
## Murder Mystery bot. Innocents wander, collect coins, socialise, panic and accuse.
## Sheriffs/heroes weigh evidence and chat accusations before shooting (and sometimes get it wrong).
## Murderers blend in, pick isolated victims, hide the knife and lie in chat.

var mm: MurderMatch
var known_murderer: Actor = null
var suspicion := {}
var state := "wander"
var state_t := 0.0
var target: Actor = null
var last_seen := Vector3.ZERO
var last_seen_t := -99.0
var idle_until := 0.0
var fear := 0.0
var buddy: Actor = null
var seen_corpses := {}
var said_accuse := {}
var aim_t := 0.0
var chat_cd := 0.0
var aggression := 0.2
var _flee_t := 0.0
var _opportunity_t := 2.0
var _last_victim_pos := Vector3.ZERO
var grace := randf_range(12.0, 30.0)


func init(a: Actor, m: Node) -> void:
	super.init(a, m)
	mm = m
	think_rate = randf_range(0.1, 0.16)


func short_name(a: Actor) -> String:
	var n := a.display_name.replace("xX_", "").replace("_Xx", "")
	var r := randf()
	if r < 0.4 and n.length() > 5:
		return n.substr(0, randi_range(3, 5)).to_lower()
	if r < 0.7:
		return n.to_lower()
	return n


# ================================================================== events
func on_round_start() -> void:
	if randf() < chatty * 0.8:
		var lines := ["gl", "good luck", "who is murd", "pls dont kill me", "im innocent", "hi", "lets go", "not me", "who murder??", "i'm scared", "watch out guys"]
		if actor.role == "murderer" and randf() < 0.4:
			lines = ["gl everyone", "im innocent lol", "who's murd??", "not me"]
		if actor.role == "sheriff" and randf() < 0.25:
			lines = ["i got the gun", "sheriff here", "tell me who it is"]
		say(lines.pick_random(), randf_range(0.5, 6.0))
	if social > 0.6:
		buddy = _random_other(false)


func on_murder(killer: Actor, victim: Actor, pos: Vector3) -> void:
	var d := actor.global_position.distance_to(pos)
	if d > 32.0:
		return
	if can_see(killer, 150.0, 32.0) or (d < 7.0 and can_see_point(pos + Vector3(0, 1, 0), 360.0, 8.0)):
		react(func(): _learn_murderer(killer, victim))
	elif d < 14.0:
		fear += 0.5


func _learn_murderer(killer: Actor, victim: Actor = null) -> void:
	if not killer.alive:
		return
	var first := known_murderer != killer
	known_murderer = killer
	suspicion[killer] = 10.0
	last_seen = killer.global_position
	last_seen_t = now
	if actor.role == "murderer":
		return
	fear = 1.0
	if first and not said_accuse.has(killer):
		said_accuse[killer] = true
		var k := short_name(killer)
		var lines := ["%s IS MURDER" % k.to_upper(), "its %s!!" % k, "%s is murd" % k, "MURD IS %s" % k.to_upper(), "%s killed %s" % [k, short_name(victim) if victim else "someone"],
			"sheriff its %s" % k, "RUN %s HAS KNIFE" % k.to_upper(), "%s is the murderer" % k]
		say(lines.pick_random(), 0.0, true)
		later(reaction + 0.8, func(): mm.accusation(actor, killer))
		if randf() < chatty * 0.4:
			say(["HELP", "aaaa", "someone shoot him", "where is sheriff", "omg omg"].pick_random(), 2.0, true)


func on_death_heard(victim: Actor, pos: Vector3) -> void:
	if victim == actor:
		return
	var d := actor.global_position.distance_to(pos)
	if d < 18.0:
		fear = minf(1.0, fear + 0.5)
		react(func():
			look_point = pos + Vector3(0, 1, 0)
			actor.rig.play_action("flinch")
			later(1.5, func(): look_point = null))
		if randf() < chatty * 0.35 and actor.role != "murderer":
			say(["what was that", "someone died", "rip %s" % short_name(victim), "uh oh", "?????", "who died"].pick_random(), 1.0)
	elif randf() < chatty * 0.12:
		say(["rip %s" % short_name(victim), "f", "another one", "rip"].pick_random(), randf_range(1.0, 4.0))


func on_gunshot(shooter: Actor, pos: Vector3) -> void:
	if shooter == actor:
		return
	var d := actor.global_position.distance_to(pos)
	if d < 30.0:
		react(func():
			look_point = pos
			later(1.2, func(): look_point = null))
		fear = minf(1.0, fear + 0.25)


func on_accusation(speaker: Actor, accused: Actor) -> void:
	if not accused.alive:
		return
	if accused == actor:
		if actor.role == "murderer":
			if randf() < 0.75:
				var lines := ["its not me", "wtf no", "lying", "%s is lying" % short_name(speaker), "no im innocent??", "bro what", "it was %s" % short_name(_random_other(true, speaker))]
				say(lines.pick_random(), 0.5)
				if randf() < 0.35:
					var scape := _random_other(true, speaker)
					if scape:
						later(3.0, func(): mm.accusation(actor, scape))
		else:
			say(["its not me!!", "WHAT", "im innocent", "no??", "wtf", "lying!!", "it wasnt me i swear"].pick_random(), 0.3, true)
			suspicion[speaker] = suspicion.get(speaker, 0.0) + 0.6
		return
	if known_murderer == accused:
		if randf() < chatty * 0.4 and chat_cd <= 0.0:
			chat_cd = 6.0
			say(["yes its %s" % short_name(accused), "confirmed", "^^", "i saw it too", "true"].pick_random(), 0.4)
		return
	var trust := 0.55
	trust -= clampf(suspicion.get(speaker, 0.0), 0.0, 0.5)
	if known_murderer == speaker:
		trust = -0.3
	suspicion[accused] = suspicion.get(accused, 0.0) + trust
	if suspicion[accused] > 0.9 and known_murderer == null and actor.role != "murderer":
		known_murderer = accused if suspicion[accused] > 1.3 else null


func on_gun_dropped(_pos: Vector3) -> void:
	if actor.role == "innocent" and bravery > 0.3:
		react(_go_get_gun, 0.4)
	elif actor.role == "murderer" and skill > 0.6 and randf() < 0.5:
		state = "camp_gun"
		state_t = 0.0


func _go_get_gun() -> void:
	state = "get_gun"


func on_gun_picked(a: Actor) -> void:
	if state == "get_gun" and a != actor:
		state = "wander"
	if a == actor:
		state = "patrol"
		say(["i got the gun", "got gun", "im hero now", "i have the gun"].pick_random(), 0.5)


func on_chat(a: Actor, msg: String) -> void:
	if a == actor or not actor.alive:
		return
	var m := msg.to_lower()
	if chat_cd > 0.0:
		return
	var my := actor.display_name.to_lower()
	if m.find(my.substr(0, mini(5, my.length()))) >= 0 and randf() < 0.5:
		chat_cd = 5.0
		say(["what", "?", "me?", "huh", "wat", "why me"].pick_random(), 0.5)
	elif (m.find("who") >= 0 and (m.find("murd") >= 0 or m.find("sheriff") >= 0)) and randf() < chatty * 0.3:
		chat_cd = 6.0
		if known_murderer and actor.role != "murderer":
			say("its %s" % short_name(known_murderer), 0.5)
		else:
			say(["idk", "no idea", "dunno", "not me", "idk yet"].pick_random(), 0.5)
	elif m.begins_with("gg") or m.find("lol") >= 0:
		if randf() < 0.15:
			chat_cd = 6.0
			say(["lol", "xD", "haha", "lmao"].pick_random(), 0.5)


func on_self_died(killer: Actor, cause: String) -> void:
	if randf() < 0.35 + chatty * 0.5:
		var lines := ["bruh", "lag", "how", "rip me", "noooo", "wtf", "i was so close", "gg", ":(", "not fair"]
		if killer and cause == "knife":
			lines += ["it was %s" % short_name(killer), "%s is murd guys" % short_name(killer), "%s killed me" % short_name(killer)]
		if cause == "penalty":
			lines = ["i thought it was him", "oops", "my bad", "misclick", "WHY"]
		if killer and killer.role == "sheriff" and actor.role != "murderer":
			lines = ["why did u shoot me", "IM INNOCENT", "bad sheriff", "wtf sheriff"]
		var msg: String = humanize(lines.pick_random())
		gm.after(randf_range(1.0, 3.0), func(): gm.chat(actor, msg))


func on_round_end(winner: String) -> void:
	var won := (winner == "murderer") == (actor.role == "murderer")
	var lines := ["gg", "gg", "gg wp", "ggs"]
	lines += ["ez", "lets goo", "yesss"] if won else ["nooo", "rigged", "how", "gg i guess", "one more"]
	if randf() < 0.55 + chatty * 0.4:
		say(lines.pick_random(), randf_range(0.2, 2.5))


# ================================================================== thinking
func think(dt: float) -> void:
	state_t += dt
	chat_cd -= dt
	fear = maxf(0.0, fear - dt * 0.05)
	if mm.phase != "play":
		stop()
		return
	_perceive()
	match actor.role:
		"murderer":
			_think_murderer(dt)
		"sheriff", "hero":
			_think_armed(dt)
		_:
			_think_innocent(dt)


func _perceive() -> void:
	for o in mm.actors:
		if o == actor or not o.alive:
			continue
		var d := actor.global_position.distance_to(o.global_position)
		if d > 30.0:
			continue
		if o.role == "murderer" and o.data.get("knife_out", false) and actor.role != "murderer":
			if can_see(o, 120.0, 26.0):
				if known_murderer != o:
					react(func(): _learn_murderer(o))
				last_seen = o.global_position
				last_seen_t = now
		elif o == known_murderer and can_see(o, 140.0, 30.0):
			last_seen = o.global_position
			last_seen_t = now
	# bodies
	for c in mm.corpses:
		var key: int = c.victim.get_instance_id()
		if seen_corpses.has(key):
			continue
		var p: Vector3 = c.pos
		if actor.global_position.distance_to(p) < 16.0 and can_see_point(p + Vector3(0, 0.5, 0), 130.0, 16.0):
			seen_corpses[key] = true
			fear = 1.0
			if actor.role != "murderer":
				# suspect whoever is standing near the body
				for o in mm.actors:
					if o != actor and o.alive and o.global_position.distance_to(p) < 6.0:
						suspicion[o] = suspicion.get(o, 0.0) + 0.35
				if randf() < chatty * 0.6:
					var room := mm.map.room_name_at(p).to_lower()
					say(["body in %s" % room, "someone died in %s" % room, "omg %s is dead" % short_name(c.victim), "DEAD BODY", "i found a body"].pick_random(), 0.3)


func _random_other(alive_only := true, exclude: Actor = null) -> Actor:
	var pool := []
	for o in mm.actors:
		if o != actor and o != exclude and (o.alive or not alive_only):
			pool.append(o)
	return pool.pick_random() if not pool.is_empty() else null


func _nearest_coin(max_d := 16.0) -> Vector3:
	var best := Vector3.INF
	var bd := max_d
	for c in mm.coins:
		if not is_instance_valid(c):
			continue
		var d := actor.global_position.distance_to(c.global_position)
		if d < bd:
			bd = d
			best = c.global_position
	return best


func _wander(coin_bias := 0.6) -> void:
	if has_goal:
		return
	if now < idle_until:
		if randf() < 0.02 * (0.5 + fidget):
			idle_fidget()
		return
	if randf() < 0.3:
		idle_until = now + randf_range(0.5, 3.5) * (1.4 - fear)
		look_point = null
		return
	var c := _nearest_coin()
	if c != Vector3.INF and randf() < coin_bias:
		go_to(c, randf() < 0.25)
		arrive_dist = 0.2
		return
	arrive_dist = 0.8
	if buddy and buddy.alive and randf() < social * 0.7:
		var p := buddy.global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		go_to(mm.map.nav_point(p), false)
		return
	var ri := randi() % mm.map.rooms.size()
	if randf() < 0.2:
		go_to(mm.map.random_nav_point())
	else:
		go_to(mm.map.random_point_in_room(ri))


func _flee_from(threat: Vector3) -> void:
	_flee_t -= think_rate
	if has_goal and _flee_t > 0.0:
		return
	_flee_t = 1.8
	var best := actor.global_position
	var bs := -INF
	for i in 10:
		var p := mm.map.random_nav_point()
		var s := p.distance_to(threat) * 1.2 - p.distance_to(actor.global_position) * 0.4
		# don't run through the threat
		var mid := (p + actor.global_position) * 0.5
		if mid.distance_to(threat) < 4.0:
			s -= 20.0
		if s > bs:
			bs = s
			best = p
	go_to(best, true)
	arrive_dist = 1.0


# ---------------------------------------------------------------- innocent
func _think_innocent(_dt: float) -> void:
	var threat := known_murderer
	if threat and not threat.alive:
		known_murderer = null
		threat = null
	if threat:
		var d := actor.global_position.distance_to(threat.global_position)
		var visible := (now - last_seen_t) < 3.0
		if d < 16.0 and visible:
			state = "flee"
			look_actor = threat if randf() < 0.3 else null
			_flee_from(threat.global_position)
			return
	# avoid suspected people
	for o in suspicion:
		if is_instance_valid(o) and o.alive and suspicion[o] > 0.6 and actor.global_position.distance_to(o.global_position) < 5.0:
			_flee_from(o.global_position)
			return
	if state == "flee" and not has_goal:
		state = "wander"
		look_actor = null
	if state == "get_gun":
		if mm.gun_drop and is_instance_valid(mm.gun_drop):
			var gp := mm.gun_drop.global_position
			if known_murderer and known_murderer.global_position.distance_to(gp) < 6.0 and bravery < 0.8:
				state = "wander"
			elif not has_goal or goal.distance_to(gp) > 1.0:
				go_to(mm.map.nav_point(gp), true)
				arrive_dist = 0.1
			return
		state = "wander"
	_wander(0.65 - fear * 0.3)


# ---------------------------------------------------------------- sheriff / hero
func _pick_target() -> Actor:
	if known_murderer and known_murderer.alive:
		return known_murderer
	var best: Actor = null
	var bs := lerpf(1.6, 1.0, bravery)
	for o in suspicion:
		if is_instance_valid(o) and o.alive and suspicion[o] >= bs:
			bs = suspicion[o]
			best = o
	return best


func _think_armed(dt: float) -> void:
	target = _pick_target()
	if target == null:
		look_actor = null
		aim_t = 0.0
		state = "patrol"
		_wander(0.35)
		# watch people
		if randf() < 0.05:
			look_actor = _random_other()
			later(2.0, func(): look_actor = null)
		return
	var tpos := target.center_pos()
	var d := actor.global_position.distance_to(target.global_position)
	var seen := can_see(target, 160.0, 40.0)
	if seen:
		last_seen = target.global_position
		last_seen_t = now
		look_actor = target
		actor.face_dir = tpos - actor.global_position
		actor.rig.aim = true
		var dir := tpos - actor.eye_pos()
		actor.rig.aim_dir = dir.normalized()
		actor.rig.aim_pitch = asin(clampf(dir.normalized().y, -1, 1))
		if d > lerpf(10.0, 18.0, skill):
			if not has_goal or goal.distance_to(target.global_position) > 3.0:
				go_to(target.global_position, true)
		else:
			stop()
			# strafe a little like a real player
			if randf() < 0.3 * skill:
				actor.move_dir = actor.global_basis.x * (1.0 if randf() < 0.5 else -1.0) * 0.6
		aim_t += dt
		var need := lerpf(1.3, 0.35, skill) + randf_range(0.0, 0.3)
		if aim_t >= need and target.data != null and actor.data.gun_cd <= 0.0:
			aim_t = 0.0
			var lead := target.velocity * (d / 120.0) * skill
			var spread := lerpf(0.1, 0.018, skill) + target.hspeed() * 0.008 + d * 0.0015
			var aim_p := tpos + lead + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * d * spread * 0.6
			mm.try_shoot(actor, aim_p)
	else:
		actor.rig.aim = false
		aim_t = maxf(0.0, aim_t - dt)
		look_actor = null
		if now - last_seen_t < 12.0:
			if not has_goal or goal.distance_to(last_seen) > 2.0:
				go_to(mm.map.nav_point(last_seen), true)
		else:
			_wander(0.2)


# ---------------------------------------------------------------- murderer
func _armed_threats() -> Array:
	var out := []
	for o in mm.actors:
		if o.alive and o != actor and o.data.get("has_gun", false):
			out.append(o)
	return out


func _think_murderer(dt: float) -> void:
	var t_total: float = mm.config.get("round_time", MurderMatch.ROUND_TIME)
	var elapsed: float = t_total - mm.time_left
	aggression = clampf(0.15 + elapsed / t_total * 0.8 + skill * 0.15 + actor.data.kills * 0.05, 0.0, 1.0)
	if mm.time_left < 45.0:
		aggression = 1.0
	# armed people that know about me = danger
	for g in _armed_threats():
		var gd := actor.global_position.distance_to(g.global_position)
		var hunted: bool = g.brain and g.brain.get("target") == actor
		if g == mm.player and gd < 22.0 and mm.cam and mm.cam.aim:
			# the human sheriff is aiming right at us
			var to: Vector3 = actor.center_pos() - mm.cam.cam.global_position
			hunted = hunted or mm.cam.look_dir().angle_to(to) < 0.12
		if hunted and gd < 24.0 and can_see(g, 200.0, 24.0):
			if actor.data.throw_cd <= 0.0 and skill > 0.3 and randf() < 0.5 + skill * 0.4:
				var lead: Vector3 = g.velocity * (gd / MurderMatch.KNIFE_SPEED) * skill
				var err := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * lerpf(1.2, 0.2, skill)
				look_actor = g
				later(lerpf(0.5, 0.15, skill), func():
					if g.alive and actor.alive:
						mm.try_throw(actor, g.center_pos() + lead + err))
				return
			if gd < 10.0:
				mm.set_knife(actor, false)
				state = "escape"
				_flee_from(g.global_position)
				return
	match state:
		"stalk":
			_do_stalk(dt)
		"escape":
			if not has_goal or state_t > 8.0:
				state = "wander"
				mm.set_knife(actor, false)
		"camp_gun":
			if mm.gun_drop == null or state_t > 25.0:
				state = "wander"
			elif not has_goal:
				var gp := mm.gun_drop.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
				go_to(mm.map.nav_point(gp))
				_try_opportunity(dt, 6.0)
			else:
				_try_opportunity(dt, 6.0)
		_:
			state = "wander"
			_wander(0.55)
			_try_opportunity(dt, 30.0)


func _try_opportunity(dt: float, max_d: float) -> void:
	_opportunity_t -= dt
	if _opportunity_t > 0.0:
		return
	var t_total: float = mm.config.get("round_time", MurderMatch.ROUND_TIME)
	if t_total - mm.time_left < grace and mm.time_left > 45.0:
		return
	_opportunity_t = randf_range(1.0, 2.5)
	var best: Actor = null
	var bs := 0.0
	for o in mm.actors:
		if o == actor or not o.alive:
			continue
		var d := actor.global_position.distance_to(o.global_position)
		if d > max_d:
			continue
		var witnesses := 0
		for w in mm.actors:
			if w == actor or w == o or not w.alive:
				continue
			if w.global_position.distance_to(o.global_position) < 14.0 and line_clear(w.eye_pos(), o.center_pos()):
				witnesses += 1
		var s := (1.0 if witnesses == 0 else (0.35 if aggression > 0.8 else 0.1) / witnesses) / (1.0 + d / 10.0)
		if o.data.get("has_gun", false):
			s *= 1.5 if aggression > 0.55 else 0.4
		if o == mm.player:
			s *= 1.1
		if s > bs:
			bs = s
			best = o
	if best and bs * (0.35 + aggression) > randf_range(0.4, 0.8):
		target = best
		state = "stalk"
		state_t = 0.0
		run = false


func _do_stalk(_dt: float) -> void:
	if target == null or not target.alive or state_t > 22.0:
		state = "wander"
		mm.set_knife(actor, false)
		target = null
		return
	var d := actor.global_position.distance_to(target.global_position)
	var tp := target.global_position
	look_actor = target if d < 10.0 else null
	if d < 2.0:
		mm.set_knife(actor, true)
		actor.face_dir = tp - actor.global_position
		later(lerpf(0.35, 0.08, skill), func():
			if target and target.alive and actor.alive and actor.global_position.distance_to(target.global_position) < 2.6:
				if mm.try_stab(actor, target.global_position - actor.global_position):
					_after_kill()
		)
		return
	if d < 6.5:
		if not actor.data.knife_out and randf() < 0.4 + aggression * 0.4:
			mm.set_knife(actor, true)
		go_to(tp, true)
		arrive_dist = 0.4
	else:
		go_to(tp, d > 14.0 and aggression > 0.6)
		arrive_dist = 0.4
	# target running away and in sight -> throw
	if d > 5.0 and d < 20.0 and aggression > 0.45 and actor.data.throw_cd <= 0.0 and can_see(target, 90.0, 20.0):
		if target.hspeed() > 4.0 or randf() < aggression * 0.25:
			var lead: Vector3 = target.velocity * (d / MurderMatch.KNIFE_SPEED) * skill
			var err := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * lerpf(1.3, 0.25, skill)
			mm.try_throw(actor, target.center_pos() + lead + err)


func _after_kill() -> void:
	_last_victim_pos = actor.global_position
	target = null
	state = "escape"
	state_t = 0.0
	later(randf_range(0.4, 1.2), func(): mm.set_knife(actor, false))
	var away := mm.map.random_nav_point()
	for i in 4:
		var p := mm.map.random_nav_point()
		if p.distance_to(_last_victim_pos) > away.distance_to(_last_victim_pos):
			away = p
	go_to(away, randf() < 0.5)
	if randf() < chatty * 0.25:
		say(["where is everyone", "anyone alive?", "im in %s" % mm.map.room_name_at(away).to_lower(), "this is scary"].pick_random(), randf_range(3.0, 8.0))
