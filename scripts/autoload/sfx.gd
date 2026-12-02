extends Node
## Pooled 2D/3D sound effects and crossfading music.

const NAMES := ["step_0", "step_1", "step_2", "step_3", "jump", "land", "knife_swing", "knife_stab", "knife_throw", "knife_draw",
	"gunshot", "gun_reload", "robot_break", "coin", "ui_click", "ui_hover", "ui_buy", "role_reveal", "spray", "eyedrop", "pose",
	"hammer_swing", "hammer_hit", "found", "pulse", "ping", "taunt", "beep", "go", "chat", "pickup", "scream", "win", "lose"]
const MUSIC := ["music_menu", "music_murder", "music_chameleon", "music_hunt"]

var streams := {}
var _p2d: Array[AudioStreamPlayer] = []
var _p3d: Array[AudioStreamPlayer3D] = []
var _i2d := 0
var _i3d := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name := ""
var listener_pos := Vector3.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES + MUSIC:
		var s: AudioStream = load("res://assets/audio/%s.wav" % n)
		if s is AudioStreamWAV and n.begins_with("music"):
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		streams[n] = s
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_p2d.append(p)
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 45.0
		p.attenuation_filter_cutoff_hz = 9000
		add_child(p)
		_p3d.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	add_child(_music_a)
	add_child(_music_b)


func play(n: String, vol_db := 0.0, pitch := 1.0) -> void:
	if not streams.has(n):
		return
	var p := _p2d[_i2d]
	_i2d = (_i2d + 1) % _p2d.size()
	p.stream = streams[n]
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func play3d(n: String, pos: Vector3, vol_db := 0.0, pitch_var := 0.08) -> void:
	if not streams.has(n):
		return
	if pos.distance_squared_to(listener_pos) > 45.0 * 45.0:
		return
	var p := _p3d[_i3d]
	_i3d = (_i3d + 1) % _p3d.size()
	p.stream = streams[n]
	p.global_position = pos
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func music(n: String, fade := 1.2) -> void:
	if n == _music_name:
		return
	_music_name = n
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	var vol := linear_to_db(maxf(Game.settings.music_volume * 0.6, 0.0001))
	if n != "" and streams.has(n):
		_music_a.stream = streams[n]
		_music_a.volume_db = -40.0
		_music_a.play()
		create_tween().tween_property(_music_a, "volume_db", vol, fade)
	var t := create_tween()
	t.tween_property(_music_b, "volume_db", -50.0, fade)
	t.tween_callback(_music_b.stop)


func refresh_music_volume() -> void:
	if _music_a.playing:
		_music_a.volume_db = linear_to_db(maxf(Game.settings.music_volume * 0.6, 0.0001))
