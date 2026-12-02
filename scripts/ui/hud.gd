class_name Hud
extends CanvasLayer
## In-match HUD for both modes: timer, roles, chat, kill feed, abilities, paint panel,
## blindfold, quick chat, scoreboard, pause menu and touch controls.

var game_match: MatchBase
var root: Control
var timer_label: Label
var phase_label: Label
var info_label: Label
var role_label: Label
var coins_label: Label
var hint_label: Label
var ability_label: Label
var chat_box: VBoxContainer
var feed_box: VBoxContainer
var center_label: Label
var small_label: Label
var crosshair: Control
var blind: ColorRect
var blind_label: Label
var death_label: Label
var spectate_label: Label
var role_card: PanelContainer
var paint_panel: PanelContainer
var paint_swatch: ColorRect
var palette_box: HBoxContainer
var shade_slider: HSlider
var brush_slider: HSlider
var paint_status_label: Label
var pose_label: Label
var tool_buttons := {}
var quick_panel: PanelContainer
var round_panel: PanelContainer
var score_panel: PanelContainer
var pause_panel: PanelContainer
var fps_label: Label
var touch: TouchControls
var _center_t := 0.0
var _small_t := 0.0
var _hint_t := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	add_child(root)
	_build_top()
	_build_chat()
	_build_center()
	_build_paint_panel()
	_build_quickchat()
	_build_overlays()
	if Game.use_touch():
		touch = TouchControls.new()
		touch.hud = self
		root.add_child(touch)



func _build_top() -> void:
	var top := UiKit.vbox(0)
	UiKit.place(top, Control.PRESET_CENTER_TOP, Vector2(-150, 10), Vector2(300, 0))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	timer_label = UiKit.label("3:00", 44, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	phase_label = UiKit.label("", 18, Color(0.85, 0.9, 1), false, HORIZONTAL_ALIGNMENT_CENTER)
	info_label = UiKit.label("", 18, Color(1, 0.9, 0.6), false, HORIZONTAL_ALIGNMENT_CENTER)
	top.add_child(timer_label)
	top.add_child(phase_label)
	top.add_child(info_label)
	var tl := UiKit.vbox(2)
	tl.position = Vector2(18, 14)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl)
	role_label = UiKit.label("", 30, Color.WHITE, true)
	coins_label = UiKit.label("", 22, UiKit.GOLD, true)
	tl.add_child(role_label)
	tl.add_child(coins_label)
	feed_box = UiKit.vbox(4)
	UiKit.place(feed_box, Control.PRESET_TOP_RIGHT, Vector2(-380, 14), Vector2(360, 0))
	feed_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(feed_box)
	fps_label = UiKit.label("", 14, Color(0.7, 1, 0.7))
	UiKit.place(fps_label, Control.PRESET_BOTTOM_RIGHT, Vector2(-100, -30), Vector2(90, 24))
	root.add_child(fps_label)


func _build_chat() -> void:
	chat_box = UiKit.vbox(2)
	UiKit.place(chat_box, Control.PRESET_BOTTOM_LEFT, Vector2(18, -330), Vector2(460, 300))
	chat_box.alignment = BoxContainer.ALIGNMENT_END
	chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chat_box)


func _build_center() -> void:
	crosshair = Crosshair.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)
	center_label = UiKit.label("", 64, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.place(center_label, Control.PRESET_CENTER, Vector2(-500, -230), Vector2(1000, 200))
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center_label)
	small_label = UiKit.label("", 30, UiKit.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.place(small_label, Control.PRESET_CENTER, Vector2(-300, 40), Vector2(600, 50))
	root.add_child(small_label)
	var bottom := UiKit.vbox(4)
	UiKit.place(bottom, Control.PRESET_CENTER_BOTTOM, Vector2(-450, -100), Vector2(900, 70))
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	hint_label = UiKit.label("", 20, Color(0.85, 0.95, 1), false, HORIZONTAL_ALIGNMENT_CENTER)
	ability_label = UiKit.label("", 22, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	bottom.add_child(hint_label)
	bottom.add_child(ability_label)
	pose_label = UiKit.label("", 22, UiKit.ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER)
	bottom.add_child(pose_label)
	spectate_label = UiKit.label("", 22, Color(0.8, 0.85, 1), true, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.place(spectate_label, Control.PRESET_CENTER_BOTTOM, Vector2(-400, -150), Vector2(800, 40))
	root.add_child(spectate_label)


func _build_overlays() -> void:
	blind = ColorRect.new()
	blind.color = Color(0.02, 0.02, 0.04, 1.0)
	blind.set_anchors_preset(Control.PRESET_FULL_RECT)
	blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blind.visible = false
	root.add_child(blind)
	blind_label = UiKit.label("", 40, Color(1, 0.75, 0.5), true, HORIZONTAL_ALIGNMENT_CENTER)
	blind_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	blind_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	blind.add_child(blind_label)
	death_label = UiKit.label("", 40, UiKit.DANGER, true, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.place(death_label, Control.PRESET_CENTER, Vector2(-450, -260), Vector2(900, 120))
	death_label.visible = false
	root.add_child(death_label)
	role_card = UiKit.panel()
	role_card.set_anchors_preset(Control.PRESET_CENTER)
	role_card.visible = false
	root.add_child(role_card)
	round_panel = UiKit.panel()
	round_panel.visible = false
	root.add_child(round_panel)
	score_panel = UiKit.panel()
	score_panel.visible = false
	root.add_child(score_panel)
	pause_panel = UiKit.panel()
	pause_panel.visible = false
	root.add_child(pause_panel)


# ================================================================== per frame
func _process(delta: float) -> void:
	if game_match == null:
		return
	var t := maxf(0.0, game_match.time_left)
	timer_label.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
	timer_label.add_theme_color_override("font_color", UiKit.DANGER if t < 20.0 and game_match.phase in ["play", "hunt"] else Color.WHITE)
	_center_t -= delta
	if _center_t <= 0.0:
		center_label.modulate.a = maxf(0.0, center_label.modulate.a - delta * 2.0)
	_small_t -= delta
	if _small_t <= 0.0:
		small_label.modulate.a = maxf(0.0, small_label.modulate.a - delta * 2.0)
	_hint_t -= delta
	# fade old chat lines
	for c in chat_box.get_children():
		var age: float = Time.get_ticks_msec() / 1000.0 - c.get_meta("t", 0.0)
		c.modulate.a = clampf(1.0 - (age - 14.0) / 3.0, 0.0, 1.0)
	for c in feed_box.get_children():
		var age: float = Time.get_ticks_msec() / 1000.0 - c.get_meta("t", 0.0)
		c.modulate.a = clampf(1.0 - (age - 8.0) / 2.0, 0.0, 1.0)
		if age > 10.5:
			c.queue_free()
	fps_label.visible = Game.settings.show_fps
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if game_match.mode_name() == "murder":
		_update_murder()
	else:
		_update_chameleon()
	score_panel.visible = Input.is_action_pressed("scoreboard") and not game_match.over
	if score_panel.visible:
		_fill_scoreboard()


func _update_murder() -> void:
	var mm := game_match as MurderMatch
	var p := mm.player
	phase_label.text = "Get ready..." if mm.phase == "reveal" else ""
	var alive := 0
	for a in mm.actors:
		if a.alive:
			alive += 1
	info_label.text = "%d robots alive" % alive
	if p == null:
		return
	var role_col := {"murderer": UiKit.DANGER, "sheriff": Color(0.4, 0.7, 1), "hero": Color(0.4, 0.9, 1), "innocent": UiKit.GOOD}
	role_label.text = p.role.to_upper() if p.alive else "SPECTATING"
	role_label.add_theme_color_override("font_color", role_col.get(p.role, Color.WHITE) if p.alive else Color(0.7, 0.7, 0.8))
	coins_label.text = "● %d / %d" % [p.data.get("coins", 0), MurderMatch.COIN_BAG]
	crosshair.visible = p.alive and mm.phase == "play"
	(crosshair as Crosshair).mode = "gun" if p.data.get("has_gun", false) else ("knife" if p.role == "murderer" else "dot")
	var ab := ""
	if p.alive and mm.phase == "play":
		if p.role == "murderer":
			var tc: float = p.data.throw_cd
			ab = "[LMB] Stab    [E] Throw %s    [Q] %s knife" % ["READY" if tc <= 0.0 else "%.1fs" % tc, "Hide" if p.data.knife_out else "Show"]
		elif p.data.get("has_gun", false):
			var gc: float = p.data.gun_cd
			ab = "[RMB] Aim    [LMB] Shoot %s" % ("READY" if gc <= 0.0 else "%.1fs" % gc)
		else:
			ab = "Collect coins • stay alive • [Z] quick chat"
		if Game.use_touch():
			ab = ""
	ability_label.text = ab
	if not p.alive and mm.phase == "play":
		spectate_label.text = "Spectating %s  -  tap/click to switch" % (mm.spectating.display_name if mm.spectating else "...")
	else:
		spectate_label.text = ""


func _update_chameleon() -> void:
	var cm := game_match as ChameleonMatch
	var p := cm.player
	match cm.phase:
		"prep": phase_label.text = "HIDE & PAINT!  Round %d/%d" % [cm.round_i, cm.rounds]
		"hunt": phase_label.text = "THE HUNT IS ON  Round %d/%d" % [cm.round_i, cm.rounds]
		"intermission": phase_label.text = "Round over"
	info_label.text = "%d hider(s) left" % cm.hiders_left()
	if p == null:
		return
	role_label.text = (p.role.to_upper() if p.role != "found" else "FOUND") if p.alive or p.role == "found" else "SPECTATING"
	role_label.add_theme_color_override("font_color", ChameleonMatch.SEEKER_COLOR if p.role == "seeker" else UiKit.GOOD)
	coins_label.text = "★ %d pts" % cm.scores.get(p, 0)
	crosshair.visible = p.alive and not cm.paint_on and cm.phase != "intermission"
	(crosshair as Crosshair).mode = "dot"
	var ab := ""
	if p.alive and cm.phase != "intermission":
		if p.role == "seeker":
			var pc: float = p.data.get("pulse_cd", 0.0)
			ab = "[LMB] Bonk    [V] Pulse %s" % ("READY" if pc <= 0.0 else "%ds" % int(pc))
		elif p.role == "hider":
			var tc: float = p.data.get("taunt_cd", 0.0)
			if cm.paint_on:
				ab = "[LMB] Paint  [R] Pick colour  [RMB drag] Orbit  [Wheel] Brush  [Y] Undo  [F] Done"
			else:
				ab = "[F] Paint   [R] Eyedrop crosshair   [G] Pose   [T] Taunt %s" % ("READY" if tc <= 0.0 else "%ds" % int(tc))
		if Game.use_touch():
			ab = ""
	ability_label.text = ab
	if p.role == "hider" and not cm.paint_on and cm.phase == "prep" and _hint_t <= 0.0:
		hint_label.text = "Find a spot, pick colours (R) and paint yourself (F). Hold still to stay hidden!"
	elif _hint_t <= 0.0:
		hint_label.text = ""
	if cm.phase == "prep" and p.role == "seeker":
		blind.visible = true
		blind_label.text = "You are a SEEKER\nHiders are hiding... %d" % int(ceil(cm.time_left))
	if not p.alive and cm.phase == "hunt":
		spectate_label.text = "Spectating %s  -  tap/click to switch" % (cm.spectating.display_name if cm.spectating else "...")
	else:
		spectate_label.text = ""


# ================================================================== API used by matches
func show_role(role: String, round_i := 0, rounds := 0) -> void:
	for c in role_card.get_children():
		c.queue_free()
	var v := UiKit.vbox(6)
	role_card.add_child(v)
	var col := {"murderer": UiKit.DANGER, "sheriff": Color(0.4, 0.7, 1), "innocent": UiKit.GOOD, "seeker": ChameleonMatch.SEEKER_COLOR, "hider": UiKit.ACCENT}
	var desc := {
		"murderer": "Eliminate everyone. Keep your knife hidden.\nLMB stab • E throw • Q show/hide knife",
		"sheriff": "Find and shoot the murderer.\nShoot an innocent and you go down too!",
		"innocent": "Survive and collect coins.\nIf the sheriff falls, grab the gun!",
		"seeker": "Find the painted hiders!\nLook for colour that doesn't belong, movement and odd shapes.",
		"hider": "Paint your robot to blend in.\nEyedrop colours, paint, pose, then FREEZE.",
	}
	var top := "YOU ARE" if round_i == 0 else "ROUND %d / %d - YOU ARE" % [round_i, rounds]
	v.add_child(UiKit.label(top, 24, Color(0.85, 0.85, 0.9), true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.label(role.to_upper(), 82, col.get(role, Color.WHITE), true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.label(desc.get(role, ""), 20, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	role_card.visible = true
	role_card.reset_size()
	role_card.position = root.size * 0.5 - role_card.size * 0.5 - Vector2(0, 60)
	role_card.pivot_offset = role_card.size * 0.5
	role_card.scale = Vector2(0.6, 0.6)
	role_card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(role_card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(role_card, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.4)
	tw.tween_property(role_card, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): role_card.visible = false)
	death_label.visible = false
	if role == "seeker":
		set_blind(true)


func set_blind(on: bool) -> void:
	blind.visible = on


func add_chat(n: String, col: Color, msg: String, dead := false) -> void:
	var rl := RichTextLabel.new()
	rl.bbcode_enabled = true
	rl.fit_content = true
	rl.scroll_active = false
	rl.custom_minimum_size = Vector2(460, 0)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rl.add_theme_font_size_override("normal_font_size", 19)
	rl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	rl.add_theme_constant_override("outline_size", 5)
	var c := col.lightened(0.25)
	var dead_tag := "[color=#999999][DEAD] [/color]" if dead else ""
	rl.text = "%s[color=#%s]%s:[/color] %s" % [dead_tag, c.to_html(false), n.xml_escape(), msg.xml_escape()]
	rl.set_meta("t", Time.get_ticks_msec() / 1000.0)
	chat_box.add_child(rl)
	while chat_box.get_child_count() > 8:
		var old := chat_box.get_child(0)
		chat_box.remove_child(old)
		old.queue_free()


func add_system(msg: String, col: Color) -> void:
	var rl := RichTextLabel.new()
	rl.bbcode_enabled = true
	rl.fit_content = true
	rl.scroll_active = false
	rl.custom_minimum_size = Vector2(460, 0)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rl.add_theme_font_size_override("normal_font_size", 19)
	rl.add_theme_constant_override("outline_size", 5)
	rl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	rl.text = "[color=#%s]» %s[/color]" % [col.to_html(false), msg.xml_escape()]
	rl.set_meta("t", Time.get_ticks_msec() / 1000.0)
	chat_box.add_child(rl)
	while chat_box.get_child_count() > 8:
		var old := chat_box.get_child(0)
		chat_box.remove_child(old)
		old.queue_free()


func add_kill(killer: String, victim: String, cause: String, kc: Color, vc: Color) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", sb)
	var h := UiKit.hbox(8)
	p.add_child(h)
	var icon := {"knife": "🗡", "thrown knife": "🗡↗", "gun": "▬▶", "penalty": "✖", "found": "🔨"}
	if killer != "":
		h.add_child(UiKit.label(killer, 18, kc.lightened(0.3), true))
	h.add_child(UiKit.label(icon.get(cause, "✖"), 18, Color.WHITE))
	h.add_child(UiKit.label(victim, 18, vc.lightened(0.3), true))
	p.set_meta("t", Time.get_ticks_msec() / 1000.0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	feed_box.add_child(p)
	if feed_box.get_child_count() > 6:
		feed_box.get_child(0).queue_free()


func flash_text(t: String, c: Color) -> void:
	center_label.text = t
	center_label.add_theme_color_override("font_color", c)
	center_label.modulate.a = 1.0
	center_label.pivot_offset = center_label.size * 0.5
	center_label.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(center_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	_center_t = 2.5


func flash_small(t: String) -> void:
	small_label.text = t
	small_label.modulate.a = 1.0
	_small_t = 1.2


func show_death(killer: String, cause: String) -> void:
	death_label.text = "ELIMINATED\nby %s (%s)" % [killer, cause]
	death_label.visible = true
	death_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(death_label, "modulate:a", 0.0, 0.6)


func set_spectate(n: String) -> void:
	death_label.visible = false
	spectate_label.text = "Spectating " + n


func update_coins(_n: int, _max: int) -> void:
	coins_label.pivot_offset = Vector2(20, 14)
	coins_label.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(coins_label, "scale", Vector2.ONE, 0.2)


func set_pose(n: String) -> void:
	pose_label.text = "Pose: " + n
	pose_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(pose_label, "modulate:a", 0.0, 0.5)


# ================================================================== quick chat (murder)
func _build_quickchat() -> void:
	quick_panel = UiKit.panel()
	quick_panel.visible = false
	UiKit.place(quick_panel, Control.PRESET_CENTER_LEFT, Vector2(18, -200), Vector2(0, 0))
	root.add_child(quick_panel)


func toggle_quickchat() -> void:
	if quick_panel.visible:
		quick_panel.visible = false
		if game_match.pc:
			game_match.pc.capture_mouse(true)
		return
	for c in quick_panel.get_children():
		c.queue_free()
	var v := UiKit.vbox(6)
	quick_panel.add_child(v)
	v.add_child(UiKit.label("Quick chat", 22, UiKit.ACCENT, true))
	var mm := game_match as MurderMatch
	var lines := ["Who is the murderer?", "Help!!", "I'm innocent", "Stick together", "gg"]
	for l in lines:
		var b := UiKit.button(l, Color(0.16, 0.19, 0.28), 18)
		b.pressed.connect(func():
			mm.quick_chat(l)
			toggle_quickchat())
		v.add_child(b)
	v.add_child(UiKit.label("Accuse:", 18, UiKit.DANGER, true))
	var grid := GridContainer.new()
	grid.columns = 2
	v.add_child(grid)
	for a in mm.actors:
		if a == mm.player or not a.alive:
			continue
		var b := UiKit.button(a.display_name, Color(0.4, 0.14, 0.16), 16)
		b.pressed.connect(func():
			mm.quick_chat("%s is the murderer!" % a.display_name, a)
			toggle_quickchat())
		grid.add_child(b)
	quick_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ================================================================== paint panel (chameleon)
func _build_paint_panel() -> void:
	paint_panel = UiKit.panel()
	paint_panel.visible = false
	paint_panel.custom_minimum_size = Vector2(300, 0)
	root.add_child(paint_panel)
	var v := UiKit.vbox(8)
	paint_panel.add_child(v)
	v.add_child(UiKit.label("PAINT SHOP", 28, UiKit.ACCENT, true))
	var h := UiKit.hbox(10)
	v.add_child(h)
	paint_swatch = UiKit.swatch(Color.WHITE, 56)
	h.add_child(paint_swatch)
	var eb := UiKit.button("Eyedrop", Color(0.2, 0.45, 0.6), 20)
	eb.pressed.connect(func(): (game_match as ChameleonMatch).player_action("eyedrop", true))
	h.add_child(eb)
	palette_box = UiKit.hbox(4)
	v.add_child(UiKit.label("Recent colours", 16, Color(0.8, 0.85, 0.9)))
	v.add_child(palette_box)
	v.add_child(UiKit.label("Shade (darker ↔ lighter)", 16, Color(0.8, 0.85, 0.9)))
	shade_slider = UiKit.slider(-0.6, 0.6, 0.0)
	shade_slider.value_changed.connect(func(val): (game_match as ChameleonMatch).set_shade(val))
	v.add_child(shade_slider)
	v.add_child(UiKit.label("Brush size", 16, Color(0.8, 0.85, 0.9)))
	brush_slider = UiKit.slider(0.02, 0.25, 0.07)
	brush_slider.value_changed.connect(func(val): (game_match as ChameleonMatch).set_brush(val))
	v.add_child(brush_slider)
	v.add_child(UiKit.label("Gloss (matte ↔ shiny)", 16, Color(0.8, 0.85, 0.9)))
	var gs := UiKit.slider(0.05, 1.0, 0.55)
	gs.value_changed.connect(func(val): (game_match as ChameleonMatch).set_gloss(1.05 - val))
	v.add_child(gs)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for t in [["brush", "Brush"], ["spray", "Spray"], ["fill_part", "Fill Part"], ["fill_all", "Fill All"], ["camo", "Camo Fill (1x)"]]:
		var b := UiKit.button(t[1], Color(0.16, 0.19, 0.28), 18)
		b.toggle_mode = t[0] in ["brush", "spray", "fill_part"]
		b.custom_minimum_size = Vector2(135, 0)
		var id: String = t[0]
		b.pressed.connect(func():
			(game_match as ChameleonMatch).set_tool(id)
			set_tool((game_match as ChameleonMatch).tool))
		grid.add_child(b)
		tool_buttons[id] = b
	v.add_child(UiKit.label("Pose", 16, Color(0.8, 0.85, 0.9)))
	var pg := GridContainer.new()
	pg.columns = 4
	v.add_child(pg)
	for i in RobotRig.POSE_NAMES.size():
		var b := UiKit.button(RobotRig.POSE_NAMES[i], Color(0.2, 0.22, 0.32), 14)
		var pi := i
		b.pressed.connect(func(): (game_match as ChameleonMatch).set_player_pose(pi))
		pg.add_child(b)
	var hb := UiKit.hbox(6)
	v.add_child(hb)
	var ub := UiKit.button("Undo", Color(0.35, 0.3, 0.2), 18)
	ub.pressed.connect(func(): (game_match as ChameleonMatch).player_action("undo", true))
	hb.add_child(ub)
	var db := UiKit.button("Done", Color(0.2, 0.55, 0.3), 18)
	db.pressed.connect(func(): (game_match as ChameleonMatch).player_action("paint_mode", true))
	hb.add_child(db)
	paint_status_label = UiKit.label("", 16, UiKit.GOLD)
	paint_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	paint_status_label.custom_minimum_size = Vector2(260, 0)
	v.add_child(paint_status_label)
	set_tool("brush")


func show_paint_panel(on: bool) -> void:
	paint_panel.visible = on
	if on:
		paint_panel.reset_size()
		paint_panel.position = Vector2(root.size.x - paint_panel.size.x - 16, maxf(10.0, root.size.y * 0.5 - paint_panel.size.y * 0.5))
		var cm := game_match as ChameleonMatch
		tool_buttons["camo"].text = "Camo Fill (%dx)" % cm.camo_uses
		if touch:
			touch.set_paint_mode(true)
	elif touch:
		touch.set_paint_mode(false)


func mouse_over_panel() -> bool:
	if not paint_panel.visible:
		return false
	var mp := root.get_global_mouse_position()
	if paint_panel.get_global_rect().has_point(mp):
		return true
	return touch != null and touch.blocks_point(mp)


func set_paint_color(c: Color) -> void:
	paint_swatch.color = c


func set_shade(v: float) -> void:
	shade_slider.set_value_no_signal(v)


func set_tool(t: String) -> void:
	for k in tool_buttons:
		var b: Button = tool_buttons[k]
		if b.toggle_mode:
			b.set_pressed_no_signal(k == t)
	if tool_buttons.has("camo"):
		tool_buttons["camo"].text = "Camo Fill (%dx)" % (game_match as ChameleonMatch).camo_uses if game_match is ChameleonMatch else "Camo Fill"


func set_palette(cols: Array[Color]) -> void:
	for c in palette_box.get_children():
		c.queue_free()
	for col in cols:
		var b := Button.new()
		b.custom_minimum_size = Vector2(30, 30)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(6)
		sb.border_color = Color(1, 1, 1, 0.5)
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.focus_mode = Control.FOCUS_NONE
		var cc: Color = col
		b.pressed.connect(func(): (game_match as ChameleonMatch).pick_color(cc))
		palette_box.add_child(b)


func paint_status(t: String) -> void:
	paint_status_label.text = t


# ================================================================== tables
func _table(rows: Array, cols: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols.size()
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 6)
	for c in cols:
		g.add_child(UiKit.label(c[1], 18, Color(0.7, 0.75, 0.85), true))
	for r in rows:
		for c in cols:
			var val = r.get(c[0], "")
			var txt := str(val)
			var col := Color.WHITE
			if c[0] == "name":
				col = (r.color as Color).lightened(0.3)
				if r.get("you", false):
					txt += " (you)"
			elif c[0] == "alive":
				txt = "alive" if val else "down"
				col = UiKit.GOOD if val else UiKit.DANGER
			elif c[0] == "role":
				txt = str(val).to_upper()
			g.add_child(UiKit.label(txt, 18, col))
	return g


func _fill_scoreboard() -> void:
	for c in score_panel.get_children():
		c.queue_free()
	var v := UiKit.vbox(8)
	score_panel.add_child(v)
	v.add_child(UiKit.label("SCOREBOARD", 30, UiKit.ACCENT, true))
	var rows := []
	if game_match is MurderMatch:
		for a in game_match.actors:
			rows.append({"name": a.display_name, "alive": a.alive, "coins": a.data.get("coins", 0), "color": a.body_color, "you": a == game_match.player})
		v.add_child(_table(rows, [["name", "Robot"], ["alive", "Status"], ["coins", "Coins"]]))
	else:
		rows = (game_match as ChameleonMatch)._rows()
		v.add_child(_table(rows, [["name", "Robot"], ["role", "Role"], ["score", "Points"]]))
	score_panel.reset_size()
	score_panel.position = root.size * 0.5 - score_panel.size * 0.5


func show_round_end(text: String, rows: Array) -> void:
	for c in round_panel.get_children():
		c.queue_free()
	var v := UiKit.vbox(10)
	round_panel.add_child(v)
	v.add_child(UiKit.label(text, 36, UiKit.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(_table(rows, [["name", "Robot"], ["role", "Role"], ["score", "Points"]]))
	v.add_child(UiKit.label("Next round starting...", 18, Color(0.8, 0.85, 0.9), false, HORIZONTAL_ALIGNMENT_CENTER))
	round_panel.visible = true
	round_panel.reset_size()
	round_panel.position = root.size * 0.5 - round_panel.size * 0.5
	get_tree().create_timer(6.5, false).timeout.connect(func(): round_panel.visible = false)


# ================================================================== pause
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if quick_panel.visible:
			toggle_quickchat()
			return
		if game_match is ChameleonMatch and (game_match as ChameleonMatch).paint_on:
			(game_match as ChameleonMatch).player_action("paint_mode", true)
			return
		toggle_pause()


func toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_panel.visible = paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_build_pause()
	elif game_match.pc:
		game_match.pc.capture_mouse(not (game_match is ChameleonMatch and (game_match as ChameleonMatch).paint_on))


func _build_pause() -> void:
	for c in pause_panel.get_children():
		c.queue_free()
	var v := UiKit.vbox(12)
	pause_panel.add_child(v)
	v.add_child(UiKit.label("PAUSED", 48, UiKit.ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var r := UiKit.button("Resume", Color(0.2, 0.55, 0.3))
	r.pressed.connect(toggle_pause)
	v.add_child(r)
	v.add_child(SettingsPanel.new())
	var q := UiKit.button("Leave match", Color(0.55, 0.18, 0.2))
	q.pressed.connect(func():
		get_tree().paused = false
		game_match.finish({"mode": game_match.mode_name(), "quit": true}))
	v.add_child(q)
	pause_panel.reset_size()
	pause_panel.position = root.size * 0.5 - pause_panel.size * 0.5


class Crosshair extends Control:
	var mode := "dot"

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var c := Color(1, 1, 1, 0.9)
		match mode:
			"gun":
				draw_arc(Vector2.ZERO, 12, 0, TAU, 32, c, 2.0, true)
				draw_circle(Vector2.ZERO, 2.0, c)
			"knife":
				draw_line(Vector2(-10, 0), Vector2(-4, 0), c, 2.0)
				draw_line(Vector2(4, 0), Vector2(10, 0), c, 2.0)
				draw_circle(Vector2.ZERO, 2.0, Color(1, 0.4, 0.4))
			_:
				draw_circle(Vector2.ZERO, 3.0, Color(0, 0, 0, 0.5))
				draw_circle(Vector2.ZERO, 2.0, c)
