class_name SettingsPanel
extends VBoxContainer
## Settings widgets shared by the main menu and pause menu. Video changes only touch
## safe viewport properties, so switching quality never rebuilds the renderer.


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var s := Game.settings
	_slider("Mouse / touch sensitivity", 0.2, 3.0, s.sensitivity, func(v): s.sensitivity = v)
	_slider("Field of view", 60.0, 100.0, s.fov, func(v): s.fov = v, 1.0)
	_slider("Master volume", 0.0, 1.0, s.master_volume, func(v): s.master_volume = v)
	_slider("Music volume", 0.0, 1.0, s.music_volume, func(v):
		s.music_volume = v
		Sfx.refresh_music_volume())
	var q := UiKit.hbox(8)
	q.add_child(UiKit.label("Graphics", 18))
	for i in 3:
		var b := UiKit.button(["Low", "Medium", "High"][i], UiKit.ACCENT.darkened(0.45) if s.quality == i else Color(0.16, 0.19, 0.28), 18)
		var qi := i
		b.pressed.connect(func():
			s.quality = qi
			Main.apply_video(get_viewport())
			_commit()
			for c in get_children():
				c.queue_free()
			_ready())
		q.add_child(b)
	add_child(q)
	_check("Invert Y", s.invert_y, func(v): s.invert_y = v)
	_check("Show FPS", s.show_fps, func(v): s.show_fps = v)
	_check("Touch controls", Game.use_touch(), func(v): s.touch_controls = 1 if v else 0)


func _commit() -> void:
	Game.apply_settings()
	Game.save_game()


func _slider(text: String, a: float, b: float, val: float, cb: Callable, step := 0.01) -> void:
	var h := UiKit.hbox(10)
	var l := UiKit.label(text, 18)
	l.custom_minimum_size = Vector2(250, 0)
	h.add_child(l)
	var sl := UiKit.slider(a, b, val, step)
	sl.custom_minimum_size = Vector2(220, 28)
	sl.value_changed.connect(func(v):
		cb.call(v)
		_commit())
	h.add_child(sl)
	add_child(h)


func _check(text: String, val: bool, cb: Callable) -> void:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = val
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 18)
	c.toggled.connect(func(v):
		cb.call(v)
		_commit())
	add_child(c)
