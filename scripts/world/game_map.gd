class_name GameMap
extends Node3D
## Builds a playable map from code: batched box geometry per room/material, props from GLB,
## lights, environment, navmesh, coin points and hide spots (for chameleon bots).

const LAYER_WORLD := 1
const LAYER_DECOR := 16 # rays (eyedrop/vision) only, not movement/nav

var map_id := ""
var nav: NavigationRegion3D
var geo: Node3D
var rooms: Array = [] # {name, rect: Rect2 (x,z), h, floor, wall}
var doors: Array = [] # {p: Vector2, axis: "x"/"z", w, h}
var windows: Array = []
var building := Rect2()
var outdoor := Rect2()
var ext_surf := "ext_brick"
var spawn_points: Array[Vector3] = []
var seeker_spawn := Vector3.ZERO
var coin_points: Array[Vector3] = []
var hide_spots: Array = []
var lights: Array[Light3D] = []
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var nav_map: RID

var _batches := {} # key "surf|room" -> Array of [Transform3D, Vector3 size]
var _bodies := {} # surf -> StaticBody3D
var _shadow_budget := 0

const PROP_DEPTH := {
	"sofa": 0.9, "armchair": 0.9, "bookshelf": 0.35, "wardrobe": 0.6, "piano": 0.6, "grandfather_clock": 0.35,
	"fireplace": 0.5, "kitchen_counter": 0.65, "fridge": 0.7, "stove": 0.65, "tv_stand": 0.45, "nightstand": 0.45,
	"bed": 2.2, "bathtub": 0.8, "toilet": 0.7, "metal_shelf": 0.6, "workbench": 0.8, "control_panel": 0.6,
	"locker": 0.5, "floor_lamp": 0.4, "potted_plant": 0.5, "dining_chair": 0.5, "crate": 1.0, "barrel": 0.6,
}


func build(id: String) -> void:
	map_id = id
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	add_child(nav)
	geo = Node3D.new()
	geo.name = "Geo"
	nav.add_child(geo)
	# WebGL/compatibility renders each shadowed omni light as 6 extra passes: keep them off there
	_shadow_budget = 0 if Game.compat else [0, 3, 8][int(Game.settings.quality)]
	_setup_environment(id)
	match id:
		"factory":
			_build_factory()
		_:
			_build_mansion()
	_flush_batches()


# ====================================================================== environment
func _setup_environment(id: String) -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	if id == "factory":
		sm.sky_top_color = Color(0.32, 0.45, 0.66)
		sm.sky_horizon_color = Color(0.85, 0.7, 0.58)
		sm.ground_horizon_color = Color(0.55, 0.48, 0.42)
		sm.sun_angle_max = 30.0
	else:
		sm.sky_top_color = Color(0.16, 0.38, 0.78)
		sm.sky_horizon_color = Color(0.62, 0.76, 0.92)
		sm.sun_angle_max = 25.0
		sm.sky_curve = 0.12
		sm.ground_horizon_color = Color(0.5, 0.55, 0.5)
	sm.ground_bottom_color = Color(0.2, 0.22, 0.2)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 6.0
	env.glow_enabled = Game.settings.quality >= 1
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	if not Game.compat:
		env.ssao_enabled = Game.settings.quality >= 1
		env.ssao_radius = 1.2
		env.ssao_intensity = 1.6
		env.sdfgi_enabled = false
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.72, 0.8, 0.9) if id != "factory" else Color(0.8, 0.72, 0.62)
	env.fog_depth_begin = 35.0
	env.fog_depth_end = 140.0
	env.fog_density = 0.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0) if id != "factory" else Vector3(-35, 125, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.95, 0.86) if id != "factory" else Color(1.0, 0.86, 0.7)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = (45.0 if Game.settings.quality >= 1 else 28.0) * (0.7 if Game.compat else 1.0)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if Game.settings.quality >= 2 and not Game.compat else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)


# ====================================================================== primitives
func _room_key(p: Vector3) -> String:
	for i in rooms.size():
		var r: Rect2 = rooms[i].rect
		if r.grow(0.15).has_point(Vector2(p.x, p.z)):
			return str(i)
	return "out%d_%d" % [int(floor(p.x / 16.0)), int(floor(p.z / 16.0))]


func add_box(center: Vector3, size: Vector3, surf: String, collide := true, yaw := 0.0, layer := LAYER_WORLD) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), center)
	var key := surf + "|" + _room_key(center)
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append([xf, size])
	if collide:
		_add_collider_box(xf, size, surf, layer)


func _surf_body(surf: String, layer: int) -> StaticBody3D:
	var k := surf + str(layer)
	if _bodies.has(k):
		return _bodies[k]
	var b := StaticBody3D.new()
	b.name = "Col_" + k
	b.collision_layer = layer
	b.collision_mask = 0
	b.set_meta("surf", surf)
	geo.add_child(b)
	_bodies[k] = b
	return b


func _add_collider_box(xf: Transform3D, size: Vector3, surf: String, layer: int) -> void:
	var b := _surf_body(surf, layer)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = xf
	b.add_child(cs)


func add_cyl(center: Vector3, r: float, h: float, surf: String, collide := true, segs := 24, r_top := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r if r_top < 0 else r_top
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = SurfaceLib.material(surf)
	mi.position = center
	geo.add_child(mi)
	if collide:
		var b := _surf_body(surf, LAYER_WORLD)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		cs.position = center
		b.add_child(cs)
	return mi


func add_sphere(center: Vector3, r: float, surf: String, scale_v := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	mi.mesh = s
	mi.material_override = SurfaceLib.material(surf)
	mi.position = center
	mi.scale = scale_v
	geo.add_child(mi)


func _flush_batches() -> void:
	for key in _batches:
		var surf: String = key.split("|")[0]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for item in _batches[key]:
			_append_box(st, item[0], item[1])
		st.index()
		var mesh := st.commit()
		var mi := MeshInstance3D.new()
		mi.name = "B_" + key.replace("|", "_")
		mi.mesh = mesh
		mi.material_override = SurfaceLib.material(surf)
		if surf == "glass":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geo.add_child(mi)
	_batches.clear()


func _append_box(st: SurfaceTool, xf: Transform3D, size: Vector3) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := n * h
		var uu := u * h
		var vv := v * h
		var p0 := xf * (c - uu - vv)
		var p1 := xf * (c + uu - vv)
		var p2 := xf * (c + uu + vv)
		var p3 := xf * (c - uu + vv)
		var wn := (xf.basis * n).normalized()
		st.set_normal(wn)
		st.add_vertex(p0)
		st.set_normal(wn)
		st.add_vertex(p2)
		st.set_normal(wn)
		st.add_vertex(p1)
		st.set_normal(wn)
		st.add_vertex(p0)
		st.set_normal(wn)
		st.add_vertex(p3)
		st.set_normal(wn)
		st.add_vertex(p2)


## Instance a GLB prop. Adds per-part box colliders carrying the part's albedo for eyedropping.
func add_prop(model: String, pos: Vector3, yaw_deg := 0.0, scl := 1.0, collide := true) -> Node3D:
	var path := "res://assets/models/%s.glb" % model
	if not ResourceLoader.exists(path):
		return null
	var ps: PackedScene = load(path)
	var inst: Node3D = ps.instantiate()
	inst.position = pos
	inst.rotation.y = deg_to_rad(yaw_deg)
	inst.scale = Vector3.ONE * scl
	geo.add_child(inst)
	if not collide:
		return inst
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	inst.add_child(body)
	var colors: Array = []
	for m: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var aabb := m.get_aabb()
		if aabb.size.length() < 0.06:
			continue
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (aabb.size * scl).max(Vector3(0.02, 0.02, 0.02)) / scl
		cs.shape = bs
		cs.transform = m.transform * Transform3D(Basis(), aabb.get_center())
		body.add_child(cs)
		var col := Color(0.6, 0.6, 0.6)
		var mat := m.get_active_material(0)
		if mat is BaseMaterial3D:
			col = (mat as BaseMaterial3D).albedo_color
		colors.append(col)
	body.set_meta("shape_colors", colors)
	return inst


func wall_prop(model: String, room: String, side: String, along: float, extra_gap := 0.03, y := 0.0) -> Node3D:
	var r: Rect2 = _room(room).rect
	var d: float = PROP_DEPTH.get(model, 0.6) * 0.5 + 0.1 + extra_gap
	match side:
		"n": return add_prop(model, Vector3(along, y, r.position.y + d), 0.0)
		"s": return add_prop(model, Vector3(along, y, r.end.y - d), 180.0)
		"w": return add_prop(model, Vector3(r.position.x + d, y, along), 90.0)
		"e": return add_prop(model, Vector3(r.end.x - d, y, along), -90.0)
	return null


func _room(n: String) -> Dictionary:
	for r in rooms:
		if r.name == n:
			return r
	return rooms[0]


func add_light(pos: Vector3, color: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	if shadow and _shadow_budget > 0:
		l.shadow_enabled = true
		l.shadow_bias = 0.08
		_shadow_budget -= 1
	l.light_specular = 0.6
	add_child(l)
	lights.append(l)
	return l


# ====================================================================== rooms & walls
func add_room(n: String, x0: float, z0: float, x1: float, z1: float, floor_s: String, wall_s: String, h := 3.6, light_col := Color(1.0, 0.9, 0.75), ceil_s := "ceiling") -> void:
	rooms.append({"name": n, "rect": Rect2(x0, z0, x1 - x0, z1 - z0), "h": h, "floor": floor_s, "wall": wall_s, "ceil": ceil_s, "light": light_col})


func _openings_on(axis: String, coord: float, lo: float, hi: float) -> Array:
	var out := []
	for d in doors + windows:
		if d.axis != axis:
			continue
		var c: float = d.p.y if axis == "x" else d.p.x
		if absf(c - coord) > 0.15:
			continue
		var along: float = d.p.x if axis == "x" else d.p.y
		var t0: float = along - d.w * 0.5
		var t1: float = along + d.w * 0.5
		if t1 <= lo or t0 >= hi:
			continue
		out.append([maxf(t0, lo), minf(t1, hi), d.get("bottom", 0.0), d.h])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


## Wall slab along a line. axis "x": runs along x at z=coord; "z": runs along z at x=coord.
## offset = signed shift of the slab centre from the line (perpendicular).
func wall_run(axis: String, coord: float, lo: float, hi: float, offset: float, thick: float, h: float, surf: String) -> void:
	var ops := _openings_on(axis, coord, lo, hi)
	var cur := lo
	var segs := []
	for o in ops:
		if o[0] > cur:
			segs.append([cur, o[0], 0.0, h])
		if o[2] > 0.0:
			segs.append([o[0], o[1], 0.0, o[2]])
		if o[3] < h:
			segs.append([o[0], o[1], o[3], h])
		cur = maxf(cur, o[1])
	if cur < hi:
		segs.append([cur, hi, 0.0, h])
	for s in segs:
		var len: float = s[1] - s[0]
		if len < 0.01:
			continue
		var mid: float = (s[0] + s[1]) * 0.5
		var yc: float = (s[2] + s[3]) * 0.5
		var hh: float = s[3] - s[2]
		if axis == "x":
			add_box(Vector3(mid, yc, coord + offset), Vector3(len, hh, thick), surf)
		else:
			add_box(Vector3(coord + offset, yc, mid), Vector3(thick, hh, len), surf)


func _build_rooms() -> void:
	var t := 0.1
	for r in rooms:
		var rc: Rect2 = r.rect
		var h: float = r.h
		var c := rc.get_center()
		add_box(Vector3(c.x, -0.1, c.y), Vector3(rc.size.x, 0.2, rc.size.y), r.floor)
		add_box(Vector3(c.x, h + 0.1, c.y), Vector3(rc.size.x, 0.2, rc.size.y), r.ceil)
		# inner wall slabs
		wall_run("x", rc.position.y, rc.position.x, rc.end.x, t * 0.5, t, h, r.wall)
		wall_run("x", rc.end.y, rc.position.x, rc.end.x, -t * 0.5, t, h, r.wall)
		wall_run("z", rc.position.x, rc.position.y, rc.end.y, t * 0.5, t, h, r.wall)
		wall_run("z", rc.end.x, rc.position.y, rc.end.y, -t * 0.5, t, h, r.wall)
		# skirting
		var sk := "wood_trim"
		add_box(Vector3(c.x, 0.06, rc.position.y + t + 0.015), Vector3(rc.size.x - 0.2, 0.12, 0.03), sk, false)
		add_box(Vector3(c.x, 0.06, rc.end.y - t - 0.015), Vector3(rc.size.x - 0.2, 0.12, 0.03), sk, false)
		# exterior shell on building boundary
		var e := 0.2
		if is_equal_approx(rc.position.y, building.position.y):
			wall_run("x", rc.position.y, rc.position.x - e, rc.end.x + e, -e * 0.5, e, h + 0.3, ext_surf)
		if is_equal_approx(rc.end.y, building.end.y):
			wall_run("x", rc.end.y, rc.position.x - e, rc.end.x + e, e * 0.5, e, h + 0.3, ext_surf)
		if is_equal_approx(rc.position.x, building.position.x):
			wall_run("z", rc.position.x, rc.position.y, rc.end.y, -e * 0.5, e, h + 0.3, ext_surf)
		if is_equal_approx(rc.end.x, building.end.x):
			wall_run("z", rc.end.x, rc.position.y, rc.end.y, e * 0.5, e, h + 0.3, ext_surf)
		# roof cap
		add_box(Vector3(c.x, h + 0.32, c.y), Vector3(rc.size.x + 0.02, 0.24, rc.size.y + 0.02), "roof", false)
		# ceiling light fixtures + lights
		var area := rc.size.x * rc.size.y
		var n := 1 if area < 60 else (2 if area < 160 else 4)
		var pts := []
		if n == 1:
			pts = [c]
		elif n == 2:
			if rc.size.x > rc.size.y:
				pts = [Vector2(rc.position.x + rc.size.x * 0.27, c.y), Vector2(rc.end.x - rc.size.x * 0.27, c.y)]
			else:
				pts = [Vector2(c.x, rc.position.y + rc.size.y * 0.27), Vector2(c.x, rc.end.y - rc.size.y * 0.27)]
		else:
			for i in 2:
				for j in 2:
					pts.append(Vector2(rc.position.x + rc.size.x * (0.25 + 0.5 * i), rc.position.y + rc.size.y * (0.25 + 0.5 * j)))
		var rng := sqrt(area / n) * 1.25 + 3.0
		for i in pts.size():
			var p: Vector2 = pts[i]
			add_box(Vector3(p.x, h - 0.03, p.y), Vector3(0.9, 0.06, 0.9), "light_panel", false)
			add_light(Vector3(p.x, h - 0.45, p.y), r.light, 1.15 if h < 5 else 2.2, rng if h < 5 else rng * 1.4, i == 0)
	# glass panes in windows
	for w in windows:
		var center := Vector3(w.p.x, (w.bottom + w.h) * 0.5, w.p.y)
		var sz := Vector3(w.w, w.h - w.bottom, 0.04) if w.axis == "x" else Vector3(0.04, w.h - w.bottom, w.w)
		add_box(center, sz, "glass", true)
		var sill := Vector3(w.w + 0.1, 0.06, 0.34) if w.axis == "x" else Vector3(0.34, 0.06, w.w + 0.1)
		add_box(Vector3(w.p.x, w.bottom - 0.03, w.p.y), sill, "wood_trim", false)
	# door frames
	for d in doors:
		var th := 0.36
		if d.axis == "x":
			add_box(Vector3(d.p.x - d.w * 0.5 - 0.04, d.h * 0.5, d.p.y), Vector3(0.08, d.h, th), "wood_trim", false)
			add_box(Vector3(d.p.x + d.w * 0.5 + 0.04, d.h * 0.5, d.p.y), Vector3(0.08, d.h, th), "wood_trim", false)
			add_box(Vector3(d.p.x, d.h + 0.05, d.p.y), Vector3(d.w + 0.16, 0.1, th), "wood_trim", false)
		else:
			add_box(Vector3(d.p.x, d.h * 0.5, d.p.y - d.w * 0.5 - 0.04), Vector3(th, d.h, 0.08), "wood_trim", false)
			add_box(Vector3(d.p.x, d.h * 0.5, d.p.y + d.w * 0.5 + 0.04), Vector3(th, d.h, 0.08), "wood_trim", false)
			add_box(Vector3(d.p.x, d.h + 0.05, d.p.y), Vector3(th, 0.1, d.w + 0.16), "wood_trim", false)


## Visual gable roof over a rectangle (ridge along x), tiled slopes + brick gables.
func _gable_roof(r: Rect2, base_y: float, rise: float, over: float) -> void:
	var x0 := r.position.x - over
	var x1 := r.end.x + over
	var z0 := r.position.y - over
	var z1 := r.end.y + over
	var zc := r.get_center().y
	var top := base_y + rise
	var drop := rise * over / (r.size.y * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads := [
		[Vector3(x0, base_y - drop, z1), Vector3(x1, base_y - drop, z1), Vector3(x1, top, zc), Vector3(x0, top, zc)],
		[Vector3(x1, base_y - drop, z0), Vector3(x0, base_y - drop, z0), Vector3(x0, top, zc), Vector3(x1, top, zc)],
	]
	for q in quads:
		var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_normal(n)
			st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = SurfaceLib.material("roof_tiles")
	geo.add_child(mi)
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [r.position.x - 0.2, r.end.x + 0.2]:
		var n := Vector3(signf(x - r.get_center().x), 0, 0)
		var tri := [Vector3(x, base_y, r.position.y - 0.2), Vector3(x, base_y, r.end.y + 0.2), Vector3(x, top - 0.1, zc)]
		var order := [0, 1, 2] if n.x > 0 else [0, 2, 1]
		for i in order:
			g.set_normal(n)
			g.add_vertex(tri[i])
	var gm := MeshInstance3D.new()
	gm.mesh = g.commit()
	gm.material_override = SurfaceLib.material(ext_surf)
	geo.add_child(gm)
	# chimney
	add_box(Vector3(r.position.x + 4.0, top - 0.6, zc + 3.0), Vector3(1.2, 3.0, 1.2), ext_surf, false)


func door(x: float, z: float, axis: String, w := 1.6, h := 2.3) -> void:
	doors.append({"p": Vector2(x, z), "axis": axis, "w": w, "h": h, "bottom": 0.0})


func window(x: float, z: float, axis: String, w := 2.0, bottom := 1.0, top := 2.6) -> void:
	windows.append({"p": Vector2(x, z), "axis": axis, "w": w, "h": top, "bottom": bottom})


func rug(x: float, z: float, sx: float, sz: float, surf: String) -> void:
	add_box(Vector3(x, 0.01, z), Vector3(sx, 0.02, sz), surf, true, 0.0, LAYER_DECOR)


func tree(x: float, z: float, s := 1.0) -> void:
	add_cyl(Vector3(x, 1.4 * s, z), 0.22 * s, 2.8 * s, "bark", true, 10, 0.16 * s)
	add_sphere(Vector3(x, 3.4 * s, z), 1.5 * s, "leaves", Vector3(1, 0.85, 1))
	add_sphere(Vector3(x + 0.8 * s, 2.9 * s, z + 0.3 * s), 1.0 * s, "leaves")
	add_sphere(Vector3(x - 0.7 * s, 3.0 * s, z - 0.4 * s), 1.1 * s, "leaves")


func hedge(x: float, z: float, sx: float, sz: float, h := 1.3) -> void:
	add_box(Vector3(x, h * 0.5, z), Vector3(sx, h, sz), "hedge")


# ====================================================================== MANSION
func _build_mansion() -> void:
	building = Rect2(-18, -14, 36, 28)
	outdoor = Rect2(-28, -22, 56, 56)
	ext_surf = "ext_brick"
	add_room("Living Room", -18, 4, -5, 14, "floor_wood", "wall_green", 3.6, Color(1.0, 0.86, 0.68))
	add_room("Foyer", -5, 4, 5, 14, "floor_marble", "wall_cream", 3.6, Color(1.0, 0.93, 0.8))
	add_room("Dining Room", 5, 4, 18, 14, "floor_wood", "wall_damask", 3.6, Color(1.0, 0.84, 0.62))
	add_room("Hallway", -18, 0, 18, 4, "floor_carpet", "wall_cream", 3.6, Color(1.0, 0.9, 0.75))
	add_room("Library", -18, -14, -8, 0, "floor_library", "wall_panel", 3.6, Color(1.0, 0.82, 0.6))
	add_room("Music Room", -8, -14, 2, 0, "floor_wood", "wall_blue", 3.6, Color(0.9, 0.93, 1.0))
	add_room("Bedroom", 2, -14, 10, 0, "floor_wood", "wall_lilac", 3.6, Color(1.0, 0.88, 0.8))
	add_room("Kitchen", 10, -14, 18, -4, "floor_kitchen", "wall_kitchen", 3.6, Color(1.0, 0.97, 0.9))
	add_room("Bathroom", 10, -4, 18, 0, "floor_bath", "wall_bath", 3.6, Color(0.92, 0.97, 1.0))
	door(-5, 9, "z", 1.8)
	door(5, 9, "z", 1.8)
	door(-11.5, 4, "x", 1.6)
	door(0, 4, "x", 3.0)
	door(11.5, 4, "x", 1.6)
	door(-13, 0, "x", 1.6)
	door(-3, 0, "x", 1.6)
	door(6, 0, "x", 1.6)
	door(12.5, 0, "x", 1.4)
	door(16, -4, "x", 1.4)
	door(10, -9, "z", 1.4)
	door(-8, -7, "z", 1.4)
	door(2, -9, "z", 1.4)
	door(0, 14, "x", 2.4, 2.6)
	door(-18, 9, "z", 1.6)
	door(18, -11, "z", 1.6)
	door(-18, 2, "z", 1.6)
	door(18, 2, "z", 1.6)
	door(-13, -14, "x", 1.6)
	for x in [-14.5, -9.0, 9.0, 14.5]:
		window(x, 14, "x", 2.2)
	for x in [-4.0, 6.0, 14.0]:
		window(x, -14, "x", 2.0)
	window(-18, -6, "z", 2.4)
	window(18, 9, "z", 2.4)
	_build_rooms()
	_gable_roof(building, 3.75, 3.4, 0.7)
	_mansion_props()
	_mansion_outside()
	seeker_spawn = Vector3(14.0, 0.1, -2.0)
	for i in 10:
		var a := TAU * i / 10.0
		spawn_points.append(Vector3(sin(a) * 2.6, 0.1, 9.5 + cos(a) * 2.2))


func _mansion_props() -> void:
	# Living room
	rug(-11.5, 9.5, 5.0, 3.6, "rug_blue")
	wall_prop("fireplace", "Living Room", "w", 9.5)
	add_prop("sofa", Vector3(-11.0, 0, 11.6), 180)
	add_prop("armchair", Vector3(-14.2, 0, 8.0), 60)
	add_prop("armchair", Vector3(-8.6, 0, 8.2), -60)
	add_prop("coffee_table", Vector3(-11.2, 0, 9.6), 0)
	wall_prop("tv_stand", "Living Room", "n", -11.0)
	wall_prop("bookshelf", "Living Room", "s", -16.2)
	wall_prop("potted_plant", "Living Room", "s", -6.0)
	wall_prop("floor_lamp", "Living Room", "e", 12.8)
	wall_prop("potted_plant", "Living Room", "n", -6.2)
	add_light(Vector3(-6.5, 1.7, 12.6), Color(1.0, 0.78, 0.5), 0.8, 4.0)
	# Foyer
	rug(0, 9, 3.2, 6.0, "rug_green")
	add_prop("grandfather_clock", Vector3(-4.6, 0, 12.2), 90)
	wall_prop("potted_plant", "Foyer", "s", -3.6)
	wall_prop("potted_plant", "Foyer", "s", 3.6)
	add_prop("armchair", Vector3(3.6, 0, 6.0), -120)
	wall_prop("table_lamp", "Foyer", "n", 3.5)
	add_prop("nightstand", Vector3(-3.9, 0, 5.0), 90)
	add_prop("table_lamp", Vector3(-3.9, 0.62, 5.0), 90, 1.0, false)
	# Dining room
	add_prop("dining_table", Vector3(11.5, 0, 9.0), 0)
	for i in 3:
		var x := 10.7 + i * 0.8 - 0.8
		add_prop("dining_chair", Vector3(x + 0.0, 0, 8.05 - 0.15), 0)
		add_prop("dining_chair", Vector3(x, 0, 10.1), 180)
	add_prop("dining_chair", Vector3(9.3, 0, 9.0), 90)
	add_prop("dining_chair", Vector3(13.7, 0, 9.0), -90)
	wall_prop("bookshelf", "Dining Room", "e", 6.5)
	wall_prop("grandfather_clock", "Dining Room", "e", 11.8)
	wall_prop("potted_plant", "Dining Room", "s", 6.0)
	wall_prop("potted_plant", "Dining Room", "s", 17.0)
	wall_prop("kitchen_counter", "Dining Room", "n", 15.5)
	# Hallway
	for x in [-15.5, -6.5, 3.5, 15.5]:
		wall_prop("potted_plant", "Hallway", "s", x)
	wall_prop("armchair", "Hallway", "n", -9.0)
	wall_prop("bookshelf", "Hallway", "n", 9.0)
	add_prop("grandfather_clock", Vector3(-0.0, 0, 0.3), 0)
	# Library
	for z in [-12.2, -9.6, -3.4]:
		wall_prop("bookshelf", "Library", "w", z)
	for x in [-16.4, -15.0, -10.6, -9.2]:
		wall_prop("bookshelf", "Library", "n", x)
	add_prop("bookshelf", Vector3(-12.6, 0, -7.2), 90)
	add_prop("bookshelf", Vector3(-12.6, 0, -8.6), -90)
	add_prop("armchair", Vector3(-15.6, 0, -6.2), 120)
	add_prop("floor_lamp", Vector3(-16.6, 0, -5.0), 0)
	add_prop("coffee_table", Vector3(-10.0, 0, -3.0), 30)
	add_light(Vector3(-16.6, 1.7, -5.0), Color(1.0, 0.75, 0.45), 0.9, 4.5)
	rug(-13.2, -3.5, 3.6, 2.6, "rug_green")
	# Music room
	wall_prop("piano", "Music Room", "n", -3.0)
	add_prop("dining_chair", Vector3(-3.0, 0, -12.2), 180)
	wall_prop("bookshelf", "Music Room", "e", -11.5)
	wall_prop("potted_plant", "Music Room", "w", -12.8)
	add_prop("sofa", Vector3(-3.0, 0, -1.6), 180)
	add_prop("armchair", Vector3(0.6, 0, -6.0), -90)
	wall_prop("floor_lamp", "Music Room", "w", -2.0)
	rug(-3, -6, 4.0, 3.0, "rug_blue")
	# Bedroom
	wall_prop("bed", "Bedroom", "n", 6.0)
	add_prop("nightstand", Vector3(4.4, 0, -13.5), 0)
	add_prop("nightstand", Vector3(7.6, 0, -13.5), 0)
	add_prop("table_lamp", Vector3(4.4, 0.62, -13.5), 0, 1.0, false)
	add_prop("table_lamp", Vector3(7.6, 0.62, -13.5), 0, 1.0, false)
	wall_prop("wardrobe", "Bedroom", "e", -5.0)
	wall_prop("wardrobe", "Bedroom", "e", -2.8)
	wall_prop("tv_stand", "Bedroom", "w", -4.0)
	wall_prop("armchair", "Bedroom", "w", -1.4)
	rug(6, -7.5, 3.4, 2.4, "rug_blue")
	# Kitchen
	wall_prop("kitchen_counter", "Kitchen", "n", 12.2)
	wall_prop("stove", "Kitchen", "n", 14.6)
	wall_prop("kitchen_counter", "Kitchen", "n", 16.4)
	wall_prop("fridge", "Kitchen", "w", -6.2)
	wall_prop("kitchen_counter", "Kitchen", "e", -7.0)
	add_prop("dining_table", Vector3(14.0, 0, -8.6), 90, 0.8)
	add_prop("dining_chair", Vector3(13.0, 0, -8.0), 90)
	add_prop("dining_chair", Vector3(15.0, 0, -9.2), -90)
	add_prop("barrel", Vector3(11.0, 0, -4.8), 0, 0.8)
	# Bathroom
	wall_prop("bathtub", "Bathroom", "e", -2.0)
	add_prop("toilet", Vector3(10.6, 0, -2.0), 90)
	wall_prop("potted_plant", "Bathroom", "n", 13.0)


func _mansion_outside() -> void:
	# ground + boundary
	add_box(Vector3(0, -0.17, 6), Vector3(64, 0.3, 64), "grass")
	add_box(Vector3(0, -0.2, 6), Vector3(160, 0.3, 160), "grass", false)
	for i in 22:
		var a := TAU * i / 22.0 + randf_range(-0.08, 0.08)
		var rr := randf_range(38.0, 46.0)
		tree(sin(a) * rr, 6.0 + cos(a) * rr, randf_range(1.3, 1.9))
	var b := Rect2(-28, -22, 56, 56)
	for side in 4:
		var hx := b.size.x * 0.5
		match side:
			0: hedge(0, b.position.y, b.size.x, 1.0, 2.2)
			1: hedge(0, b.end.y, b.size.x, 1.0, 2.2)
			2: hedge(b.position.x, b.get_center().y, 1.0, b.size.y, 2.2)
			3: hedge(b.end.x, b.get_center().y, 1.0, b.size.y, 2.2)
	# front path + fountain
	add_box(Vector3(0, 0.01, 22), Vector3(3.2, 0.04, 16), "path_stone", true, 0.0, LAYER_DECOR)
	add_box(Vector3(0, 0.01, 15.0), Vector3(6, 0.04, 2.0), "path_stone", true, 0.0, LAYER_DECOR)
	add_cyl(Vector3(0, 0.3, 22), 2.6, 0.6, "stone", true, 32)
	add_cyl(Vector3(0, 0.56, 22), 2.35, 0.1, "water", false, 32)
	add_cyl(Vector3(0, 1.0, 22), 0.35, 2.0, "stone", true, 16)
	add_cyl(Vector3(0, 2.0, 22), 0.9, 0.18, "stone", false, 24)
	# garden hedges maze-ish
	hedge(-8, 20, 6, 1.0)
	hedge(8, 20, 6, 1.0)
	hedge(-8, 26, 1.0, 5.0)
	hedge(8, 26, 1.0, 5.0)
	hedge(-15, 24, 5.0, 1.0)
	hedge(15, 24, 5.0, 1.0)
	hedge(-21, 18, 1.0, 6.0)
	hedge(21, 18, 1.0, 6.0)
	# gazebo
	var gx := -18.0
	var gz := 28.0
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		add_cyl(Vector3(gx + cos(a) * 2.0, 1.4, gz + sin(a) * 2.0), 0.15, 2.8, "ceiling", true, 12)
	add_cyl(Vector3(gx, 2.95, gz), 3.0, 0.3, "roof", true, 8, 0.4)
	add_box(Vector3(gx, 0.08, gz), Vector3(4.6, 0.16, 4.6), "floor_wood")
	add_prop("armchair", Vector3(gx, 0.16, gz + 0.6), 180)
	# shed
	var sx := 19.0
	var sz := 28.0
	add_box(Vector3(sx, 0.05, sz), Vector3(5, 0.1, 4), "floor_wood")
	add_box(Vector3(sx, 1.4, sz - 2.0), Vector3(5, 2.8, 0.15), "wall_panel")
	add_box(Vector3(sx - 2.5, 1.4, sz), Vector3(0.15, 2.8, 4), "wall_panel")
	add_box(Vector3(sx + 2.5, 1.4, sz), Vector3(0.15, 2.8, 4), "wall_panel")
	add_box(Vector3(sx - 1.75, 1.4, sz + 2.0), Vector3(1.5, 2.8, 0.15), "wall_panel")
	add_box(Vector3(sx + 1.75, 1.4, sz + 2.0), Vector3(1.5, 2.8, 0.15), "wall_panel")
	add_box(Vector3(sx, 2.55, sz + 2.0), Vector3(2.0, 0.5, 0.15), "wall_panel")
	add_box(Vector3(sx, 2.9, sz), Vector3(5.4, 0.2, 4.4), "roof")
	add_prop("crate", Vector3(sx - 1.5, 0.1, sz - 1.1), 10)
	add_prop("crate_small", Vector3(sx + 1.6, 0.1, sz - 1.2), -20)
	add_prop("barrel", Vector3(sx + 1.7, 0.1, sz + 0.4), 0)
	add_light(Vector3(sx, 2.4, sz), Color(1.0, 0.8, 0.55), 1.0, 5.0)
	# trees & benches around
	for p in [Vector2(-24, 30), Vector2(-24, 12), Vector2(24, 12), Vector2(-12, 30), Vector2(12, 31), Vector2(24, -4),
			Vector2(-24, -6), Vector2(-24, -18), Vector2(24, -18), Vector2(0, -19), Vector2(-12, -19), Vector2(12, -19)]:
		tree(p.x, p.y, randf_range(0.9, 1.25))
	add_box(Vector3(5, 0.45, 26), Vector3(2.0, 0.1, 0.6), "wood_trim")
	add_box(Vector3(-5, 0.45, 26), Vector3(2.0, 0.1, 0.6), "wood_trim")
	for x in [-5.0, 5.0]:
		for dx in [-0.85, 0.85]:
			add_box(Vector3(x + dx, 0.2, 26), Vector3(0.1, 0.4, 0.5), "fence", false)
	# side & back paths
	add_box(Vector3(-23, 0.01, 0), Vector3(2.5, 0.04, 36), "path_stone", true, 0.0, LAYER_DECOR)
	add_box(Vector3(23, 0.01, 0), Vector3(2.5, 0.04, 36), "path_stone", true, 0.0, LAYER_DECOR)
	add_box(Vector3(0, 0.01, -17.5), Vector3(48, 0.04, 2.5), "path_stone", true, 0.0, LAYER_DECOR)
	for p in [Vector3(-20.5, 0, -10), Vector3(20.5, 0, 6), Vector3(-6, 0, -16.3), Vector3(9, 0, -16.3)]:
		add_prop("potted_plant", p, 0)
	add_prop("crate", Vector3(21.0, 0, -12.5), 15)
	add_prop("barrel", Vector3(20.8, 0, -9.4), 0)
	add_prop("barrel", Vector3(21.5, 0, -8.6), 0)


# ====================================================================== FACTORY
func _build_factory() -> void:
	building = Rect2(-22, -16, 44, 28)
	outdoor = Rect2(-30, -36, 60, 54)
	ext_surf = "wall_brick_f"
	add_room("Warehouse", -22, -16, 22, 4, "factory_floor", "wall_metal", 7.5, Color(0.95, 0.97, 1.0), "wall_metal")
	add_room("Office", -22, 4, -12, 12, "office_carpet", "office_wall", 3.4, Color(1.0, 0.96, 0.88))
	add_room("Break Room", -12, 4, -4, 12, "locker_tile", "wall_paint_blue", 3.4, Color(1.0, 0.92, 0.8))
	add_room("Locker Room", -4, 4, 6, 12, "locker_tile", "office_wall", 3.4, Color(0.92, 0.97, 1.0))
	add_room("Control Room", 6, 4, 14, 12, "factory_floor", "wall_paint_blue", 3.4, Color(0.8, 0.9, 1.0))
	add_room("Storage", 14, 4, 22, 12, "concrete", "wall_brick_f", 3.4, Color(1.0, 0.85, 0.65))
	for x in [-17.0, -8.0, 1.0, 10.0, 18.0]:
		door(x, 4, "x", 1.8)
	for x in [-12.0, -4.0, 6.0, 14.0]:
		door(x, 8, "z", 1.4)
	for x in [-14.0, 0.0, 14.0]:
		door(x, -16, "x", 4.0, 4.4)
	door(-22, -6, "z", 2.0, 2.6)
	door(22, -6, "z", 2.0, 2.6)
	door(-17, 12, "x", 1.6)
	door(18, 12, "x", 1.6)
	for x in [-8.0, 2.0, 10.0]:
		window(x, 12, "x", 2.0)
	for z in [-12.0, 0.0]:
		window(-22, z, "z", 3.0, 3.0, 5.5)
		window(22, z, "z", 3.0, 3.0, 5.5)
	_build_rooms()
	_factory_props()
	_factory_outside()
	seeker_spawn = Vector3(10.0, 0.1, 8.0)
	for i in 10:
		var a := TAU * i / 10.0
		spawn_points.append(Vector3(sin(a) * 3.0, 0.1, -6.0 + cos(a) * 2.4))


func _factory_props() -> void:
	# warehouse shelving rows
	for row in 3:
		var z := -12.5 + row * 3.6
		for i in 3:
			add_prop("metal_shelf", Vector3(-18.5 + i * 2.05, 0, z), 0)
	add_prop("metal_shelf", Vector3(-20.6, 0, -2.0), 90)
	add_prop("metal_shelf", Vector3(-20.6, 0, 0.6), 90)
	# crate stacks
	for p in [Vector3(-6, 0, -12), Vector3(-4.9, 0, -12.2), Vector3(-6.1, 0, -10.9), Vector3(4, 0, -13), Vector3(5.1, 0, -13.1)]:
		add_prop("crate", p, randf_range(-12, 12))
	add_prop("crate", Vector3(-5.5, 1.0, -12.0), 8)
	add_prop("crate", Vector3(4.5, 1.0, -13.0), -10)
	for p in [Vector3(-3.6, 0, -11.2), Vector3(6.2, 0, -12.2), Vector3(16, 0, 1.6), Vector3(-10, 0, 2.6)]:
		add_prop("crate_small", p, randf_range(0, 90))
	# conveyor line
	add_box(Vector3(2, 0.45, -6.5), Vector3(14, 0.9, 1.3), "steel")
	add_box(Vector3(2, 0.92, -6.5), Vector3(14, 0.06, 1.0), "asphalt", false)
	add_box(Vector3(2, 0.015, -6.5), Vector3(15, 0.03, 2.6), "hazard", true, 0.0, LAYER_DECOR)
	add_prop("robot_arm", Vector3(-2, 0, -8.2), 0)
	add_prop("robot_arm", Vector3(6, 0, -4.8), 180)
	add_prop("control_panel", Vector3(10.2, 0, -6.5), -90)
	add_prop("crate_small", Vector3(-1.0, 0.95, -6.5), 0)
	add_prop("crate_small", Vector3(4.0, 0.95, -6.5), 25)
	# machinery block
	add_box(Vector3(14, 1.6, -11), Vector3(5, 3.2, 3), "orange_paint")
	add_box(Vector3(14, 3.4, -11), Vector3(3, 0.4, 2), "steel")
	add_cyl(Vector3(17.5, 2.5, -13), 0.9, 5.0, "steel", true, 20)
	add_cyl(Vector3(19.5, 2.5, -13), 0.9, 5.0, "steel", true, 20)
	add_box(Vector3(14, 0.015, -11), Vector3(7, 0.03, 5), "hazard", true, 0.0, LAYER_DECOR)
	add_prop("workbench", Vector3(14, 0, -2.6), 180)
	add_prop("workbench", Vector3(17.5, 0, -2.6), 180)
	add_prop("pipe_stack", Vector3(19.5, 0, -7.5), 90)
	add_prop("forklift", Vector3(-12, 0, -5.5), 35)
	for p in [Vector3(-14.5, 0, -2.5), Vector3(-15.2, 0, -1.8), Vector3(9, 0, 2.6), Vector3(9.7, 0, 2.2), Vector3(20.8, 0, -15.0)]:
		add_prop("barrel", p, 0)
	for p in [Vector3(-12.5, 0, -14.8), Vector3(12.0, 0, -15.0), Vector3(1.5, 0, -15.0)]:
		add_prop("traffic_cone", p, 0)
	# Office
	wall_prop("control_panel", "Office", "s", -20.0)
	add_prop("workbench", Vector3(-17.0, 0, 9.5), 0, 0.85)
	add_prop("dining_chair", Vector3(-17.0, 0, 10.6), 180)
	wall_prop("metal_shelf", "Office", "w", 7.0)
	wall_prop("potted_plant", "Office", "e", 10.8)
	wall_prop("locker", "Office", "e", 5.6)
	# Break room
	wall_prop("kitchen_counter", "Break Room", "s", -8.0)
	wall_prop("fridge", "Break Room", "w", 10.6)
	add_prop("dining_table", Vector3(-8, 0, 7.6), 0, 0.7)
	add_prop("dining_chair", Vector3(-8.7, 0, 6.8), 0)
	add_prop("dining_chair", Vector3(-7.3, 0, 8.4), 180)
	add_prop("sofa", Vector3(-8.0, 0, 5.0), 0)
	# Locker room
	for i in 8:
		wall_prop("locker", "Locker Room", "s", -3.3 + i * 0.52)
	for i in 6:
		wall_prop("locker", "Locker Room", "e", 5.0 + i * 0.52)
	add_box(Vector3(1.0, 0.25, 8.0), Vector3(4.0, 0.08, 0.5), "wood_trim")
	add_box(Vector3(1.0, 0.12, 8.0), Vector3(3.6, 0.22, 0.12), "steel", false)
	# Control room
	for x in [7.6, 9.6, 11.6]:
		wall_prop("control_panel", "Control Room", "s", x)
	add_prop("dining_chair", Vector3(9.6, 0, 9.8), 0)
	wall_prop("metal_shelf", "Control Room", "e", 6.5)
	# Storage
	for p in [Vector3(15.6, 0, 6), Vector3(15.6, 0, 7.1), Vector3(16.8, 0, 6.2), Vector3(20.2, 0, 10.6), Vector3(19.1, 0, 10.7)]:
		add_prop("crate", p, randf_range(-10, 10))
	add_prop("crate", Vector3(15.6, 1.0, 6.5), 5)
	wall_prop("metal_shelf", "Storage", "e", 6.5)
	add_prop("barrel", Vector3(18.4, 0, 6.0), 0)
	add_prop("barrel", Vector3(19.0, 0, 5.4), 0)


func _factory_outside() -> void:
	add_box(Vector3(0, -0.17, -9), Vector3(64, 0.3, 58), "asphalt")
	add_box(Vector3(0, -0.2, -9), Vector3(160, 0.3, 160), "grass", false)
	var b := Rect2(-30, -36, 60, 54)
	add_box(Vector3(0, 1.6, b.position.y), Vector3(b.size.x, 3.2, 0.3), "wall_brick_f")
	add_box(Vector3(0, 1.6, b.end.y), Vector3(b.size.x, 3.2, 0.3), "wall_brick_f")
	add_box(Vector3(b.position.x, 1.6, b.get_center().y), Vector3(0.3, 3.2, b.size.y), "wall_brick_f")
	add_box(Vector3(b.end.x, 1.6, b.get_center().y), Vector3(0.3, 3.2, b.size.y), "wall_brick_f")
	# loading dock stripes
	for x in [-14.0, 0.0, 14.0]:
		add_box(Vector3(x, 0.01, -18.0), Vector3(4.4, 0.03, 3.6), "hazard", true, 0.0, LAYER_DECOR)
	# shipping containers
	var cs := [[Vector3(-20, 1.3, -26), 0.0, "container_red"], [Vector3(-20, 3.9, -26), 0.0, "container_blue"],
		[Vector3(-8, 1.3, -30), 90.0, "container_green"], [Vector3(8, 1.3, -27), 0.0, "container_blue"],
		[Vector3(20, 1.3, -24), 90.0, "container_red"], [Vector3(20, 1.3, -31), 90.0, "container_green"]]
	for c in cs:
		var yaw := deg_to_rad(c[1])
		add_box(c[0], Vector3(6.0, 2.6, 2.4), c[2], true, yaw)
	add_prop("forklift", Vector3(3, 0, -22), -20)
	for p in [Vector3(-26, 0, -18), Vector3(-25.3, 0, -18.6), Vector3(26, 0, 0), Vector3(-26, 0, 8), Vector3(10, 0, -33)]:
		add_prop("barrel", p, 0)
	for p in [Vector3(-2, 0, -32), Vector3(-0.8, 0, -32.3), Vector3(25.5, 0, -12), Vector3(-25.5, 0, -4), Vector3(12, 0, 15)]:
		add_prop("crate", p, randf_range(-20, 20))
	for p in [Vector3(-6, 0, -19), Vector3(6, 0, -19), Vector3(-18, 0, 15), Vector3(18, 0, 15)]:
		add_prop("traffic_cone", p, 0)
	add_prop("pipe_stack", Vector3(-12, 0, 15.5), 0)
	add_prop("pipe_stack", Vector3(24, 0, -20), 90)
	for p in [Vector2(-27, 15), Vector2(27, 15), Vector2(-27, -33), Vector2(27, -33)]:
		tree(p.x, p.y, 0.9)
	# yard lights
	for p in [Vector3(-14, 6.5, -20), Vector3(14, 6.5, -20)]:
		add_cyl(Vector3(p.x, 3.25, p.z - 1.0), 0.1, 6.5, "steel", true, 8)
		add_light(p, Color(1.0, 0.85, 0.6), 2.0, 14.0)


# ====================================================================== navigation & analysis
func bake_navigation() -> void:
	nav_map = get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(nav_map, 0.15)
	NavigationServer3D.map_set_cell_height(nav_map, 0.1)
	var nm := NavigationMesh.new()
	nm.cell_size = 0.15
	nm.cell_height = 0.1
	nm.agent_radius = 0.45
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.3
	nm.agent_max_slope = 40.0
	nm.region_min_size = 4.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = LAYER_WORLD
	nm.filter_baking_aabb = AABB(Vector3(outdoor.position.x, -1, outdoor.position.y), Vector3(outdoor.size.x, 12, outdoor.size.y))
	nav.navigation_mesh = nm
	nav.bake_navigation_mesh(false)


func nav_point(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(nav_map, p)


func random_nav_point() -> Vector3:
	return NavigationServer3D.map_get_random_point(nav_map, 1, false)


func random_point_in_room(i: int) -> Vector3:
	var r: Rect2 = rooms[i].rect.grow(-0.8)
	var p := Vector3(randf_range(r.position.x, r.end.x), 0, randf_range(r.position.y, r.end.y))
	return nav_point(p)


func room_at(p: Vector3) -> int:
	for i in rooms.size():
		if rooms[i].rect.has_point(Vector2(p.x, p.z)):
			return i
	return -1


func room_name_at(p: Vector3) -> String:
	var i := room_at(p)
	return rooms[i].name if i >= 0 else "Outside"


## Must run after physics has stepped once (shapes registered).
func analyze() -> void:
	var space := get_world_3d().direct_space_state
	# coin points: random nav points, spread out
	coin_points.clear()
	var tries := 0
	while coin_points.size() < 70 and tries < 800:
		tries += 1
		var p := random_nav_point()
		var ok := true
		for q in coin_points:
			if q.distance_squared_to(p) < 9.0:
				ok = false
				break
		if ok:
			coin_points.append(p + Vector3(0, 0.75, 0))
	# hide spots: probe for close backdrops
	hide_spots.clear()
	var dirs := []
	for i in 8:
		var a := TAU * i / 8.0
		dirs.append(Vector3(sin(a), 0, cos(a)))
	var areas: Array = []
	for r in rooms:
		areas.append([r.rect, 1.0])
	areas.append([outdoor, 1.6])
	for ar in areas:
		var rc: Rect2 = ar[0]
		var step: float = ar[1]
		var x := rc.position.x + 0.5
		while x < rc.end.x:
			var z := rc.position.y + 0.5
			while z < rc.end.y:
				var outside_area: bool = ar[1] > 1.0
				if outside_area and building.grow(0.5).has_point(Vector2(x, z)):
					z += step
					continue
				var p := Vector3(x, 0, z)
				var q := nav_point(p)
				if q.distance_to(p) < 0.35:
					_probe_spot(space, q, dirs)
				z += step
			x += step
	# floor spots for "Flat" pose (rugs, grass)
	for i in 40:
		var p := random_nav_point()
		var hit := _ray(space, p + Vector3(0, 1.0, 0), p + Vector3(0, -0.5, 0))
		if hit.is_empty():
			continue
		_add_spot({"pos": p, "normal": Vector3.UP, "back_point": hit.position, "back_normal": hit.normal,
			"color": SurfaceLib.hit_color(hit), "surf": hit.collider.get_meta("surf", ""), "kind": "floor", "tall": false})


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	var rq := PhysicsRayQueryParameters3D.create(a, b, LAYER_WORLD | LAYER_DECOR)
	return space.intersect_ray(rq)


func _probe_spot(space: PhysicsDirectSpaceState3D, q: Vector3, dirs: Array) -> void:
	for d: Vector3 in dirs:
		var a := q + Vector3(0, 0.9, 0)
		var hit := _ray(space, a, a + d * 0.9)
		if hit.is_empty():
			continue
		if absf(hit.normal.y) > 0.5:
			continue
		var n: Vector3 = hit.normal
		var pos: Vector3 = hit.position + n * 0.42
		pos.y = q.y
		var hi := _ray(space, pos + Vector3(0, 1.6, 0), pos + Vector3(0, 1.6, 0) - n * 0.9)
		var tall := not hi.is_empty()
		var col := SurfaceLib.hit_color(hit)
		var surf: String = hit.collider.get_meta("surf", "")
		var kind := "wall" if surf != "" else "prop"
		_add_spot({"pos": pos, "normal": n, "back_point": hit.position, "back_normal": n, "color": col, "surf": surf, "kind": kind, "tall": tall})


func _add_spot(s: Dictionary) -> void:
	for o in hide_spots:
		if o.pos.distance_squared_to(s.pos) < 1.0:
			return
	var p: Vector3 = s.pos
	s["room"] = room_name_at(p)
	# how uniform is the backdrop: sample around the back point
	if s.surf != "":
		var avg := SurfaceLib.avg_color_at(s.surf, s.back_point, s.back_normal, 0.35)
		s["avg"] = avg
		s["busy"] = SurfaceLib.color_dist(avg, s.color)
	else:
		s["avg"] = s.color
		s["busy"] = 0.0
	hide_spots.append(s)
