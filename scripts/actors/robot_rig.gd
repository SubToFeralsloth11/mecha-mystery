class_name RobotRig
extends Node3D
## Visual robot: pivot hierarchy built from robot.glb, procedural animation,
## paint atlas (cylindrical projection in rest pose) and shatter-on-death.

const ROBOT_SCENE := preload("res://assets/models/robot.glb")
const PAINT_SHADER := preload("res://shaders/robot_paint.gdshader")
const ATLAS_W := 512
const ATLAS_H := 256

enum Pose { STAND, CROUCH, BALL, FLAT, SPREAD, STATUE, SIT, LEAN }
const POSE_NAMES := ["Stand", "Crouch", "Ball", "Flat", "Starfish", "Statue", "Sit", "Lean"]

# joint rest positions (model space, front +Z)
const JOINTS := {
	"hips": [Vector3(0, 0.95, 0), ""],
	"spine": [Vector3(0, 1.0, 0), "hips"],
	"neck": [Vector3(0, 1.52, 0), "spine"],
	"shoulder_l": [Vector3(0.27, 1.42, 0), "spine"],
	"elbow_l": [Vector3(0.30, 1.14, 0), "shoulder_l"],
	"wrist_l": [Vector3(0.31, 0.88, 0), "elbow_l"],
	"shoulder_r": [Vector3(-0.27, 1.42, 0), "spine"],
	"elbow_r": [Vector3(-0.30, 1.14, 0), "shoulder_r"],
	"wrist_r": [Vector3(-0.31, 0.88, 0), "elbow_r"],
	"hip_l": [Vector3(0.12, 0.95, 0), "hips"],
	"knee_l": [Vector3(0.12, 0.52, 0), "hip_l"],
	"ankle_l": [Vector3(0.12, 0.10, 0), "knee_l"],
	"hip_r": [Vector3(-0.12, 0.95, 0), "hips"],
	"knee_r": [Vector3(-0.12, 0.52, 0), "hip_r"],
	"ankle_r": [Vector3(-0.12, 0.10, 0), "knee_r"],
}
const PART_PIVOT := {
	"pelvis": "hips", "torso": "spine", "head": "neck", "visor": "neck", "eye_l": "neck", "eye_r": "neck", "antenna": "neck",
	"upper_arm_l": "shoulder_l", "lower_arm_l": "elbow_l", "hand_l": "wrist_l",
	"upper_arm_r": "shoulder_r", "lower_arm_r": "elbow_r", "hand_r": "wrist_r",
	"upper_leg_l": "hip_l", "lower_leg_l": "knee_l", "foot_l": "ankle_l",
	"upper_leg_r": "hip_r", "lower_leg_r": "knee_r", "foot_r": "ankle_r",
}
# atlas regions: [px rect, axis xz, y range, radius]
const REGIONS := {
	"core": [Rect2i(0, 0, 256, 256), Vector2(0, 0), Vector2(0.85, 1.97), 0.2],
	"arm_l": [Rect2i(256, 0, 64, 256), Vector2(0.29, 0), Vector2(0.76, 1.56), 0.07],
	"arm_r": [Rect2i(320, 0, 64, 256), Vector2(-0.29, 0), Vector2(0.76, 1.56), 0.07],
	"leg_l": [Rect2i(384, 0, 64, 256), Vector2(0.12, 0.02), Vector2(0.0, 1.03), 0.08],
	"leg_r": [Rect2i(448, 0, 64, 256), Vector2(-0.12, 0.02), Vector2(0.0, 1.03), 0.08],
}
const PART_REGION := {
	"pelvis": "core", "torso": "core", "head": "core", "antenna": "core",
	"upper_arm_l": "arm_l", "lower_arm_l": "arm_l", "hand_l": "arm_l",
	"upper_arm_r": "arm_r", "lower_arm_r": "arm_r", "hand_r": "arm_r",
	"upper_leg_l": "leg_l", "lower_leg_l": "leg_l", "foot_l": "leg_l",
	"upper_leg_r": "leg_r", "lower_leg_r": "leg_r", "foot_r": "leg_r",
}

var pivots := {}
var parts := {} # name -> MeshInstance3D
var part_mats := {} # name -> ShaderMaterial
var model_root: Node3D
var hand_attach: Node3D
var hat_attach: Node3D
var held: Node3D
var held_kind := ""
var hat_node: Node3D

var atlas: Image
var atlas_tex: ImageTexture
var atlas_dirty := false
var cells: Image # 32x16 averaged atlas
var cells_dirty := true
var cells_version := 0
var undo_stack: Array[Image] = []

# animation inputs (set by Actor)
var speed := 0.0
var sprinting := false
var grounded := true
var vel_y := 0.0
var crouch := 0.0
var pose: int = Pose.STAND
var aim := false
var aim_pitch := 0.0
var aim_dir := Vector3.FORWARD
var look_yaw := 0.0
var look_pitch := 0.0
var emote := ""
var emote_t := 0.0
var action := ""
var action_t := 10.0
var paint_hold := false
var anim_speed := 14.0

var _phase := 0.0
var _targets := {}
var _hips_y := 0.95
var _flash := 0.0
var _step_cb: Callable
var _last_step_sign := 0.0
var _paint_bodies: Array = []
var shattered := false


func _ready() -> void:
	_build()


func _build() -> void:
	model_root = Node3D.new()
	model_root.name = "Model"
	model_root.rotation.y = PI # model front (+Z) -> actor forward (-Z)
	add_child(model_root)
	for pname in JOINTS:
		var p := Node3D.new()
		p.name = pname
		pivots[pname] = p
	for pname in JOINTS:
		var info: Array = JOINTS[pname]
		var parent: Node3D = model_root if info[1] == "" else pivots[info[1]]
		var prest: Vector3 = Vector3.ZERO if info[1] == "" else JOINTS[info[1]][0]
		parent.add_child(pivots[pname])
		pivots[pname].position = info[0] - prest
		_targets[pname] = Vector3.ZERO
	var src := ROBOT_SCENE.instantiate()
	var meshes: Array = src.find_children("*", "MeshInstance3D", true, false)
	atlas = Image.create(ATLAS_W, ATLAS_H, false, Image.FORMAT_RGB8)
	atlas.fill(Color(0.94, 0.94, 0.94))
	atlas_tex = ImageTexture.create_from_image(atlas)
	for m: MeshInstance3D in meshes:
		var pname: String = m.name
		if not PART_PIVOT.has(pname):
			continue
		var piv: Node3D = pivots[PART_PIVOT[pname]]
		var rest: Vector3 = JOINTS[PART_PIVOT[pname]][0]
		m.get_parent().remove_child(m)
		piv.add_child(m)
		m.transform = Transform3D(Basis(), -rest)
		m.owner = null
		parts[pname] = m
		if PART_REGION.has(pname):
			var reg: Array = REGIONS[PART_REGION[pname]]
			var r: Rect2i = reg[0]
			var mat := ShaderMaterial.new()
			mat.shader = PAINT_SHADER
			mat.set_shader_parameter("paint_tex", atlas_tex)
			mat.set_shader_parameter("rect", Vector4(float(r.position.x) / ATLAS_W, float(r.position.y) / ATLAS_H, float(r.size.x) / ATLAS_W, float(r.size.y) / ATLAS_H))
			mat.set_shader_parameter("axis", reg[1])
			mat.set_shader_parameter("yrange", reg[2])
			m.material_override = mat
			part_mats[pname] = mat
	src.free()
	hand_attach = Node3D.new()
	hand_attach.name = "HandAttach"
	pivots["wrist_r"].add_child(hand_attach)
	hand_attach.position = Vector3(0, -0.09, 0.02)
	hat_attach = Node3D.new()
	hat_attach.name = "HatAttach"
	pivots["neck"].add_child(hat_attach)
	hat_attach.position = Vector3(0, 0.14, 0)
	_update_cells()


# ---------------------------------------------------------------- appearance
func set_scheme(c: Color) -> void:
	atlas.fill_rect(Rect2i(0, 0, 256, 256), c)
	var limb := c.darkened(0.22)
	atlas.fill_rect(Rect2i(256, 0, 256, 256), limb)
	# chest stripe for flair
	atlas.fill_rect(Rect2i(0, 120, 256, 10), c.lightened(0.35))
	atlas_dirty = true
	cells_dirty = true


func set_gloss(rough: float) -> void:
	for m in part_mats.values():
		m.set_shader_parameter("rough", rough)


func set_hat(path: String) -> void:
	if hat_node:
		hat_node.queue_free()
		hat_node = null
	if path == "":
		return
	var ps: PackedScene = load(path)
	if ps:
		hat_node = ps.instantiate()
		hat_attach.add_child(hat_node)


func hold(kind: String, tint := Color.WHITE, glow := 0.0) -> void:
	if held_kind == kind:
		return
	if held:
		held.queue_free()
		held = null
	held_kind = kind
	if kind == "":
		return
	var path := ""
	match kind:
		"knife": path = "res://assets/models/knife.glb"
		"gun": path = "res://assets/models/revolver.glb"
		"hammer": path = "res://assets/models/hammer.glb"
		"spray": path = "res://assets/models/spray_can.glb"
	var inst: Node3D = load(path).instantiate()
	held = Node3D.new()
	held.add_child(inst)
	hand_attach.add_child(held)
	match kind:
		"knife": inst.rotation_degrees = Vector3(90, 0, 0)
		"hammer":
			inst.rotation_degrees = Vector3(90, 0, 0)
			inst.position = Vector3(0, 0, -0.12)
		"spray": inst.position = Vector3(0, -0.02, 0.0)
	if kind == "knife" or kind == "gun":
		_tint_item(inst, kind, tint, glow)


func _tint_item(root: Node, kind: String, tint: Color, glow: float) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var key: String = m.name
		var is_main := (kind == "knife" and key == "blade") or (kind == "gun" and key in ["frame", "barrel", "cylinder", "top_rib", "under_lug"])
		if not is_main:
			continue
		var sm := StandardMaterial3D.new()
		sm.albedo_color = tint
		sm.metallic = 0.85
		sm.roughness = 0.25
		if glow > 0.0:
			sm.emission_enabled = true
			sm.emission = tint
			sm.emission_energy_multiplier = glow
		m.material_override = sm


func flash(c: Color, amount := 1.0) -> void:
	_flash = amount
	for m in part_mats.values():
		m.set_shader_parameter("flash_color", c)


func set_visible_body(v: bool) -> void:
	model_root.visible = v


# ---------------------------------------------------------------- paint atlas
func _region_of_part(pname: String) -> String:
	return PART_REGION.get(pname, "")


func rest_to_atlas(region: String, rest: Vector3) -> Vector2:
	var reg: Array = REGIONS[region]
	var r: Rect2i = reg[0]
	var ax: Vector2 = reg[1]
	var yr: Vector2 = reg[2]
	var d := Vector2(rest.x - ax.x, rest.z - ax.y)
	var u := atan2(d.x, d.y) / TAU + 0.5
	var v := clampf((rest.y - yr.x) / (yr.y - yr.x), 0.0, 1.0)
	return Vector2(r.position.x + u * r.size.x, r.position.y + (1.0 - v) * r.size.y)


func atlas_to_rest(region: String, px: float, py: float) -> Vector3:
	var reg: Array = REGIONS[region]
	var r: Rect2i = reg[0]
	var ax: Vector2 = reg[1]
	var yr: Vector2 = reg[2]
	var u := (px - r.position.x) / r.size.x
	var v := 1.0 - (py - r.position.y) / r.size.y
	var ang := (u - 0.5) * TAU
	var y := yr.x + v * (yr.y - yr.x)
	var rad: float = reg[3]
	if region == "core":
		rad = 0.15 if y < 1.02 else (0.2 if y < 1.52 else 0.2)
	return Vector3(ax.x + sin(ang) * rad, y, ax.y + cos(ang) * rad)


func part_for_rest(region: String, y: float) -> String:
	match region:
		"core":
			return "pelvis" if y < 1.0 else ("torso" if y < 1.52 else "head")
		"arm_l", "arm_r":
			var s := region.right(1)
			return ("upper_arm_" if y > 1.14 else ("lower_arm_" if y > 0.88 else "hand_")) + s
		"leg_l", "leg_r":
			var s := region.right(1)
			return ("upper_leg_" if y > 0.52 else ("lower_leg_" if y > 0.1 else "foot_")) + s
	return "torso"


func world_to_rest(world: Vector3, pname: String) -> Vector3:
	var m: MeshInstance3D = parts[pname]
	return m.global_transform.affine_inverse() * world


func rest_to_world(rest: Vector3, pname: String) -> Vector3:
	var m: MeshInstance3D = parts[pname]
	return m.global_transform * rest


func color_at_world(world: Vector3, collider: Object) -> Color:
	var pname: String = collider.get_meta("part", "torso")
	var reg := _region_of_part(pname)
	if reg == "":
		return Color(0.1, 0.1, 0.1)
	var px := rest_to_atlas(reg, world_to_rest(world, pname))
	return atlas.get_pixel(clampi(int(px.x), 0, ATLAS_W - 1), clampi(int(px.y), 0, ATLAS_H - 1))


func push_undo() -> void:
	undo_stack.append(atlas.duplicate())
	if undo_stack.size() > 12:
		undo_stack.pop_front()


func undo() -> bool:
	if undo_stack.is_empty():
		return false
	atlas = undo_stack.pop_back()
	atlas_dirty = true
	cells_dirty = true
	return true


## Paint a dab where `world` lies on part `pname`. radius in meters.
## mode: "brush" soft round, "spray" speckled with jitter.
func paint_dab(world: Vector3, pname: String, c: Color, radius: float, mode := "brush", opacity := 1.0) -> void:
	var reg := _region_of_part(pname)
	if reg == "":
		return
	var rinfo: Array = REGIONS[reg]
	var r: Rect2i = rinfo[0]
	var yr: Vector2 = rinfo[2]
	var center := rest_to_atlas(reg, world_to_rest(world, pname))
	var circ: float = TAU * float(rinfo[3])
	var rx := maxf(1.0, radius * r.size.x / circ)
	var ry := maxf(1.0, radius * r.size.y / (yr.y - yr.x))
	var x0 := int(floor(center.x - rx))
	var x1 := int(ceil(center.x + rx))
	var y0 := maxi(int(floor(center.y - ry)), r.position.y)
	var y1 := mini(int(ceil(center.y + ry)), r.end.y - 1)
	for y in range(y0, y1 + 1):
		var dy := (y - center.y) / ry
		for x in range(x0, x1 + 1):
			var dx := (x - center.x) / rx
			var d2 := dx * dx + dy * dy
			if d2 > 1.0:
				continue
			var a := opacity * clampf((1.0 - d2) * 2.5, 0.0, 1.0)
			var col := c
			if mode == "spray":
				if randf() > 0.45:
					continue
				var j := randf_range(-0.07, 0.07)
				col = Color(clampf(c.r + j, 0, 1), clampf(c.g + j, 0, 1), clampf(c.b + j, 0, 1))
				a *= randf_range(0.5, 1.0)
			# wrap horizontally inside the region
			var wx := r.position.x + posmod(x - r.position.x, r.size.x)
			if a >= 0.99:
				atlas.set_pixel(wx, y, col)
			else:
				atlas.set_pixel(wx, y, atlas.get_pixel(wx, y).lerp(col, a))
	atlas_dirty = true
	cells_dirty = true


func fill_part(pname: String, c: Color) -> void:
	var reg := _region_of_part(pname)
	if reg == "":
		return
	var r: Rect2i = REGIONS[reg][0]
	var yr: Vector2 = REGIONS[reg][2]
	# fill only the vertical band of this part
	var lo := 0.0
	var hi := 3.0
	match pname:
		"pelvis": hi = 1.0
		"torso":
			lo = 1.0
			hi = 1.52
		"head", "antenna": lo = 1.52
		_:
			if pname.begins_with("upper_arm"): lo = 1.14
			elif pname.begins_with("lower_arm"):
				lo = 0.88
				hi = 1.14
			elif pname.begins_with("hand"): hi = 0.88
			elif pname.begins_with("upper_leg"): lo = 0.52
			elif pname.begins_with("lower_leg"):
				lo = 0.1
				hi = 0.52
			elif pname.begins_with("foot"): hi = 0.1
	var top := r.position.y + int((1.0 - clampf((hi - yr.x) / (yr.y - yr.x), 0, 1)) * r.size.y)
	var bot := r.position.y + int((1.0 - clampf((lo - yr.x) / (yr.y - yr.x), 0, 1)) * r.size.y)
	atlas.fill_rect(Rect2i(r.position.x, top, r.size.x, maxi(1, bot - top)), c)
	atlas_dirty = true
	cells_dirty = true


func fill_all(c: Color) -> void:
	atlas.fill(c)
	atlas_dirty = true
	cells_dirty = true


func fill_block(x: int, y: int, size: int, c: Color) -> void:
	atlas.fill_rect(Rect2i(x, y, size, size), c)
	atlas_dirty = true
	cells_dirty = true


func _update_cells() -> void:
	cells = atlas.duplicate()
	cells.resize(32, 16, Image.INTERPOLATE_LANCZOS)
	cells_dirty = false
	cells_version += 1


## Average body colour seen from world direction `from_dir` (pointing from viewer to robot).
func visible_color(view_from: Vector3) -> Color:
	if cells_dirty:
		_update_cells()
	# direction from robot to viewer in model space
	var local := model_root.global_transform.affine_inverse() * view_from
	var ang := atan2(local.x, local.z) # angle of viewer around the vertical axis
	var acc := Color(0, 0, 0)
	var wsum := 0.0
	# core region: 16x16 cells, u index from angle
	for cx in 16:
		var u := (cx + 0.5) / 16.0
		var a := (u - 0.5) * TAU
		var facing := cos(a - ang)
		if facing <= 0.05:
			continue
		for cy in 16:
			acc += cells.get_pixel(cx, cy) * facing
			wsum += facing
	# limbs: whole region average, lower weight
	for lx in range(16, 32):
		for ly in 16:
			acc += cells.get_pixel(lx, ly) * 0.35
			wsum += 0.35
	return acc / maxf(wsum, 0.001)


## Colour variance across the visible body (used to judge "flat single colour" camo).
func paint_contrast() -> float:
	if cells_dirty:
		_update_cells()
	var lo := 9.0
	var hi := -9.0
	for cx in 16:
		for cy in 16:
			var l := cells.get_pixel(cx, cy).get_luminance()
			lo = minf(lo, l)
			hi = maxf(hi, l)
	return hi - lo


func enable_paint_colliders(on: bool) -> void:
	for b in _paint_bodies:
		if is_instance_valid(b):
			b.queue_free()
	_paint_bodies.clear()
	if not on:
		return
	for pname in parts:
		if not PART_REGION.has(pname):
			continue
		var m: MeshInstance3D = parts[pname]
		var sb := StaticBody3D.new()
		sb.collision_layer = 128
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = m.mesh.create_trimesh_shape()
		sb.add_child(cs)
		sb.set_meta("rig", self)
		sb.set_meta("part", pname)
		m.add_child(sb)
		_paint_bodies.append(sb)


# ---------------------------------------------------------------- animation
func set_step_callback(cb: Callable) -> void:
	_step_cb = cb


func play_action(a: String) -> void:
	action = a
	action_t = 0.0


func _physics_process(delta: float) -> void:
	if shattered:
		return
	if atlas_dirty:
		atlas_tex.update(atlas)
		atlas_dirty = false
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 2.0)
		for m in part_mats.values():
			m.set_shader_parameter("flash", _flash)
	action_t += delta
	emote_t += delta
	_animate(delta)



func _t(pname: String, v: Vector3) -> void:
	_targets[pname] = v


func _animate(delta: float) -> void:
	for k in _targets:
		_targets[k] = Vector3.ZERO
	var amp := clampf(speed / 4.0, 0.0, 1.0) * (0.85 if sprinting else 0.6)
	if speed > 0.15 and grounded:
		_phase += delta * speed * (2.1 if sprinting else 2.6)
	else:
		_phase = lerpf(_phase, round(_phase / PI) * PI, 1.0 - exp(-6.0 * delta))
	var s := sin(_phase)
	var hips_y := 0.95
	var hips_rot := Vector3.ZERO
	var hips_z := 0.0
	# --- base locomotion
	if pose == Pose.STAND or speed > 0.4:
		_t("hip_l", Vector3(-s * amp, 0, 0.02))
		_t("hip_r", Vector3(s * amp, 0, -0.02))
		_t("knee_l", Vector3(amp * (0.15 + 1.1 * maxf(0.0, -sin(_phase + 0.9))), 0, 0))
		_t("knee_r", Vector3(amp * (0.15 + 1.1 * maxf(0.0, sin(_phase + 0.9))), 0, 0))
		_t("ankle_l", Vector3(-amp * 0.3 * maxf(0.0, s), 0, 0))
		_t("ankle_r", Vector3(amp * 0.3 * maxf(0.0, s) * -1.0, 0, 0))
		_t("shoulder_l", Vector3(s * amp * 0.9, 0, 0.09))
		_t("shoulder_r", Vector3(-s * amp * 0.9, 0, -0.09))
		_t("elbow_l", Vector3(-0.2 - amp * 0.6, 0, 0))
		_t("elbow_r", Vector3(-0.2 - amp * 0.6, 0, 0))
		_t("spine", Vector3(0.05 + amp * (0.25 if sprinting else 0.12), s * 0.12 * amp, 0))
		hips_y += absf(cos(_phase)) * 0.05 * amp - 0.02 * amp
		# idle breathing
		if speed < 0.15:
			var b := sin(Time.get_ticks_msec() * 0.0025)
			_t("spine", Vector3(0.03 + b * 0.015, 0, 0))
			_t("shoulder_l", Vector3(0, 0, 0.08 + b * 0.02))
			_t("shoulder_r", Vector3(0, 0, -0.08 - b * 0.02))
			_t("elbow_l", Vector3(-0.15, 0, 0))
			_t("elbow_r", Vector3(-0.15, 0, 0))
	# --- crouch (also used while crouch-walking)
	if crouch > 0.01 and pose == Pose.STAND:
		var al := crouch * 0.95
		hips_y -= 0.85 * (1.0 - cos(al))
		_targets["hip_l"] += Vector3(-al, 0, 0)
		_targets["hip_r"] += Vector3(-al, 0, 0)
		_targets["knee_l"] += Vector3(al * 2.0, 0, 0)
		_targets["knee_r"] += Vector3(al * 2.0, 0, 0)
		_targets["ankle_l"] += Vector3(-al, 0, 0)
		_targets["ankle_r"] += Vector3(-al, 0, 0)
		_targets["spine"] += Vector3(al * 0.4, 0, 0)
	# --- airborne
	if not grounded:
		var up := clampf(vel_y / 5.0, -1.0, 1.0)
		_t("hip_l", Vector3(-0.7, 0, 0.05))
		_t("knee_l", Vector3(1.2, 0, 0))
		_t("hip_r", Vector3(-0.15 - up * 0.2, 0, -0.05))
		_t("knee_r", Vector3(0.5, 0, 0))
		_t("shoulder_l", Vector3(-0.3, 0, 0.5 + up * 0.3))
		_t("shoulder_r", Vector3(-0.3, 0, -0.5 - up * 0.3))
		_t("elbow_l", Vector3(-0.6, 0, 0))
		_t("elbow_r", Vector3(-0.6, 0, 0))
	# --- static hiding poses
	if speed <= 0.4 and pose != Pose.STAND:
		match pose:
			Pose.CROUCH:
				var al := 1.05
				hips_y -= 0.85 * (1.0 - cos(al))
				_t("hip_l", Vector3(-al, 0, 0.12))
				_t("hip_r", Vector3(-al, 0, -0.12))
				_t("knee_l", Vector3(al * 2.0, 0, 0))
				_t("knee_r", Vector3(al * 2.0, 0, 0))
				_t("ankle_l", Vector3(-al, 0, 0))
				_t("ankle_r", Vector3(-al, 0, 0))
				_t("spine", Vector3(0.45, 0, 0))
				_t("shoulder_l", Vector3(-0.7, 0, 0.1))
				_t("shoulder_r", Vector3(-0.7, 0, -0.1))
				_t("elbow_l", Vector3(-0.5, 0, 0))
				_t("elbow_r", Vector3(-0.5, 0, 0))
			Pose.BALL:
				var al := 1.3
				hips_y -= 0.85 * (1.0 - cos(al))
				_t("hip_l", Vector3(-al - 0.25, 0, 0.05))
				_t("hip_r", Vector3(-al - 0.25, 0, -0.05))
				_t("knee_l", Vector3(al * 2.0 + 0.2, 0, 0))
				_t("knee_r", Vector3(al * 2.0 + 0.2, 0, 0))
				_t("ankle_l", Vector3(-al, 0, 0))
				_t("ankle_r", Vector3(-al, 0, 0))
				_t("spine", Vector3(1.0, 0, 0))
				_t("neck", Vector3(0.6, 0, 0))
				_t("shoulder_l", Vector3(-1.1, 0.2, -0.15))
				_t("shoulder_r", Vector3(-1.1, -0.2, 0.15))
				_t("elbow_l", Vector3(-1.2, 0, 0))
				_t("elbow_r", Vector3(-1.2, 0, 0))
			Pose.FLAT:
				hips_y = 0.2
				hips_rot = Vector3(PI * 0.5, 0, 0)
				hips_z = 0.0
				_t("neck", Vector3(-0.55, 0, 0))
				_t("shoulder_l", Vector3(0.05, 0, 0.15))
				_t("shoulder_r", Vector3(0.05, 0, -0.15))
				_t("ankle_l", Vector3(0.9, 0, 0))
				_t("ankle_r", Vector3(0.9, 0, 0))
			Pose.SPREAD:
				_t("shoulder_l", Vector3(0, 0, 1.35))
				_t("shoulder_r", Vector3(0, 0, -1.35))
				_t("elbow_l", Vector3(0, 0, 0.15))
				_t("elbow_r", Vector3(0, 0, -0.15))
				_t("hip_l", Vector3(0, 0, 0.28))
				_t("hip_r", Vector3(0, 0, -0.28))
				_t("ankle_l", Vector3(0, 0, -0.28))
				_t("ankle_r", Vector3(0, 0, 0.28))
			Pose.STATUE:
				_t("shoulder_r", Vector3(-2.7, 0, -0.15))
				_t("elbow_r", Vector3(-0.2, 0, 0))
				_t("shoulder_l", Vector3(-0.2, 0, 0.55))
				_t("elbow_l", Vector3(-1.6, 0.5, 0))
				_t("hip_l", Vector3(-0.35, 0, 0.05))
				_t("knee_l", Vector3(0.5, 0, 0))
				_t("neck", Vector3(-0.25, 0.3, 0))
				_t("spine", Vector3(-0.05, 0.15, 0))
			Pose.SIT:
				hips_y = 0.22
				_t("hip_l", Vector3(-1.45, 0, 0.12))
				_t("hip_r", Vector3(-1.45, 0, -0.12))
				_t("knee_l", Vector3(0.25, 0, 0))
				_t("knee_r", Vector3(0.25, 0, 0))
				_t("ankle_l", Vector3(-0.3, 0, 0))
				_t("ankle_r", Vector3(-0.3, 0, 0))
				_t("spine", Vector3(-0.12, 0, 0))
				_t("shoulder_l", Vector3(-0.55, 0, 0.1))
				_t("shoulder_r", Vector3(-0.55, 0, -0.1))
				_t("elbow_l", Vector3(-0.6, 0, 0))
				_t("elbow_r", Vector3(-0.6, 0, 0))
				_t("neck", Vector3(0.3, 0, 0))
			Pose.LEAN:
				_t("spine", Vector3(-0.08, 0.1, 0.06))
				_t("shoulder_l", Vector3(-0.75, -0.6, -0.2))
				_t("elbow_l", Vector3(-1.7, 0, 0))
				_t("shoulder_r", Vector3(-0.75, 0.6, 0.2))
				_t("elbow_r", Vector3(-1.7, 0, 0))
				_t("hip_l", Vector3(-0.1, 0, 0.06))
				_t("hip_r", Vector3(0.05, 0, -0.03))
				_t("knee_l", Vector3(0.25, 0, 0))
				_t("neck", Vector3(0.1, -0.2, 0))
	# --- right arm: held item
	match held_kind:
		"gun":
			if aim:
				_t("shoulder_r", Vector3(-PI * 0.5 - aim_pitch, 0.15, -0.05))
				_t("elbow_r", Vector3(-0.05, 0, 0))
				_t("spine", _targets["spine"] + Vector3(0, -0.15, 0))
			else:
				_t("shoulder_r", Vector3(-0.35 + _targets["shoulder_r"].x * 0.3, 0, -0.1))
				_t("elbow_r", Vector3(-0.9, 0, 0))
		"knife":
			_t("shoulder_r", Vector3(-0.55 + _targets["shoulder_r"].x * 0.3, 0, -0.15))
			_t("elbow_r", Vector3(-1.0, 0, 0))
		"hammer":
			_t("shoulder_r", Vector3(-0.5 + _targets["shoulder_r"].x * 0.3, 0, -0.18))
			_t("elbow_r", Vector3(-1.25, 0, 0))
		"spray":
			_t("shoulder_r", Vector3(-1.1, 0.5, -0.1))
			_t("elbow_r", Vector3(-0.8, 0, 0))
	# --- one-shot actions
	if action != "":
		var t := action_t
		match action:
			"stab":
				if t < 0.12:
					_t("shoulder_r", Vector3(-2.4, 0.3, -0.3))
					_t("elbow_r", Vector3(-1.4, 0, 0))
				elif t < 0.4:
					_t("shoulder_r", Vector3(-1.2, -0.3, -0.05))
					_t("elbow_r", Vector3(-0.1, 0, 0))
					_targets["spine"] += Vector3(0.3, -0.35, 0)
				else:
					action = ""
			"throw":
				if t < 0.18:
					_t("shoulder_r", Vector3(-2.9, 0, -0.2))
					_t("elbow_r", Vector3(-1.6, 0, 0))
					_targets["spine"] += Vector3(-0.15, 0.3, 0)
				elif t < 0.45:
					_t("shoulder_r", Vector3(-1.3, 0, -0.1))
					_t("elbow_r", Vector3(-0.1, 0, 0))
					_targets["spine"] += Vector3(0.3, -0.3, 0)
				else:
					action = ""
			"shoot":
				if t < 0.12:
					_t("shoulder_r", Vector3(-PI * 0.5 - aim_pitch - 0.45, 0.15, -0.05))
				elif t > 0.3:
					action = ""
			"swing":
				if t < 0.12:
					_t("shoulder_r", Vector3(-2.8, 0.2, -0.3))
					_t("elbow_r", Vector3(-1.2, 0, 0))
					_targets["spine"] += Vector3(-0.2, 0.2, 0)
				elif t < 0.42:
					_t("shoulder_r", Vector3(-0.6, -0.2, -0.05))
					_t("elbow_r", Vector3(-0.1, 0, 0))
					_targets["spine"] += Vector3(0.45, -0.2, 0)
				else:
					action = ""
			"spray":
				_t("shoulder_r", Vector3(-1.4 + sin(t * 18.0) * 0.15, 0.4, -0.1))
				if t > 0.3:
					action = ""
			"taunt":
				_t("shoulder_l", Vector3(-0.2, 0, 2.6 + sin(t * 14.0) * 0.4))
				_t("shoulder_r", Vector3(-0.2, 0, -2.6 - sin(t * 14.0) * 0.4))
				hips_y += absf(sin(t * 10.0)) * 0.08
				if t > 1.2:
					action = ""
			"wave":
				_t("shoulder_r", Vector3(0, 0, -2.5))
				_t("elbow_r", Vector3(0, 0, -0.4 + sin(t * 12.0) * 0.5))
				if t > 1.4:
					action = ""
			"flinch":
				_targets["spine"] += Vector3(-0.35, 0, 0)
				_t("neck", Vector3(-0.3, 0, 0))
				if t > 0.35:
					action = ""
	# --- head look (overrides neck yaw/pitch additively)
	_targets["neck"] += Vector3(-clampf(look_pitch, -0.7, 0.8), clampf(look_yaw, -1.2, 1.2) * 0.75, 0)
	_targets["spine"] += Vector3(0, clampf(look_yaw, -1.2, 1.2) * 0.2, 0)
	# --- apply with smoothing
	var k := 1.0 - exp(-anim_speed * delta)
	var kf := 1.0 - exp(-26.0 * delta)
	for pname in _targets:
		var p: Node3D = pivots[pname]
		var kk := kf if (action != "" and pname.ends_with("_r")) else k
		p.rotation = p.rotation.lerp(_targets[pname], kk)
	var hp: Node3D = pivots["hips"]
	_hips_y = lerpf(_hips_y, hips_y, k)
	hp.position = Vector3(0, _hips_y, hips_z)
	hp.rotation = hp.rotation.lerp(hips_rot, k)
	# footstep events
	if grounded and speed > 0.8:
		var sg := signf(s)
		if sg != _last_step_sign and _step_cb.is_valid():
			_step_cb.call()
		_last_step_sign = sg
	# item aim orientation (gun/knife follow the aim when aiming)
	if held and held_kind == "gun" and aim:
		held.global_basis = Basis.looking_at(aim_dir, Vector3.UP, true)
	elif held:
		held.rotation = Vector3.ZERO


# ---------------------------------------------------------------- death
## Breaks the robot into rigid pieces parented to `world`.
func shatter(world: Node, impulse: Vector3) -> void:
	shattered = true
	var groups := {}
	for pname in parts:
		var key: String = PART_PIVOT[pname] if pname in ["visor", "eye_l", "eye_r", "antenna", "head"] else pname
		if not groups.has(key):
			groups[key] = []
		groups[key].append(parts[pname])
	var center := global_position + Vector3(0, 1.0, 0)
	for key in groups:
		var arr: Array = groups[key]
		var first: MeshInstance3D = arr[0]
		var aabb := first.get_aabb()
		var rb := RigidBody3D.new()
		rb.collision_layer = 4
		rb.collision_mask = 1 | 4
		rb.mass = 2.0
		world.add_child(rb)
		var gt := first.global_transform
		var c := gt * aabb.get_center()
		rb.global_position = c
		for m: MeshInstance3D in arr:
			var mi := MeshInstance3D.new()
			mi.mesh = m.mesh
			mi.material_override = m.material_override
			rb.add_child(mi)
			mi.global_transform = m.global_transform
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (aabb.size * 0.85).max(Vector3(0.06, 0.06, 0.06))
		cs.shape = bs
		rb.add_child(cs)
		cs.global_transform = Transform3D(gt.basis, c)
		var out := (c - center).normalized()
		rb.apply_central_impulse((out * randf_range(1.5, 3.5) + impulse + Vector3(0, randf_range(1.0, 3.0), 0)) * rb.mass * 0.6)
		rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		rb.set_meta("debris", true)
		var tw := rb.create_tween()
		tw.tween_interval(7.0)
		tw.tween_callback(func(): rb.freeze = true)
	if hat_node:
		hat_node.visible = false
	if held:
		held.visible = false
	model_root.visible = false
	return
