class_name ResultsScreen
extends CanvasLayer
## End-of-match summary with rewards and the final table.

signal again
signal to_menu

var summary := {}


func _ready() -> void:
	layer = 40
	var root := ColorRect.new()
	root.color = Color(0.03, 0.04, 0.07, 0.82)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.theme()
	add_child(root)
	var p := UiKit.panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(p)
	var v := UiKit.vbox(12)
	p.add_child(v)
	var won: bool = summary.get("won", false)
	var title := "VICTORY" if won else "DEFEAT"
	if summary.mode == "chameleon":
		title = "#%d PLACE" % summary.get("rank", 1)
	v.add_child(UiKit.label(title, 72, UiKit.GOOD if won else UiKit.DANGER, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.label(summary.get("text", ""), 24, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	if summary.mode == "murder":
		var info := "Murderer: %s    Sheriff: %s" % [summary.murderer, summary.sheriff]
		if summary.hero != "":
			info += "    Hero: %s" % summary.hero
		v.add_child(UiKit.label(info, 18, Color(0.8, 0.85, 0.95), false, HORIZONTAL_ALIGNMENT_CENTER))
	var rw := UiKit.hbox(30)
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_child(UiKit.label("+%d coins" % summary.get("coins", 0), 30, UiKit.GOLD, true))
	rw.add_child(UiKit.label("+%d XP" % summary.get("xp", 0), 30, UiKit.ACCENT, true))
	v.add_child(rw)
	var g := GridContainer.new()
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 4)
	var cols: Array
	if summary.mode == "murder":
		cols = [["name", "Robot"], ["role", "Role"], ["alive", "Status"], ["coins", "Coins"], ["kills", "Kills"]]
	else:
		cols = [["name", "Robot"], ["score", "Points"]]
	g.columns = cols.size()
	for c in cols:
		g.add_child(UiKit.label(c[1], 18, Color(0.7, 0.75, 0.85), true))
	for r in summary.get("rows", []):
		for c in cols:
			var val = r.get(c[0], "")
			var txt := str(val)
			var col := Color.WHITE
			if c[0] == "name":
				col = (r.color as Color).lightened(0.3)
				if r.you:
					txt += " (you)"
			elif c[0] == "alive":
				txt = "survived" if val else "eliminated"
				col = UiKit.GOOD if val else UiKit.DANGER
			elif c[0] == "role":
				txt = str(val).to_upper()
				col = {"MURDERER": UiKit.DANGER, "SHERIFF": Color(0.4, 0.7, 1), "HERO": Color(0.4, 0.9, 1)}.get(txt, Color.WHITE)
			g.add_child(UiKit.label(txt, 18, col))
	v.add_child(g)
	var lvl := UiKit.label("Level %d" % Game.level(), 22, UiKit.ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(lvl)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(400, 14)
	bar.show_percentage = false
	bar.value = Game.level_progress() * 100.0
	v.add_child(bar)
	var h := UiKit.hbox(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := UiKit.button("PLAY AGAIN", Color(0.2, 0.55, 0.3), 28)
	a.pressed.connect(func(): again.emit())
	var m := UiKit.button("MAIN MENU", Color(0.2, 0.25, 0.4), 28)
	m.pressed.connect(func(): to_menu.emit())
	h.add_child(a)
	h.add_child(m)
	v.add_child(h)
	var s := UiKit.fit(p, root.size)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.position = (root.size - p.size) * 0.5
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.8, 0.8) * s
	create_tween().tween_property(p, "scale", Vector2(s, s), 0.3).set_trans(Tween.TRANS_BACK)
