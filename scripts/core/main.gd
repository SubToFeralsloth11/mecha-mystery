class_name Main
extends Node
## Top-level flow: menu -> loading -> match -> results -> menu.

var menu: MainMenu
var current: MatchBase
var loading: CanvasLayer
var _load_label: Label
var _load_bar: ProgressBar
var _last_config := {}


func _ready() -> void:
	apply_video(get_viewport())
	Engine.max_fps = 0
	if Game.is_mobile:
		# phones: bigger UI so text and buttons stay readable and tappable
		get_window().content_scale_factor = 1.3
	show_menu()


static func apply_video(vp: Viewport) -> void:
	var q: int = Game.settings.quality
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var scale: float = [0.7, 0.85, 1.0][q]
	if Game.is_mobile:
		scale = minf(scale, 0.75)
	vp.scaling_3d_scale = scale
	vp.msaa_3d = Viewport.MSAA_2X if q >= 2 and not Game.is_mobile and not Game.compat else Viewport.MSAA_DISABLED
	if not Game.compat:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q >= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true)


func show_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	menu = MainMenu.new()
	menu.name = "Menu"
	menu.play_requested.connect(start_match)
	add_child(menu)
	Sfx.music("music_menu")


func start_match(cfg: Dictionary) -> void:
	_last_config = cfg.duplicate()
	Game.match_config = cfg
	if menu:
		menu.queue_free()
		menu = null
	_show_loading(true)
	await get_tree().process_frame
	var map: String = cfg.get("map", "mansion")
	if map == "random":
		map = ["mansion", "factory"].pick_random()
	cfg["map"] = map
	current = MurderMatch.new() if cfg.get("mode") == "murder" else ChameleonMatch.new()
	current.name = "Match"
	current.load_progress.connect(_on_progress)
	current.finished.connect(_on_finished)
	add_child(current)
	await current.start(cfg)
	_show_loading(false)


func _on_progress(text: String, frac: float) -> void:
	if _load_label:
		_load_label.text = text
		_load_bar.value = frac * 100.0


func _show_loading(on: bool) -> void:
	if not on:
		if loading:
			var tw := create_tween()
			var root: Control = loading.get_child(0)
			tw.tween_property(root, "modulate:a", 0.0, 0.35)
			tw.tween_callback(loading.queue_free)
			loading = null
		return
	loading = CanvasLayer.new()
	loading.layer = 50
	add_child(loading)
	var root := ColorRect.new()
	root.color = Color(0.05, 0.06, 0.09)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.theme()
	loading.add_child(root)
	var v := UiKit.vbox(16)
	UiKit.place(v, Control.PRESET_CENTER, Vector2(-280, -100), Vector2(560, 200))
	root.add_child(v)
	v.add_child(UiKit.label("MECHA MYSTERY", 56, UiKit.ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER))
	_load_label = UiKit.label("Loading...", 22, Color(0.85, 0.9, 1), false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_load_label)
	_load_bar = ProgressBar.new()
	_load_bar.custom_minimum_size = Vector2(560, 18)
	_load_bar.show_percentage = false
	v.add_child(_load_bar)
	var tips := ["Tip: Sheriffs who shoot an innocent go down with them.", "Tip: Bots type in chat - read it for clues!",
		"Tip: Seekers notice movement first. Freeze!", "Tip: Use shade to paint shadows into your camo.",
		"Tip: Murderers - the knife is visible while it's out.", "Tip: Patterned walls need patterned paint."]
	v.add_child(UiKit.label(tips.pick_random(), 18, Color(0.7, 0.75, 0.85), false, HORIZONTAL_ALIGNMENT_CENTER))


func _on_finished(summary: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if summary.get("quit", false):
		_clear_match()
		show_menu()
		return
	var res := ResultsScreen.new()
	res.summary = summary
	res.again.connect(func():
		res.queue_free()
		_clear_match()
		start_match(_last_config))
	res.to_menu.connect(func():
		res.queue_free()
		_clear_match()
		show_menu())
	add_child(res)


func _clear_match() -> void:
	get_tree().paused = false
	if current:
		current.queue_free()
		current = null
