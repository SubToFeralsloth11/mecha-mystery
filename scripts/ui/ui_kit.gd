class_name UiKit
## Theme + small widget factory so every screen shares one look.

const TITLE_FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const BODY_FONT := preload("res://assets/fonts/Nunito.ttf")
const ACCENT := Color(0.33, 0.85, 1.0)
const DANGER := Color(1.0, 0.36, 0.33)
const GOOD := Color(0.45, 0.95, 0.55)
const GOLD := Color(1.0, 0.82, 0.3)
const PANEL_BG := Color(0.07, 0.08, 0.12, 0.86)

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	var body := FontVariation.new()
	body.base_font = BODY_FONT
	body.variation_opentype = {"wght": 700}
	t.default_font = body
	t.default_font_size = 20
	t.set_color("font_color", "Label", Color(0.95, 0.96, 1.0))
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.8))
	t.set_constant("outline_size", "Label", 4)
	# buttons
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 14
		sb.corner_radius_top_right = 14
		sb.corner_radius_bottom_left = 14
		sb.corner_radius_bottom_right = 14
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		match state:
			"normal": sb.bg_color = Color(0.16, 0.19, 0.28, 0.95)
			"hover": sb.bg_color = Color(0.22, 0.27, 0.4, 1.0)
			"pressed": sb.bg_color = Color(0.12, 0.14, 0.2, 1.0)
			"disabled": sb.bg_color = Color(0.12, 0.12, 0.14, 0.7)
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
				sb.border_color = ACCENT
				sb.set_border_width_all(2)
				sb.draw_center = false
		if state != "focus":
			sb.border_color = Color(1, 1, 1, 0.12)
			sb.set_border_width_all(2)
			sb.border_width_bottom = 5
			sb.shadow_color = Color(0, 0, 0, 0.3)
			sb.shadow_size = 4
		t.set_stylebox(state, "Button", sb)
	var tf := FontVariation.new()
	tf.base_font = TITLE_FONT
	t.set_font("font", "Button", tf)
	t.set_font_size("font_size", "Button", 24)
	t.set_color("font_color", "Button", Color(1, 1, 1))
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.5))
	t.set_constant("outline_size", "Button", 3)
	var panel := StyleBoxFlat.new()
	panel.bg_color = PANEL_BG
	panel.set_corner_radius_all(18)
	panel.set_content_margin_all(18)
	panel.border_color = Color(1, 1, 1, 0.08)
	panel.set_border_width_all(2)
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 10
	t.set_stylebox("panel", "PanelContainer", panel)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(1, 1, 1, 0.15)
	slider.set_corner_radius_all(6)
	slider.content_margin_top = 4
	slider.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider)
	var fill := slider.duplicate()
	fill.bg_color = ACCENT
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0, 0, 0, 0.4)
	le.set_corner_radius_all(10)
	le.set_content_margin_all(10)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le)
	var ob := StyleBoxFlat.new()
	ob.bg_color = Color(0.16, 0.19, 0.28, 0.95)
	ob.set_corner_radius_all(12)
	ob.set_content_margin_all(10)
	t.set_stylebox("normal", "OptionButton", ob)
	t.set_stylebox("hover", "OptionButton", ob)
	t.set_stylebox("pressed", "OptionButton", ob)
	_theme = t
	return t


static func title_font(size: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = TITLE_FONT
	return f


static func label(text: String, size := 20, col := Color.WHITE, title := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	if title:
		l.add_theme_font_override("font", title_font(size))
		l.add_theme_constant_override("outline_size", maxi(4, size / 7))
	return l


static func button(text: String, col := Color(0.16, 0.19, 0.28), size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	if col != Color(0.16, 0.19, 0.28):
		for state in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = theme().get_stylebox(state, "Button").duplicate()
			sb.bg_color = col if state == "normal" else (col.lightened(0.15) if state == "hover" else col.darkened(0.2))
			b.add_theme_stylebox_override(state, sb)
	b.mouse_entered.connect(func(): Sfx.play("ui_hover", -10.0))
	b.pressed.connect(func(): Sfx.play("ui_click", -6.0))
	b.focus_mode = Control.FOCUS_NONE
	return b


static func panel() -> PanelContainer:
	return PanelContainer.new()


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func swatch(c: Color, size := 36) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(size, size)
	return r


static func slider(minv: float, maxv: float, val: float, step := 0.01) -> HSlider:
	var s := HSlider.new()
	s.min_value = minv
	s.max_value = maxv
	s.step = step
	s.value = val
	s.custom_minimum_size = Vector2(160, 28)
	s.focus_mode = Control.FOCUS_NONE
	return s


## Anchor `c` to `preset` and place it at `off` (relative to the anchor point) with size `sz`.
static func place(c: Control, preset: int, off: Vector2, sz: Vector2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y


## Shrink `c` (never grow) so it fits inside `avail` minus `margin`; returns the scale used.
static func fit(c: Control, avail: Vector2, margin := 16.0) -> float:
	c.scale = Vector2.ONE
	c.reset_size()
	var sz := c.get_combined_minimum_size().max(c.size)
	if sz.x <= 0.0 or sz.y <= 0.0:
		return 1.0
	var s := minf(1.0, minf((avail.x - margin * 2.0) / sz.x, (avail.y - margin * 2.0) / sz.y))
	c.scale = Vector2(s, s)
	return s


## Fit and centre `c` (top-left anchored) inside `avail`.
static func fit_center(c: Control, avail: Vector2, margin := 16.0) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var s := fit(c, avail, margin)
	c.position = (avail - c.size * s) * 0.5
