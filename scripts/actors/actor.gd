class_name Actor
extends CharacterBody3D
## A robot player (human or bot). Controllers write the input fields; Actor moves and animates.

signal died(actor: Actor, killer: Actor, cause: String)

const WALK := 4.4
const SPRINT := 6.7
const CROUCH_SPEED := 2.3
const JUMP_V := 5.8
const GRAVITY := 17.0

var display_name := "Robot"
var is_player := false
var alive := true
var role := ""
var body_color := Color.WHITE
var rig: RobotRig
var brain: Node
var game_match: Node
var nametag: Label3D

# controller inputs
var move_dir := Vector3.ZERO
var want_sprint := false
var want_crouch := false
var want_jump := false
var face_dir: Variant = null # Vector3 or null
var look_point: Variant = null # Vector3 or null
var frozen := false
var speed_mult := 1.0

var stamina := 1.0
var _crouch := 0.0
var _was_grounded := true
var _air_time := 0.0
var last_moved_time := 0.0
var still_time := 0.0
var data := {} # mode-specific per-actor state


func setup(n: String, col: Color, player := false) -> void:
	display_name = n
	body_color = col
	is_player = player
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	rig = RobotRig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.set_scheme(col)
	rig.set_step_callback(_on_step)
	nametag = Label3D.new()
	nametag.text = n
	nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nametag.position.y = 2.25
	nametag.font_size = 44
	nametag.pixel_size = 0.004
	nametag.outline_size = 12
	nametag.modulate = Color(1, 1, 1, 0.92)
	nametag.no_depth_test = false
	nametag.fixed_size = false
	add_child(nametag)
	if player:
		nametag.visible = false


const POSE_HEIGHT := [1.0, 0.62, 0.45, 0.2, 1.0, 1.0, 0.45, 1.0] # body centre per RobotRig.Pose


func _pose_scale() -> float:
	if rig == null or rig.speed > 0.4:
		return 1.0
	return POSE_HEIGHT[rig.pose]


func eye_pos() -> Vector3:
	var ps := _pose_scale()
	return global_position + Vector3(0, (1.6 - _crouch * 0.45) * (ps if ps < 1.0 else 1.0) + (0.15 if ps < 1.0 else 0.0), 0)


func center_pos() -> Vector3:
	return global_position + Vector3(0, (1.0 - _crouch * 0.3) * _pose_scale(), 0)


func forward() -> Vector3:
	return -global_basis.z


func hspeed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _physics_process(delta: float) -> void:
	if not alive:
		return
	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= GRAVITY * delta
		_air_time += delta
	else:
		_air_time = 0.0
	var md := move_dir
	md.y = 0.0
	if md.length() > 1.0:
		md = md.normalized()
	if frozen:
		md = Vector3.ZERO
	var crouching := want_crouch and not frozen
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * 5.0)
	var sprinting := want_sprint and md.length() > 0.3 and not crouching and stamina > 0.05
	if sprinting:
		stamina = maxf(0.0, stamina - delta * 0.16)
	else:
		stamina = minf(1.0, stamina + delta * (0.22 if md.length() < 0.1 else 0.12))
	var spd := (SPRINT if sprinting else (CROUCH_SPEED if crouching else WALK)) * speed_mult
	var target := md * spd
	var accel := 38.0 if on_floor else 9.0
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = hv.move_toward(target, accel * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	if want_jump and on_floor and not frozen:
		velocity.y = JUMP_V
		Sfx.play3d("jump", global_position, -8.0 if not is_player else -4.0)
	want_jump = false
	move_and_slide()
	var grounded_now := is_on_floor()
	if grounded_now and not _was_grounded and velocity.y <= 0.1:
		Sfx.play3d("land", global_position, -10.0 if not is_player else -6.0)
	_was_grounded = grounded_now
	# facing
	var want_face: Vector3
	if face_dir != null:
		want_face = face_dir
	elif hv.length() > 0.5:
		want_face = hv
	if want_face != Vector3.ZERO:
		want_face.y = 0
		if want_face.length() > 0.01:
			var yaw := atan2(-want_face.x, -want_face.z)
			rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-12.0 * delta))
	# movement bookkeeping (chameleon detection uses this)
	if hspeed() > 0.25 or not grounded_now:
		last_moved_time = Time.get_ticks_msec() / 1000.0
		still_time = 0.0
	else:
		still_time += delta
	# feed the rig
	rig.speed = hspeed()
	rig.sprinting = sprinting
	rig.grounded = grounded_now or _air_time < 0.12
	rig.vel_y = velocity.y
	rig.crouch = _crouch
	if look_point != null:
		var lp: Vector3 = look_point
		var local := rig.model_root.global_transform.affine_inverse() * lp - Vector3(0, 1.55, 0)
		rig.look_yaw = lerpf(rig.look_yaw, atan2(local.x, local.z), 1.0 - exp(-8.0 * delta))
		rig.look_pitch = lerpf(rig.look_pitch, atan2(local.y, Vector2(local.x, local.z).length()), 1.0 - exp(-8.0 * delta))
	else:
		rig.look_yaw = lerpf(rig.look_yaw, 0.0, 1.0 - exp(-5.0 * delta))
		rig.look_pitch = lerpf(rig.look_pitch, 0.0, 1.0 - exp(-5.0 * delta))


func _on_step() -> void:
	var vol := -14.0 if not is_player else -9.0
	if rig.sprinting:
		vol += 3.0
	if _crouch > 0.5:
		vol -= 8.0
	Sfx.play3d("step_%d" % (randi() % 4), global_position, vol, 0.12)


func set_pose(p: int) -> void:
	rig.pose = p


func kill(killer: Actor, cause: String, impulse := Vector3.ZERO) -> void:
	if not alive:
		return
	alive = false
	velocity = Vector3.ZERO
	collision_layer = 0
	nametag.visible = false
	Sfx.play3d("robot_break", center_pos(), 0.0, 0.1)
	rig.shatter(get_parent(), impulse)
	died.emit(self, killer, cause)


func revive_at(pos: Vector3) -> void:
	alive = true
	global_position = pos
	velocity = Vector3.ZERO
	collision_layer = 2
