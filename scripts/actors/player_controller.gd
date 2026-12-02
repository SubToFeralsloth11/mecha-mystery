class_name PlayerController
extends Node
## Local human input (keyboard/mouse or touch) -> Actor inputs + match actions.

var actor: Actor
var cam: CameraRig
var game_match: Node
var enabled := true
var paint_mode := false
var _touch_btn_prev := {}

const ACTIONS := ["primary", "secondary", "throw", "toggle_weapon", "paint_mode", "eyedrop", "pose_next", "taunt", "pulse", "undo", "chat_emote"]


func _ready() -> void:
	set_process_unhandled_input(true)


func capture_mouse(on: bool) -> void:
	if Game.use_touch() or Game.is_headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or cam == null:
		return
	# touch: emulated mouse events are UI-only; TouchControls drives gameplay
	if Game.use_touch() and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventMouseMotion:
		var sens: float = 0.0026 * Game.settings.sensitivity
		var inv := -1.0 if Game.settings.invert_y else 1.0
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			cam.rotate_by(event.relative.x * sens, event.relative.y * sens * inv)
		elif paint_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			cam.rotate_by(event.relative.x * sens * 1.6, event.relative.y * sens * 1.6)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if paint_mode:
				game_match.player_action("brush_bigger", true)
			else:
				cam.zoom(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if paint_mode:
				game_match.player_action("brush_smaller", true)
			else:
				cam.zoom(1)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not paint_mode and not Game.use_touch():
			capture_mouse(true)
			get_viewport().set_input_as_handled()
			return
	for a in ACTIONS:
		if event.is_action_pressed(a):
			if paint_mode and a == "primary" or paint_mode and a == "secondary":
				continue
			game_match.player_action(a, true)
		elif event.is_action_released(a):
			game_match.player_action(a, false)


func _physics_process(_delta: float) -> void:
	if actor == null or not is_instance_valid(actor) or cam == null:
		return
	if not enabled or not actor.alive:
		actor.move_dir = Vector3.ZERO
		return
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	if Game.touch_move.length() > 0.05:
		iv = Game.touch_move
	if paint_mode:
		iv = Vector2.ZERO
	var dir := cam.flat_right() * iv.x + cam.flat_forward() * iv.y
	actor.move_dir = dir
	actor.want_sprint = Input.is_action_pressed("sprint") or Game.touch_buttons.get("sprint", false)
	actor.want_crouch = Input.is_action_pressed("crouch") or Game.touch_buttons.get("crouch", false)
	if Input.is_action_just_pressed("jump") or _touch_edge("jump"):
		actor.want_jump = true
	# touch action buttons -> match actions
	for a in ["primary", "secondary", "throw", "toggle_weapon", "paint_mode", "eyedrop", "pose_next", "taunt", "pulse", "undo"]:
		var now: bool = Game.touch_buttons.get(a, false)
		var before: bool = _touch_btn_prev.get(a, false)
		if now != before:
			game_match.player_action(a, now)
		_touch_btn_prev[a] = now
	_touch_btn_prev["jump"] = Game.touch_buttons.get("jump", false)


func _touch_edge(a: String) -> bool:
	var now: bool = Game.touch_buttons.get(a, false)
	var before: bool = _touch_btn_prev.get(a, false)
	return now and not before


func _process(delta: float) -> void:
	if cam and Game.touch_look.length() > 0.0:
		var sens: float = 0.0045 * Game.settings.sensitivity
		cam.rotate_by(Game.touch_look.x * sens, Game.touch_look.y * sens)
		Game.touch_look = Vector2.ZERO
