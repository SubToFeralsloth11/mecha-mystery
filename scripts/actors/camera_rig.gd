class_name CameraRig
extends Node3D
## Third-person orbit camera. Runs in _process on the interpolated target transform
## (physics interpolation on) so it stays smooth at any frame rate, including web.

var target: Actor
var yaw := 0.0
var pitch := -0.2
var distance := 4.2
var aim := false
var paint_mode := false
var shake := 0.0
var arm: SpringArm3D
var cam: Camera3D
var _focus := Vector3.ZERO
var _dist_cur := 4.2
var _shoulder := 0.0
var _paint_zoom := 2.4


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm = SpringArm3D.new()
	arm.collision_mask = 1
	arm.margin = 0.15
	var sph := SphereShape3D.new()
	sph.radius = 0.22
	arm.shape = sph
	add_child(arm)
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.near = 0.05
	cam.far = 220.0
	arm.add_child(cam)
	cam.make_current()
	apply_settings()
	Game.settings_changed.connect(apply_settings)


func apply_settings() -> void:
	cam.fov = Game.settings.fov


func set_target(a: Actor) -> void:
	target = a
	if a:
		_focus = a.global_position + Vector3(0, 1.55, 0)
		arm.clear_excluded_objects()
		arm.add_excluded_object(a.get_rid())


func rotate_by(dx: float, dy: float) -> void:
	yaw -= dx
	pitch = clampf(pitch - dy, -1.35, 1.1)


func zoom(d: float) -> void:
	if paint_mode:
		_paint_zoom = clampf(_paint_zoom + d * 0.3, 1.0, 4.0)
	else:
		distance = clampf(distance + d * 0.5, 1.6, 8.0)


func look_dir() -> Vector3:
	return -cam.global_basis.z


func flat_forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func flat_right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


## Ray from camera through the screen centre: returns the aim point (first hit within 80 m).
func aim_point(mask: int, exclude: Array = []) -> Vector3:
	var from := cam.global_position
	var to := from + look_dir() * 80.0
	var rq := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(rq)
	return hit.position if not hit.is_empty() else to


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var tpos := target.get_global_transform_interpolated().origin
	var h := 1.55
	if paint_mode:
		h = 1.0
	elif target.rig and target.rig.pose == RobotRig.Pose.FLAT:
		h = 0.6
	elif target.rig and target.rig.crouch > 0.5:
		h = 1.1
	var want := tpos + Vector3(0, h, 0)
	_focus = _focus.lerp(want, 1.0 - exp(-18.0 * delta))
	var want_dist := _paint_zoom if paint_mode else (2.3 if aim else distance)
	_dist_cur = lerpf(_dist_cur, want_dist, 1.0 - exp(-10.0 * delta))
	_shoulder = lerpf(_shoulder, 0.75 if aim else 0.35 if not paint_mode else 0.0, 1.0 - exp(-10.0 * delta))
	global_position = _focus
	rotation = Vector3(pitch, yaw, 0)
	arm.spring_length = _dist_cur
	arm.position = Vector3(_shoulder, 0, 0)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 2.5)
		var s := shake * shake * 0.12
		cam.h_offset = randf_range(-s, s)
		cam.v_offset = randf_range(-s, s)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	Sfx.listener_pos = cam.global_position
