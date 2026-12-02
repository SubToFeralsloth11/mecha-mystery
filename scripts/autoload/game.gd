extends Node
## Global state: settings, save data, cosmetics catalog, input map, platform info.

signal settings_changed
signal coins_changed

const SAVE_PATH := "user://save.cfg"

var is_web := OS.has_feature("web")
var is_mobile := false
var is_headless := DisplayServer.get_name() == "headless"
var compat := false

# --- persistent ---
var coins := 0
var xp := 0
var owned: Array = ["color_white", "hat_none", "knife_classic", "gun_classic"]
var equipped := {"color": "color_white", "hat": "hat_none", "knife": "knife_classic", "gun": "gun_classic"}
var player_name := "Player"
var stats := {"mm_games": 0, "mm_wins": 0, "mm_kills": 0, "ch_games": 0, "ch_found": 0, "ch_survived": 0}
var settings := {
	"quality": 2, # 0 low 1 medium 2 high
	"sensitivity": 1.0,
	"fov": 75.0,
	"invert_y": false,
	"master_volume": 0.85,
	"music_volume": 0.55,
	"show_fps": false,
	"touch_controls": -1, # -1 auto
}

# --- match setup (from menu) ---
var match_config := {"mode": "murder", "map": "mansion", "bots": 7, "difficulty": 1, "infection": false, "player_role": "random"}

# touch input shared with the player controller
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var touch_buttons := {}

const COLORS := {
	"color_white": ["Classic White", "#f0f0f0", 0],
	"color_red": ["Rocket Red", "#d6383a", 60],
	"color_blue": ["Cobalt", "#2f6fd6", 60],
	"color_green": ["Mint", "#3fbf7f", 60],
	"color_yellow": ["Sunny", "#f2c230", 60],
	"color_purple": ["Grape", "#8a4fd6", 90],
	"color_pink": ["Bubblegum", "#f07ab8", 90],
	"color_orange": ["Tangerine", "#f08a2a", 90],
	"color_black": ["Stealth", "#2a2b30", 150],
	"color_gold": ["Golden Boy", "#d9a62b", 400],
}
const HATS := {
	"hat_none": ["No Hat", "", 0],
	"hat_cap": ["Ball Cap", "res://assets/models/hat_cap.glb", 80],
	"hat_party": ["Party Cone", "res://assets/models/hat_party.glb", 120],
	"hat_headphones": ["Headphones", "res://assets/models/hat_headphones.glb", 180],
	"hat_tophat": ["Top Hat", "res://assets/models/hat_tophat.glb", 250],
	"hat_crown": ["Crown", "res://assets/models/hat_crown.glb", 500],
	"hat_halo": ["Halo", "res://assets/models/hat_halo.glb", 800],
}
const KNIVES := {
	"knife_classic": ["Classic", "#c9cdd2", 0, 0.0],
	"knife_ruby": ["Ruby", "#e0283c", 150, 0.6],
	"knife_toxic": ["Toxic", "#5dff4a", 250, 1.4],
	"knife_void": ["Void", "#7a3cff", 400, 1.8],
	"knife_gold": ["Golden", "#ffc93a", 600, 0.8],
}
const GUNS := {
	"gun_classic": ["Classic", "#3a3d44", 0, 0.0],
	"gun_ice": ["Frost", "#7fd8ff", 150, 1.0],
	"gun_lava": ["Lava", "#ff5a1f", 300, 1.6],
	"gun_gold": ["Golden", "#ffc93a", 600, 0.8],
}

var _name_first := ["shadow", "pixel", "nova", "turbo", "kenji", "lily", "max", "zoe", "dino", "bacon", "noodle", "mochi",
	"ghost", "frosty", "blaze", "cosmo", "toast", "sky", "ruby", "leo", "milo", "ivy", "jax", "luna", "otto", "pip", "rex", "sage",
	"bean", "taco", "waffle", "nugget", "spud", "echo", "volt", "byte", "rusty", "sparky", "gizmo", "bolt"]
var _name_tags := ["gamer", "pro", "yt", "xd", "ttv", "real", "official", "_rbx", "boi", "chan", "kid", "god", "sus", "lol"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	is_mobile = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if is_web and DisplayServer.is_touchscreen_available():
		is_mobile = true
	if is_web:
		settings.quality = 1
	if is_mobile:
		settings.quality = 0
	_setup_input()
	print("platform: web=%s mobile=%s touchscreen=%s renderer=%s" % [is_web, is_mobile, DisplayServer.is_touchscreen_available(), RenderingServer.get_current_rendering_method()])
	load_game()
	apply_settings()


func use_touch() -> bool:
	if settings.touch_controls == -1:
		return is_mobile
	return settings.touch_controls == 1


# ---------------- input ----------------
func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		if k is int and k < 10:
			var mb := InputEventMouseButton.new()
			mb.button_index = k
			InputMap.action_add_event(action, mb)
		else:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_add_key("move_forward", [KEY_W, KEY_UP])
	_add_key("move_back", [KEY_S, KEY_DOWN])
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("jump", [KEY_SPACE])
	_add_key("sprint", [KEY_SHIFT])
	_add_key("crouch", [KEY_CTRL, KEY_C])
	_add_key("primary", [MOUSE_BUTTON_LEFT])
	_add_key("secondary", [MOUSE_BUTTON_RIGHT])
	_add_key("throw", [KEY_E])
	_add_key("toggle_weapon", [KEY_Q, KEY_1])
	_add_key("paint_mode", [KEY_F])
	_add_key("eyedrop", [KEY_R])
	_add_key("pose_next", [KEY_G])
	_add_key("taunt", [KEY_T])
	_add_key("pulse", [KEY_V])
	_add_key("scoreboard", [KEY_TAB])
	_add_key("pause", [KEY_ESCAPE, KEY_P])
	_add_key("chat_emote", [KEY_Z])
	_add_key("undo", [KEY_Y])


# ---------------- save ----------------
func save_game() -> void:
	var cf := ConfigFile.new()
	cf.set_value("p", "coins", coins)
	cf.set_value("p", "xp", xp)
	cf.set_value("p", "owned", owned)
	cf.set_value("p", "equipped", equipped)
	cf.set_value("p", "name", player_name)
	cf.set_value("p", "stats", stats)
	cf.set_value("p", "settings", settings)
	cf.save(SAVE_PATH)


func load_game() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	coins = cf.get_value("p", "coins", 0)
	xp = cf.get_value("p", "xp", 0)
	owned = cf.get_value("p", "owned", owned)
	var eq: Dictionary = cf.get_value("p", "equipped", equipped)
	equipped.merge(eq, true)
	player_name = cf.get_value("p", "name", player_name)
	stats.merge(cf.get_value("p", "stats", {}), true)
	var st: Dictionary = cf.get_value("p", "settings", {})
	settings.merge(st, true)


func add_coins(n: int) -> void:
	coins += n
	coins_changed.emit()


func add_xp(n: int) -> void:
	xp += n


func level() -> int:
	return int(floor(sqrt(xp / 50.0))) + 1


func level_progress() -> float:
	var l := level()
	var lo := (l - 1) * (l - 1) * 50.0
	var hi := l * l * 50.0
	return clampf((xp - lo) / (hi - lo), 0.0, 1.0)


func buy(id: String, price: int) -> bool:
	if owned.has(id) or coins < price:
		return false
	coins -= price
	owned.append(id)
	coins_changed.emit()
	save_game()
	return true


func apply_settings() -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(settings.master_volume, 0.0001)))
	settings_changed.emit()


# ---------------- helpers ----------------
func random_bot_name(used: Dictionary) -> String:
	for _i in 50:
		var n := ""
		var r := randf()
		var first: String = _name_first.pick_random()
		if r < 0.25:
			n = first.capitalize() + str(randi_range(1, 999))
		elif r < 0.45:
			n = "xX_" + first.capitalize() + "_Xx"
		elif r < 0.65:
			n = first + "_" + _name_tags.pick_random()
		elif r < 0.8:
			n = first.capitalize() + _name_first.pick_random().capitalize()
		elif r < 0.9:
			n = first + str(randi_range(2008, 2016))
		else:
			n = first.to_upper()
		if not used.has(n):
			used[n] = true
			return n
	return "Bot" + str(randi() % 1000)


func color_of(id: String) -> Color:
	return Color(COLORS.get(id, COLORS["color_white"])[1])
