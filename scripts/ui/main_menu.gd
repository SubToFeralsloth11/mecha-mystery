class_name MainMenu
extends Node
## Main menu: animated 3D robot stage behind mode cards, profile, shop, settings, how-to.

signal play_requested(cfg: Dictionary)

var stage: Node3D
var cam: Camera3D
var hero: RobotRig
var ui: CanvasLayer
var root: Control
var overlay: PanelContainer
var coins_label: Label
var level_label: Label
var level_bar: ProgressBar
var cfg := {"map": "random", "bots": 7, "difficulty": 1, "player_role": "random", "infection": false, "rounds": 3}
var _t := 0.0
var _robots: Array = []
var left: VBoxContainer
var right: VBoxContainer


func _ready() -> void:
	cfg.merge(Game.match_config, true)
	cfg.erase("mode")
	cfg.erase("sim")
	_build_stage()
	_build_ui()
	Game.coins_changed.connect(_refresh_profile)


# ================================================================== 3D stage
func _build_stage() -> void:
	stage = Node3D.new()
	add_child(stage)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.55)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.1, 0.16)
	env.fog_density = 0.03
	we.environment = env
	stage.add_child(we)
	var floor := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 6.0
	cm.bottom_radius = 6.2
	cm.height = 0.3
	cm.radial_segments = 64
	floor.mesh = cm
	floor.material_override = SurfaceLib.material("floor_marble")
	floor.position.y = -0.15
	stage.add_child(floor)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 6.05
	tm.outer_radius = 6.2
	tm.rings = 64
	ring.mesh = tm
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.2, 0.8, 1.0)
	em.emission_enabled = true
	em.emission = Color(0.2, 0.8, 1.0)
	em.emission_energy_multiplier = 2.5
	ring.material_override = em
	stage.add_child(ring)
	# backdrop wall: half damask, half stripes (chameleon showcase)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(14, 6, 0.3)
	wall.mesh = bm
	wall.material_override = SurfaceLib.material("wall_damask")
	wall.position = Vector3(0, 3, -4.2)
	stage.add_child(wall)
	var key := SpotLight3D.new()
	key.position = Vector3(3, 6, 5)
	key.light_energy = 6.0
	key.spot_range = 20.0
	key.spot_angle = 40.0
	key.shadow_enabled = true
	key.light_color = Color(1.0, 0.92, 0.85)
	stage.add_child(key)
	key.look_at(Vector3(0, 1, 0))
	var rim := SpotLight3D.new()
	rim.position = Vector3(-5, 4, -2)
	rim.light_energy = 5.0
	rim.spot_range = 16.0
	rim.spot_angle = 45.0
	rim.light_color = Color(0.4, 0.7, 1.0)
	stage.add_child(rim)
	rim.look_at(Vector3(0, 1, 0))
	var red := OmniLight3D.new()
	red.position = Vector3(4, 1.5, -2)
	red.light_color = Color(1.0, 0.3, 0.3)
	red.light_energy = 2.0
	red.omni_range = 6.0
	stage.add_child(red)
	# robots
	hero = _robot(Vector3(0, 0, 0.6), 0.0, Game.color_of(Game.equipped.color), "", RobotRig.Pose.STAND)
	hero.set_hat(Game.HATS[Game.equipped.hat][1])
	var m := _robot(Vector3(2.2, 0, -0.4), -25.0, Color(0.15, 0.15, 0.18), "knife", RobotRig.Pose.STAND)
	m.set_hat("res://assets/models/hat_tophat.glb")
	var s := _robot(Vector3(-2.2, 0, -0.4), 25.0, Color(0.25, 0.45, 0.85), "gun", RobotRig.Pose.STAND)
	s.set_hat("res://assets/models/hat_cap.glb")
	s.aim = true
	s.aim_pitch = 0.05
	var cham := _robot(Vector3(-0.9, 0, -3.55), 0.0, Color(0.94, 0.94, 0.94), "", RobotRig.Pose.SPREAD)
	_robots.append(cham)
	var sk := _robot(Vector3(3.6, 0, 1.6), -50.0, ChameleonMatch.SEEKER_COLOR, "hammer", RobotRig.Pose.STAND)
	var inn := _robot(Vector3(-3.4, 0, 1.8), 40.0, Color(0.95, 0.75, 0.25), "", RobotRig.Pose.STAND)
	inn.set_hat("res://assets/models/hat_party.glb")
	# camouflage the chameleon robot against the wall once it has posed
	create_tween().tween_callback(func():
		var sp := {"surf": "wall_damask", "color": Color("#7a2530"), "point": Vector3(0, 3, -4.05), "normal": Vector3(0, 0, 1)}
		ChameleonBot.project_paint(cham, sp, 8, 0.0, 1.0, 0)
		# leave one arm unpainted so players can spot the trick
		cham.fill_part("upper_arm_r", Color(0.94, 0.94, 0.94))).set_delay(0.6)
	cam = Camera3D.new()
	cam.fov = 50
	stage.add_child(cam)
	cam.make_current()


func _robot(pos: Vector3, yaw_deg: float, col: Color, item: String, pose: int) -> RobotRig:
	var holder := Node3D.new()
	stage.add_child(holder)
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg + 180.0
	var r := RobotRig.new()
	holder.add_child(r)
	r.set_scheme(col)
	r.pose = pose
	if item != "":
		r.hold(item)
	_robots.append(r)
	return r


func _process(delta: float) -> void:
	_t += delta
	var a := sin(_t * 0.15) * 0.5
	cam.position = Vector3(sin(a) * 7.5, 2.0 + sin(_t * 0.3) * 0.15, cos(a) * 7.5 + 0.5)
	cam.look_at(Vector3(sin(a) * 1.2 - 1.2, 1.1, 0))
	hero.look_yaw = sin(_t * 0.8) * 0.5
	hero.look_pitch = 0.1
	if fmod(_t, 7.0) < delta:
		hero.play_action(["wave", "taunt", "wave"].pick_random())


# ================================================================== UI
func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.03, 0.06, 0.85))
	g.set_color(1, Color(0.02, 0.03, 0.06, 0.0))
	grad.gradient = g
	grad.fill_from = Vector2(0, 0)
	grad.fill_to = Vector2(0.75, 0)
	var tr := TextureRect.new()
	tr.texture = grad
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr)
	left = UiKit.vbox(14)
	UiKit.place(left, Control.PRESET_TOP_LEFT, Vector2(36, 26), Vector2(620, 660))
	root.add_child(left)
	var title := UiKit.label("MECHA MYSTERY", 76, UiKit.ACCENT, true)
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.1, 0.2))
	title.add_theme_constant_override("outline_size", 14)
	left.add_child(title)
	left.add_child(UiKit.label("Murder Mystery  •  Mecha Chameleon", 24, Color(0.9, 0.92, 1.0), true))
	var cards := UiKit.hbox(14)
	left.add_child(cards)
	cards.add_child(_mode_card("MURDER MYSTERY", "One murderer. One sheriff.\nTrust nobody in chat.", Color(0.75, 0.16, 0.2), "murder"))
	cards.add_child(_mode_card("MECHA CHAMELEON", "Paint yourself to blend in.\nOr hunt the hiders.", Color(0.15, 0.55, 0.45), "chameleon"))
	left.add_child(_options_box())
	# right column: profile + nav
	right = UiKit.vbox(10)
	UiKit.place(right, Control.PRESET_TOP_RIGHT, Vector2(-300, 26), Vector2(270, 600))
	root.add_child(right)
	root.resized.connect(_fit_layout)
	_fit_layout.call_deferred()
	var prof := UiKit.panel()
	right.add_child(prof)
	var pv := UiKit.vbox(6)
	prof.add_child(pv)
	var name_edit := LineEdit.new()
	name_edit.text = Game.player_name
	name_edit.max_length = 16
	name_edit.placeholder_text = "Your name"
	name_edit.text_changed.connect(func(t):
		Game.player_name = t if t.strip_edges() != "" else "You"
		Game.save_game())
	pv.add_child(name_edit)
	level_label = UiKit.label("", 22, UiKit.ACCENT, true)
	pv.add_child(level_label)
	level_bar = ProgressBar.new()
	level_bar.show_percentage = false
	level_bar.custom_minimum_size = Vector2(0, 10)
	pv.add_child(level_bar)
	coins_label = UiKit.label("", 26, UiKit.GOLD, true)
	pv.add_child(coins_label)
	_refresh_profile()
	for item in [["SHOP", Color(0.75, 0.55, 0.1), _open_shop], ["SETTINGS", Color(0.2, 0.25, 0.4), _open_settings],
			["HOW TO PLAY", Color(0.2, 0.25, 0.4), _open_howto]]:
		var b := UiKit.button(item[0], item[1], 24)
		b.pressed.connect(item[2])
		right.add_child(b)
	if not Game.is_web:
		var q := UiKit.button("QUIT", Color(0.35, 0.12, 0.14), 22)
		q.pressed.connect(func(): get_tree().quit())
		right.add_child(q)
	overlay = UiKit.panel()
	overlay.visible = false
	root.add_child(overlay)


func _fit_layout() -> void:
	if left == null or root.size.y <= 0.0:
		return
	var need := maxf(left.get_combined_minimum_size().y, right.get_combined_minimum_size().y) + 40.0
	var s := minf(1.0, root.size.y / need)
	left.scale = Vector2(s, s)
	right.pivot_offset = Vector2(right.size.x, 0)
	right.scale = Vector2(s, s)


func _refresh_profile() -> void:
	if coins_label == null:
		return
	coins_label.text = "%d coins" % Game.coins
	level_label.text = "Level %d" % Game.level()
	level_bar.value = Game.level_progress() * 100.0


func _mode_card(t: String, desc: String, col: Color, mode: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.9)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(16)
	sb.border_color = col.lightened(0.2)
	sb.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(296, 0)
	var v := UiKit.vbox(8)
	p.add_child(v)
	v.add_child(UiKit.label(t, 30, col.lightened(0.45), true))
	v.add_child(UiKit.label(desc, 17, Color(0.9, 0.92, 0.95)))
	var b := UiKit.button("PLAY", col, 30)
	b.pressed.connect(func():
		var c := cfg.duplicate()
		c["mode"] = mode
		if mode == "chameleon":
			c["bots"] = mini(int(c.bots), 7)
		play_requested.emit(c))
	v.add_child(b)
	return p


func _options_box() -> PanelContainer:
	var p := UiKit.panel()
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 10)
	p.add_child(g)
	g.add_child(UiKit.label("Map", 20))
	g.add_child(_choice(["random", "mansion", "factory"], ["Random", "Mansion", "Factory"], "map"))
	g.add_child(UiKit.label("Bots", 20))
	var bh := UiKit.hbox(8)
	var bl := UiKit.label(str(cfg.bots), 20, UiKit.ACCENT, true)
	var bs := UiKit.slider(3, 11, cfg.bots, 1)
	bs.value_changed.connect(func(v):
		cfg.bots = int(v)
		bl.text = str(int(v)))
	bh.add_child(bs)
	bh.add_child(bl)
	g.add_child(bh)
	g.add_child(UiKit.label("Bot skill", 20))
	g.add_child(_choice([0, 1, 2], ["Casual", "Normal", "Sweaty"], "difficulty"))
	g.add_child(UiKit.label("Your role", 20))
	g.add_child(_choice(["random", "murderer", "sheriff", "innocent", "seeker", "hider"], ["Random", "Murderer", "Sheriff", "Innocent", "Seeker", "Hider"], "player_role"))
	g.add_child(UiKit.label("Chameleon", 20))
	var ch := UiKit.hbox(8)
	var inf := CheckButton.new()
	inf.text = "Infection"
	inf.focus_mode = Control.FOCUS_NONE
	inf.button_pressed = cfg.infection
	inf.toggled.connect(func(v): cfg.infection = v)
	ch.add_child(inf)
	ch.add_child(_choice([1, 2, 3, 5], ["1 round", "2 rounds", "3 rounds", "5 rounds"], "rounds"))
	g.add_child(ch)
	return p


func _choice(values: Array, labels: Array, key: String) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	for i in labels.size():
		o.add_item(labels[i], i)
	o.selected = maxi(0, values.find(cfg.get(key)))
	o.item_selected.connect(func(i): cfg[key] = values[i])
	return o


# ================================================================== overlays
func _show_overlay(title: String, content: Control) -> void:
	for c in overlay.get_children():
		c.queue_free()
	var v := UiKit.vbox(12)
	overlay.add_child(v)
	var h := UiKit.hbox(20)
	h.add_child(UiKit.label(title, 40, UiKit.ACCENT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var back := UiKit.button("BACK", Color(0.35, 0.12, 0.14), 22)
	back.pressed.connect(func(): overlay.visible = false)
	h.add_child(back)
	v.add_child(h)
	v.add_child(content)
	overlay.visible = true
	UiKit.fit_center(overlay, root.size)


func _open_settings() -> void:
	_show_overlay("SETTINGS", SettingsPanel.new())


func _open_howto() -> void:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.custom_minimum_size = Vector2(760, 440)
	l.add_theme_font_size_override("normal_font_size", 18)
	l.text = """[color=#ff6b6b][b]MURDER MYSTERY[/b][/color]
• [b]Innocent[/b]: survive, collect coins, read the chat. Grab the gun if the sheriff falls.
• [b]Sheriff[/b]: shoot the murderer (RMB aim, LMB fire). Shoot an innocent and you go down too.
• [b]Murderer[/b]: eliminate everyone. LMB stab, E throw, Q hide/show the knife. A visible knife gives you away!
• Bots talk, lie, panic and make mistakes. Use [b]Z[/b] for quick chat and accusations.

[color=#5ce0c0][b]MECHA CHAMELEON[/b][/color]
• [b]Hiders[/b] start plain white. Find a spot, press [b]F[/b] to paint: [b]R[/b] eyedrops any surface, LMB paints your body, wheel = brush size, shade slider for shadows, [b]G[/b] changes pose. Then [b]freeze[/b]!
• [b]Seekers[/b] wait blindfolded, then hunt: LMB bonks with the hammer, [b]V[/b] sends a pulse that makes nearby hiders ping.
• Seekers spot colour that doesn't match, movement and odd silhouettes. Patterned walls need patterned paint.
• Taunt ([b]T[/b]) for bonus points - if you dare.

[color=#9ad0ff][b]CONTROLS[/b][/color]  WASD move • Shift sprint • Space jump • Ctrl/C crouch • Mouse look • Tab scoreboard • Esc pause
On phones: left stick to move, drag right side to look, buttons for actions."""
	_show_overlay("HOW TO PLAY", l)


var _shop_grid: GridContainer
const SHOP_CATS := [["Colours", "color"], ["Hats", "hat"], ["Knives", "knife"], ["Guns", "gun"]]


func _shop_items(slot: String) -> Dictionary:
	match slot:
		"hat": return Game.HATS
		"knife": return Game.KNIVES
		"gun": return Game.GUNS
	return Game.COLORS


func _open_shop() -> void:
	var v := UiKit.vbox(10)
	var tabs := UiKit.hbox(8)
	v.add_child(tabs)
	_shop_grid = GridContainer.new()
	_shop_grid.columns = 4
	_shop_grid.add_theme_constant_override("h_separation", 10)
	_shop_grid.add_theme_constant_override("v_separation", 10)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 380)
	scroll.add_child(_shop_grid)
	v.add_child(scroll)
	for cat in SHOP_CATS:
		var tb := UiKit.button(cat[0], Color(0.2, 0.25, 0.4), 20)
		var slot: String = cat[1]
		tb.pressed.connect(func(): _fill_shop(slot))
		tabs.add_child(tb)
	_fill_shop("color")
	_show_overlay("SHOP", v)


func _fill_shop(slot: String) -> void:
	for c in _shop_grid.get_children():
		c.queue_free()
	var items := _shop_items(slot)
	for id in items:
		var it: Array = items[id]
		var owned: bool = Game.owned.has(id) or it[2] == 0
		var equipped: bool = Game.equipped[slot] == id
		var card := UiKit.vbox(4)
		card.custom_minimum_size = Vector2(185, 0)
		var sw_col := Color(0.6, 0.6, 0.65) if slot == "hat" else Color(it[1])
		var sw := UiKit.swatch(sw_col, 40)
		sw.custom_minimum_size = Vector2(185, 40)
		card.add_child(sw)
		card.add_child(UiKit.label(it[0], 18, Color.WHITE, true))
		var txt := "EQUIPPED" if equipped else ("EQUIP" if owned else "%d coins" % it[2])
		var b := UiKit.button(txt, Color(0.2, 0.55, 0.3) if equipped else (Color(0.2, 0.25, 0.4) if owned else Color(0.6, 0.45, 0.1)), 18)
		b.disabled = equipped
		var item_id: String = id
		var price: int = it[2]
		b.pressed.connect(func(): _shop_buy(slot, item_id, price, owned))
		card.add_child(b)
		_shop_grid.add_child(card)


func _shop_buy(slot: String, id: String, price: int, owned: bool) -> void:
	if not owned:
		if not Game.buy(id, price):
			Sfx.play("lose", -10.0)
			return
		Sfx.play("ui_buy", -4.0)
	Game.equipped[slot] = id
	Game.save_game()
	_apply_hero()
	_fill_shop(slot)

func _apply_hero() -> void:
	hero.set_scheme(Game.color_of(Game.equipped.color))
	hero.set_hat(Game.HATS[Game.equipped.hat][1])
	var k: Array = Game.KNIVES[Game.equipped.knife]
	hero.hold("")
	hero.hold("knife", Color(k[1]), k[3])
	create_tween().tween_callback(func(): hero.hold("")).set_delay(2.0)
	hero.play_action("taunt")
	_refresh_profile()
