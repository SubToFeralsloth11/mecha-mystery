class_name MurderMatch
extends MatchBase
## Murder Mystery: one Murderer (knife), one Sheriff (revolver), everyone else Innocent.
## Coins to collect; dropped gun can be picked up by innocents (Hero).

const ROUND_TIME := 180.0
const STAB_RANGE := 2.3
const KNIFE_SPEED := 27.0
const THROW_CD := 3.0
const GUN_CD := 2.3
const MAX_COINS := 18
const COIN_BAG := 40

var murderer: Actor
var sheriff: Actor
var gun_drop: GunDrop = null
var coins: Array = []
var _coin_t := 0.0
var reveal_t := 0.0
var corpses: Array = [] # {pos, time, victim, killer}
var kill_log: Array = []
var _player_aiming := false


func mode_name() -> String:
	return "murder"


func make_brain(_a: Actor) -> BotBrain:
	return MurderBot.new()


func setup_mode() -> void:
	allow_dead_chat = true
	var pool := actors.duplicate()
	pool.shuffle()
	var want: String = config.get("player_role", "random")
	if not headless_sim and want in ["murderer", "sheriff"]:
		pool.erase(player)
		pool.push_front(player)
		if want == "sheriff":
			var tmp = pool[0]
			pool[0] = pool[1]
			pool[1] = tmp
	elif not headless_sim and want == "innocent":
		pool.erase(player)
		pool.append(player)
	murderer = pool[0]
	sheriff = pool[1]
	for a in actors:
		a.data = {"coins": 0, "throw_cd": 0.0, "gun_cd": 0.0, "stab_cd": 0.0, "kills": 0, "has_gun": false, "knife_out": false}
		a.role = "innocent"
		a.frozen = true
	murderer.role = "murderer"
	sheriff.role = "sheriff"
	_give_gun(sheriff)
	attach_brains()
	phase = "reveal"
	reveal_t = 4.5
	time_left = float(config.get("round_time", ROUND_TIME))
	if not headless_sim:
		hud.show_role(player.role)
		Sfx.play("role_reveal", -2.0)
		Sfx.music("music_murder")
	for i in MAX_COINS:
		_spawn_coin()


func _give_gun(a: Actor) -> void:
	a.data["has_gun"] = true
	var g: Array = Game.GUNS[Game.equipped.gun] if a == player else Game.GUNS["gun_classic"]
	a.rig.hold("gun", Color(g[1]), g[3])


func process_match(delta: float) -> void:
	if phase == "reveal":
		reveal_t -= delta
		if reveal_t <= 0.0:
			phase = "play"
			for a in actors:
				a.frozen = false
			if pc and not headless_sim:
				pc.capture_mouse(true)
			Sfx.play("go", -6.0)
			system("Round started! Find the murderer... or survive.", Color(0.6, 1, 0.6))
			for a in actors:
				if a.brain:
					a.brain.on_round_start()
		return
	if phase != "play":
		return
	time_left -= delta
	for a in actors:
		if not a.alive:
			continue
		for k in ["throw_cd", "gun_cd", "stab_cd"]:
			a.data[k] = maxf(0.0, a.data[k] - delta)
	_coin_t -= delta
	if _coin_t <= 0.0 and coins.size() < MAX_COINS:
		_spawn_coin()
		_coin_t = 3.0
	_update_player(delta)
	if time_left <= 0.0:
		_end("innocents", "Time's up! The innocents survived.")


func _update_player(_delta: float) -> void:
	if headless_sim or player == null or not player.alive:
		return
	var armed: bool = player.data.get("has_gun", false) or player.data.get("knife_out", false)
	cam.aim = _player_aiming and player.data.get("has_gun", false)
	player.rig.aim = cam.aim
	if armed:
		player.face_dir = cam.flat_forward()
		var ld := cam.look_dir()
		player.rig.aim_pitch = asin(clampf(ld.y, -1, 1))
		player.rig.aim_dir = ld
	else:
		player.face_dir = null
	player.look_point = cam.cam.global_position + cam.look_dir() * 20.0


# ------------------------------------------------------------------ player input
func player_action(a: String, pressed: bool) -> void:
	if phase != "play":
		return
	if player == null or not player.alive:
		if pressed and a in ["primary", "secondary"]:
			spectate_next(1 if a == "primary" else -1)
		return
	match a:
		"secondary":
			_player_aiming = pressed
		"primary":
			if not pressed:
				return
			if player.role == "murderer":
				try_stab(player, cam.flat_forward())
			elif player.data.has_gun:
				var target := cam.aim_point(1 | 2, [player.get_rid()])
				try_shoot(player, target)
		"throw":
			if pressed and player.role == "murderer":
				var tp := cam.aim_point(1 | 2, [player.get_rid()])
				try_throw(player, tp)
		"toggle_weapon":
			if pressed and player.role == "murderer":
				set_knife(player, not player.data.knife_out)
		"chat_emote":
			if pressed:
				hud.toggle_quickchat()
		"taunt":
			if pressed:
				player.rig.play_action("wave")


func quick_chat(text: String, accuse: Actor = null) -> void:
	chat(player, text)
	if accuse:
		accusation(player, accuse)


# ------------------------------------------------------------------ weapons
func set_knife(a: Actor, out: bool) -> void:
	if a.role != "murderer" or a.data.knife_out == out:
		return
	a.data.knife_out = out
	if out:
		var k: Array = Game.KNIVES[Game.equipped.knife] if a == player else Game.KNIVES["knife_classic"]
		a.rig.hold("knife", Color(k[1]), k[3])
		Sfx.play3d("knife_draw", a.center_pos(), -6.0)
	else:
		a.rig.hold("")


func try_stab(a: Actor, dir: Vector3) -> bool:
	if a.data.stab_cd > 0.0:
		return false
	if not a.data.knife_out:
		set_knife(a, true)
	a.data.stab_cd = 0.7
	a.rig.play_action("stab")
	Sfx.play3d("knife_swing", a.center_pos(), -4.0)
	dir.y = 0
	dir = dir.normalized()
	var best: Actor = null
	var bd := STAB_RANGE
	for o in actors:
		if o == a or not o.alive:
			continue
		var to := o.global_position - a.global_position
		to.y = 0
		var d := to.length()
		if d < bd and (d < 0.9 or rad_to_deg(dir.angle_to(to)) < 65.0) and absf(o.global_position.y - a.global_position.y) < 1.5:
			best = o
			bd = d
	if best:
		Sfx.play3d("knife_stab", best.center_pos(), 2.0)
		_kill(best, a, "knife", dir * 4.0)
		return true
	return false


func try_throw(a: Actor, target: Vector3) -> bool:
	if a.data.throw_cd > 0.0:
		return false
	a.data.throw_cd = THROW_CD
	set_knife(a, true)
	a.rig.play_action("throw")
	Sfx.play3d("knife_throw", a.center_pos(), -2.0)
	var from := a.global_position + Vector3(0, 1.55, 0) + a.forward() * 0.4
	var k := ThrownKnife.new()
	k.thrower = a
	k.game_match = self
	k.velocity = (target - from).normalized() * KNIFE_SPEED
	add_child(k)
	k.global_position = from
	if a == player:
		cam.shake = 0.3
	return true


func try_shoot(a: Actor, target: Vector3) -> bool:
	if not a.data.has_gun or a.data.gun_cd > 0.0:
		return false
	a.data.gun_cd = GUN_CD
	a.rig.play_action("shoot")
	var muzzle := a.global_position + Vector3(0, 1.45, 0) + a.forward() * 0.6
	var dir := (target - muzzle).normalized()
	var rq := PhysicsRayQueryParameters3D.create(muzzle, muzzle + dir * 90.0, 1 | 2, [a.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(rq)
	var end := muzzle + dir * 90.0
	if not hit.is_empty():
		end = hit.position
	fx.muzzle(muzzle, dir)
	fx.tracer(muzzle, end)
	Sfx.play3d("gunshot", muzzle, 2.0, 0.05)
	get_tree().create_timer(0.7, false).timeout.connect(func():
		if is_instance_valid(a) and a.alive:
			Sfx.play3d("gun_reload", a.center_pos(), -8.0))
	if a == player:
		cam.shake = 0.45
	for o in actors:
		if o.brain and o.alive:
			o.brain.on_gunshot(a, muzzle)
	if not hit.is_empty() and hit.collider is Actor:
		var v: Actor = hit.collider
		if v.alive:
			_kill(v, a, "gun", dir * 6.0)
			if v.role != "murderer":
				# shooting an innocent costs the shooter their life
				if a.alive:
					get_tree().create_timer(0.25, false).timeout.connect(func():
						if a.alive and not over:
							system("%s shot an innocent and paid for it!" % a.display_name, Color(1, 0.5, 0.4))
							_kill(a, null, "penalty", Vector3.ZERO))
		return true
	if not hit.is_empty():
		fx.sparks(end, 8)
	return true


func knife_hit(k: ThrownKnife, v: Actor) -> void:
	if v.alive and v != k.thrower and k.thrower.alive:
		Sfx.play3d("knife_stab", v.center_pos(), 2.0)
		_kill(v, k.thrower, "thrown knife", k.velocity.normalized() * 5.0)


func _kill(v: Actor, killer: Actor, cause: String, impulse: Vector3) -> void:
	if not v.alive or over:
		return
	var had_gun: bool = v.data.get("has_gun", false)
	var pos := v.global_position
	fx.sparks(v.center_pos(), 50)
	v.kill(killer, cause, impulse)
	if v.brain and v.brain.has_method("on_self_died"):
		v.brain.on_self_died(killer, cause)
	corpses.append({"pos": pos, "time": Time.get_ticks_msec() / 1000.0, "victim": v, "killer": killer})
	if killer:
		killer.data.kills = killer.data.get("kills", 0) + 1
	kill_log.append([killer, v, cause])
	hud.add_kill(killer.display_name if killer else "", v.display_name, cause, killer.body_color if killer else Color.WHITE, v.body_color)
	# witnesses
	if killer and killer.role == "murderer":
		for o in actors:
			if o.brain and o.alive and o != killer:
				o.brain.on_murder(killer, v, pos)
	for o in actors:
		if o.brain and o.alive:
			o.brain.on_death_heard(v, pos)
	if had_gun:
		v.data.has_gun = false
		_drop_gun(pos)
	if v == player and not headless_sim:
		cam.shake = 0.8
		hud.show_death(killer.display_name if killer else "yourself", cause)
		get_tree().create_timer(2.0, false).timeout.connect(func():
			if not over:
				spectate_next())
	_check_win()


func _drop_gun(pos: Vector3) -> void:
	if gun_drop:
		gun_drop.queue_free()
	gun_drop = GunDrop.new()
	gun_drop.game_match = self
	add_child(gun_drop)
	gun_drop.global_position = map.nav_point(pos) + Vector3(0, 0.6, 0)
	system("The gun has been dropped! Innocents can pick it up.", Color(0.5, 0.8, 1))
	for o in actors:
		if o.brain and o.alive:
			o.brain.on_gun_dropped(gun_drop.global_position)


func pickup_gun(a: Actor) -> void:
	if a.role == "murderer" or not a.alive or a.data.has_gun or gun_drop == null:
		return
	gun_drop.queue_free()
	gun_drop = null
	a.role = "hero"
	_give_gun(a)
	Sfx.play3d("pickup", a.center_pos(), 0.0)
	system("%s picked up the gun!" % a.display_name, Color(0.5, 0.8, 1))
	if a == player:
		hud.flash_text("YOU HAVE THE GUN!", Color(0.4, 0.75, 1))
	for o in actors:
		if o.brain and o.alive:
			o.brain.on_gun_picked(a)


func collect_coin(c: Coin, a: Actor) -> void:
	if not a.alive or a.data.coins >= COIN_BAG:
		return
	a.data.coins += 1
	coins.erase(c)
	c.queue_free()
	if a == player:
		Sfx.play("coin", -6.0, randf_range(0.95, 1.1))
		hud.update_coins(a.data.coins, COIN_BAG)


func _spawn_coin() -> void:
	if map.coin_points.is_empty():
		return
	var p: Vector3 = map.coin_points.pick_random()
	for c in coins:
		if c.global_position.distance_squared_to(p) < 1.0:
			return
	var c := Coin.new()
	c.game_match = self
	add_child(c)
	c.global_position = p
	coins.append(c)


func accusation(speaker: Actor, target: Actor) -> void:
	for o in actors:
		if o.brain and o.alive and o != speaker:
			o.brain.on_accusation(speaker, target)


func is_visible_actor(_o: Actor) -> bool:
	return true


func _check_win() -> void:
	if over:
		return
	if not murderer.alive:
		_end("innocents", "The murderer %s has been stopped!" % murderer.display_name)
		return
	var others := 0
	for a in actors:
		if a.alive and a.role != "murderer":
			others += 1
	if others == 0:
		_end("murderer", "%s, the murderer, got everyone!" % murderer.display_name)


func _end(winner: String, text: String) -> void:
	if over:
		return
	phase = "end"
	var hero: Actor = null
	for k in kill_log:
		if k[1] == murderer and k[0] != null:
			hero = k[0]
	var p := player
	var won := (winner == "murderer") == (p.role == "murderer")
	var coins_earned: int = p.data.get("coins", 0) + (25 if won else 5) + (15 * p.data.get("kills", 0) if p.role == "murderer" else 0)
	if hero == p:
		coins_earned += 40
	var xp: int = 40 + (60 if won else 0) + p.data.get("kills", 0) * 10
	if not headless_sim:
		Game.add_coins(coins_earned)
		Game.add_xp(xp)
		Game.stats.mm_games += 1
		if won:
			Game.stats.mm_wins += 1
		Game.stats.mm_kills += p.data.get("kills", 0)
		Game.save_game()
		Sfx.music("")
		Sfx.play("win" if won else "lose", -2.0)
	for a in actors:
		if a.brain and a.alive:
			a.brain.on_round_end(winner)
	var rows := []
	for a in actors:
		rows.append({"name": a.display_name, "role": a.role, "alive": a.alive, "coins": a.data.get("coins", 0), "kills": a.data.get("kills", 0), "color": a.body_color, "you": a == p})
	var summary := {"mode": "murder", "winner": winner, "text": text, "won": won, "coins": coins_earned, "xp": xp,
		"murderer": murderer.display_name, "sheriff": sheriff.display_name, "hero": hero.display_name if hero else "", "rows": rows}
	get_tree().create_timer(3.5 if not headless_sim else 0.1, false).timeout.connect(func(): finish(summary))
	if not headless_sim:
		hud.flash_text(("VICTORY!" if won else "DEFEAT") + "\n" + text, Color(0.5, 1, 0.6) if won else Color(1, 0.45, 0.4))


func _on_actor_died(_a: Actor, _k: Actor, _c: String) -> void:
	pass


# ====================================================================== items
class Coin extends Area3D:
	var game_match: MurderMatch
	var _spin: Node3D
	var _t := randf() * 10.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 2
		monitoring = true
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.65
		cs.shape = s
		add_child(cs)
		_spin = Node3D.new()
		add_child(_spin)
		var m: Node3D = load("res://assets/models/coin.glb").instantiate()
		m.scale = Vector3.ONE * 0.9
		_spin.add_child(m)
		body_entered.connect(func(b):
			if b is Actor:
				game_match.collect_coin(self, b))

	func _physics_process(delta: float) -> void:
		_t += delta
		_spin.rotation.y = _t * 2.6
		_spin.position.y = sin(_t * 2.2) * 0.08


class GunDrop extends Area3D:
	var game_match: MurderMatch
	var _spin: Node3D
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 2
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.8
		cs.shape = s
		add_child(cs)
		_spin = Node3D.new()
		add_child(_spin)
		var m: Node3D = load("res://assets/models/revolver.glb").instantiate()
		m.scale = Vector3.ONE * 1.6
		_spin.add_child(m)
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 0.7, 1.0)
		l.light_energy = 1.6
		l.omni_range = 3.0
		add_child(l)
		var tag := Label3D.new()
		tag.text = "GUN"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = true
		tag.pixel_size = 0.0012
		tag.font_size = 36
		tag.outline_size = 10
		tag.modulate = Color(0.5, 0.85, 1)
		tag.position.y = 0.9
		add_child(tag)
		body_entered.connect(func(b):
			if b is Actor:
				game_match.pickup_gun(b))

	func _physics_process(delta: float) -> void:
		_t += delta
		_spin.rotation.y = _t * 2.0
		_spin.position.y = sin(_t * 3.0) * 0.1
		for b in get_overlapping_bodies():
			if b is Actor and b.alive and b.role != "murderer":
				game_match.pickup_gun(b)
				return


class ThrownKnife extends Node3D:
	var thrower: Actor
	var game_match: MurderMatch
	var velocity := Vector3.ZERO
	var life := 1.4
	var stuck := false

	func _ready() -> void:
		var m: Node3D = load("res://assets/models/knife.glb").instantiate()
		m.rotation_degrees = Vector3(-90, 0, 0)
		add_child(m)

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		if stuck:
			return
		velocity.y -= 3.0 * delta
		var from := global_position
		var to := from + velocity * delta
		var rq := PhysicsRayQueryParameters3D.create(from, to, 1 | 2, [thrower.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(rq)
		if velocity.length() > 0.1:
			look_at(to, Vector3.UP)
		if hit.is_empty():
			global_position = to
			return
		global_position = hit.position
		if hit.collider is Actor:
			game_match.knife_hit(self, hit.collider)
			queue_free()
		else:
			stuck = true
			life = 1.2
			Sfx.play3d("hammer_hit", global_position, -12.0, 0.2)
			game_match.fx.sparks(global_position, 6)
