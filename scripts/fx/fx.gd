class_name Fx
extends Node3D
## One-shot visual effects (CPU particles: reliable on WebGL2/compatibility).

var _mat_cache := {}


func _unshaded(c: Color, additive := false) -> StandardMaterial3D:
	var key := str(c) + str(additive)
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cache[key] = m
	return m


func _emit(pos: Vector3, amount: int, color: Color, speed: float, life: float, size: float, gravity := -9.8, additive := true, spread := 180.0, dir := Vector3.UP) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	p.mesh = q
	p.material_override = _unshaded(color, additive)
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var grad := Gradient.new()
	grad.set_color(0, Color(color, 1.0))
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.3, false).timeout.connect(p.queue_free)
	return p


func sparks(pos: Vector3, amount := 40) -> void:
	_emit(pos, amount, Color(1.0, 0.7, 0.25), 7.0, 0.7, 0.06)
	_emit(pos, 12, Color(0.6, 0.6, 0.65), 2.0, 1.2, 0.25, -1.0, false)


func confetti(pos: Vector3) -> void:
	for c in [Color(1, 0.3, 0.4), Color(0.3, 0.8, 1), Color(1, 0.9, 0.3), Color(0.5, 1, 0.5)]:
		_emit(pos, 14, c, 6.0, 1.4, 0.09, -6.0, false, 60.0)


func paint_mist(pos: Vector3, c: Color) -> void:
	_emit(pos, 6, c, 0.8, 0.5, 0.08, 0.0, false)


func muzzle(pos: Vector3, dir: Vector3) -> void:
	_emit(pos, 10, Color(1.0, 0.85, 0.4), 4.0, 0.12, 0.12, 0.0, true, 18.0, dir)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.5)
	l.light_energy = 3.0
	l.omni_range = 5.0
	add_child(l)
	l.global_position = pos
	get_tree().create_timer(0.06, false).timeout.connect(l.queue_free)


func tracer(a: Vector3, b: Vector3, c := Color(1.0, 0.9, 0.5)) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.012
	cm.height = a.distance_to(b)
	cm.radial_segments = 6
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = (a + b) * 0.5
	var d := (b - a).normalized()
	if absf(d.dot(Vector3.UP)) < 0.99:
		mi.global_basis = Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(mi.queue_free)


func ring(pos: Vector3, c: Color, max_r := 12.0, time := 0.9) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3(0.3, 1.0, 0.3)
	var tw := create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(max_r, 1.0, max_r), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(mi.queue_free)


func prewarm(pos: Vector3) -> void:
	sparks(pos, 4)
	confetti(pos)
	paint_mist(pos, Color.WHITE)
	muzzle(pos, Vector3.FORWARD)
	tracer(pos, pos + Vector3(0, 0, -2))
	ring(pos, Color(0.3, 0.9, 1.0), 1.0, 0.2)
	for path in ["knife", "revolver", "hammer", "spray_can", "coin", "hat_cap", "hat_party", "hat_headphones", "hat_tophat", "hat_crown", "hat_halo"]:
		var ps: PackedScene = load("res://assets/models/%s.glb" % path)
		var n: Node3D = ps.instantiate()
		add_child(n)
		n.global_position = pos + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), -1.5)
		get_tree().create_timer(0.3, false).timeout.connect(n.queue_free)
