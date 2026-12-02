class_name TouchControls
extends Control
## Multi-touch controls: left virtual stick, right-side camera drag, context buttons.
## Works on raw ScreenTouch/ScreenDrag so several fingers work at once.

var hud: Hud
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _look_id := -1
var _paint_id := -1
var _btn_touch := {} # touch index -> button id
var buttons := [] # {id, label, pos (anchor-relative), r}
var paint_mode := false
var sprint_toggle := false
const STICK_R := 90.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_paint_mode(on: bool) -> void:
	paint_mode = on
	_stick_id = -1
	Game.touch_move = Vector2.ZERO


func _button_layout() -> Array:
	var gm := hud.game_match
	var p := gm.player
	var w := size.x
	var h := size.y
	var out := []
	var R := 50.0
	var base := Vector2(w - 90, h - 110)
	if paint_mode:
		out.append({"id": "eyedrop", "label": "PICK", "pos": Vector2(90, h - 300), "r": R})
		out.append({"id": "undo", "label": "UNDO", "pos": Vector2(90, h - 180), "r": R})
		return out
	if p == null or not p.alive:
		out.append({"id": "spectate", "label": "NEXT", "pos": base, "r": R})
		return out
	out.append({"id": "jump", "label": "JUMP", "pos": base, "r": R + 6})
	out.append({"id": "sprint", "label": "RUN" if not sprint_toggle else "WALK", "pos": base + Vector2(-125, 30), "r": R - 8})
	out.append({"id": "crouch", "label": "DUCK", "pos": base + Vector2(-20, -125), "r": R - 10})
	if gm is MurderMatch:
		if p.role == "murderer":
			out.append({"id": "primary", "label": "STAB", "pos": base + Vector2(-125, -95), "r": R})
			out.append({"id": "throw", "label": "THROW", "pos": base + Vector2(-230, -30), "r": R - 6})
			out.append({"id": "toggle_weapon", "label": "KNIFE", "pos": base + Vector2(-110, -215), "r": R - 12})
		elif p.data.get("has_gun", false):
			out.append({"id": "primary", "label": "SHOOT", "pos": base + Vector2(-125, -95), "r": R + 4})
		out.append({"id": "chat_emote", "label": "CHAT", "pos": Vector2(w - 70, 170), "r": 36})
	else:
		if p.role == "seeker":
			out.append({"id": "primary", "label": "BONK", "pos": base + Vector2(-125, -95), "r": R + 4})
			out.append({"id": "pulse", "label": "PULSE", "pos": base + Vector2(-230, -30), "r": R - 6})
		elif p.role == "hider":
			out.append({"id": "paint_mode", "label": "PAINT", "pos": base + Vector2(-125, -95), "r": R + 2})
			out.append({"id": "eyedrop", "label": "PICK", "pos": base + Vector2(-230, -30), "r": R - 6})
			out.append({"id": "pose_next", "label": "POSE", "pos": base + Vector2(-110, -215), "r": R - 10})
			out.append({"id": "taunt", "label": "TAUNT", "pos": Vector2(w - 70, 170), "r": 36})
	out.append({"id": "pause", "label": "II", "pos": Vector2(w - 50, 50), "r": 30})
	return out


func _process(_d: float) -> void:
	var parent := get_parent_control()
	if parent and size != parent.size:
		position = Vector2.ZERO
		size = parent.size
	buttons = _button_layout()
	queue_redraw()


func blocks_point(p: Vector2) -> bool:
	for b in buttons:
		if p.distance_to(b.pos) < b.r:
			return true
	return false


func _press(id: String, down: bool) -> void:
	var gm := hud.game_match
	match id:
		"sprint":
			if down:
				sprint_toggle = not sprint_toggle
				Game.touch_buttons["sprint"] = sprint_toggle
		"pause":
			if down:
				hud.toggle_pause()
		"spectate":
			if down:
				gm.spectate_next()
		"jump", "crouch":
			Game.touch_buttons[id] = down
		_:
			gm.player_action(id, down)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			for b in buttons:
				if pos.distance_to(b.pos) < b.r:
					_btn_touch[event.index] = b.id
					_press(b.id, true)
					return
			if hud.mouse_over_panel() and hud.paint_panel.get_global_rect().has_point(pos):
				return
			if hud.quick_panel.visible and hud.quick_panel.get_global_rect().has_point(pos):
				return
			if paint_mode:
				if _paint_id == -1:
					_paint_id = event.index
					Game.touch_buttons["paint_touch"] = true
					hud.game_match.player_action("primary", true)
				return
			if pos.x < size.x * 0.4 and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = pos
				_stick_pos = pos
			elif _look_id == -1:
				_look_id = event.index
		else:
			if _btn_touch.has(event.index):
				_press(_btn_touch[event.index], false)
				_btn_touch.erase(event.index)
			if event.index == _stick_id:
				_stick_id = -1
				Game.touch_move = Vector2.ZERO
			if event.index == _look_id:
				_look_id = -1
			if event.index == _paint_id:
				_paint_id = -1
				Game.touch_buttons["paint_touch"] = false
				hud.game_match.player_action("primary", false)
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			_stick_pos = event.position
			var d: Vector2 = (_stick_pos - _stick_origin) / STICK_R
			if d.length() > 1.0:
				d = d.normalized()
			Game.touch_move = Vector2(d.x, -d.y)
		elif event.index == _look_id or (paint_mode and event.index != _paint_id and event.index != _stick_id):
			Game.touch_look += event.relative


func _draw() -> void:
	var font := UiKit.TITLE_FONT
	if _stick_id != -1:
		draw_circle(_stick_origin, STICK_R, Color(1, 1, 1, 0.12))
		draw_arc(_stick_origin, STICK_R, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
		draw_circle(_stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_R), 38, Color(1, 1, 1, 0.45))
	elif not paint_mode:
		var o := Vector2(130, size.y - 140)
		draw_arc(o, STICK_R * 0.7, 0, TAU, 48, Color(1, 1, 1, 0.18), 3.0, true)
		draw_string(font, o + Vector2(-34, 8), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, 68, 20, Color(1, 1, 1, 0.3))
	for b in buttons:
		var held: bool = _btn_touch.values().has(b.id) or (b.id == "sprint" and sprint_toggle)
		draw_circle(b.pos, b.r, Color(0.1, 0.12, 0.18, 0.55 if not held else 0.85))
		draw_arc(b.pos, b.r, 0, TAU, 40, Color(1, 1, 1, 0.5 if not held else 0.95), 3.0, true)
		var fs := 18 if b.r > 40 else 14
		draw_string(font, b.pos + Vector2(-b.r, fs * 0.35), b.label, HORIZONTAL_ALIGNMENT_CENTER, b.r * 2.0, fs, Color(1, 1, 1, 0.9))
