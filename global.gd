extends Node

signal game_over
signal game_won

const NUMS_COIN_TO_WIN = 5
const SOUND_DIR := "res://Assets/Sound/"
const CROSSFADE_DURATION := 1.2  # giay de crossfade muot giua nhac Normal va Enemy
const FADE_IN_DURATION := 2.0    # giay de nhac lon dan khi mo dau / bat dau man choi
const SILENT_GAIN := 0.0001      # ~ -80 dB
const MENU_MAX_GAIN := 0.8       # ~ -1.9 dB
const NORMAL_MAX_GAIN := 0.6     # ~ -4.4 dB (nhac Normal diu hon, khong bi gat)
const ENEMY_MAX_GAIN := 0.85     # ~ -1.4 dB

var coins := 0
var ended := false

var mode := "menu" # menu | game | bad | good
var enemy_near := false
var current_track := ""

var music: AudioStreamPlayer
var normal_player: AudioStreamPlayer
var enemy_player: AudioStreamPlayer
var enemy_mix := 0.0   # 0.0 = 100% Normal, 1.0 = 100% Enemy
var master_fade := 0.0 # 0.0 -> 1.0 fade-in khi vao Menu hoac bat dau Game

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	normal_player = AudioStreamPlayer.new()
	enemy_player = AudioStreamPlayer.new()
	add_child(music)
	add_child(normal_player)
	add_child(enemy_player)
	normal_player.stream = _load_loop("Normal")
	enemy_player.stream = _load_loop("Enemy")
	set_mode("menu")

func _load_loop(track: String) -> AudioStreamMP3:
	var s := load(SOUND_DIR + track + ".mp3") as AudioStreamMP3
	if s:
		s.loop = true
	return s

func _process(delta: float) -> void:
	var changed := false
	if mode == "menu" or mode == "game":
		if master_fade < 1.0:
			master_fade = move_toward(master_fade, 1.0, delta / FADE_IN_DURATION)
			changed = true
	if mode == "game":
		var target_mix := 1.0 if enemy_near else 0.0
		if not is_equal_approx(enemy_mix, target_mix):
			enemy_mix = move_toward(enemy_mix, target_mix, delta / CROSSFADE_DURATION)
			changed = true
	if changed:
		_apply_volumes()

func _apply_volumes() -> void:
	# Smooth ease cho cam giac tang am luong tu nhien
	var fade := master_fade * master_fade
	if mode == "menu":
		music.volume_db = linear_to_db(maxf(MENU_MAX_GAIN * fade, SILENT_GAIN))
	elif mode == "game":
		# Equal-power crossfade giu am luong tong the khong bi hut o giua
		var angle := enemy_mix * PI * 0.5
		var normal_gain := maxf(cos(angle) * NORMAL_MAX_GAIN * fade, SILENT_GAIN)
		var enemy_gain := maxf(sin(angle) * ENEMY_MAX_GAIN * fade, SILENT_GAIN)
		normal_player.volume_db = linear_to_db(normal_gain)
		enemy_player.volume_db = linear_to_db(enemy_gain)

		if enemy_mix >= 0.9999:
			normal_player.stream_paused = true
		elif enemy_mix <= 0.0001:
			enemy_player.stream_paused = true

func _ensure_playing(p: AudioStreamPlayer) -> void:
	if p.stream == null:
		return
	if p.stream_paused:
		p.stream_paused = false
	elif not p.playing:
		p.play()

func set_mode(m: String) -> void:
	mode = m
	if m != "game":
		enemy_near = false
	_update_music()

# Quai lai gan (<13) -> crossfade sang Enemy, ra xa (>15) -> crossfade ve Normal
func set_enemy_near(near: bool) -> void:
	if enemy_near == near:
		return
	enemy_near = near
	if mode == "game":
		current_track = "Enemy" if enemy_near else "Normal"
		_ensure_playing(enemy_player if enemy_near else normal_player)

func _update_music() -> void:
	if mode == "game":
		var target_track := "Enemy" if enemy_near else "Normal"
		current_track = target_track
		music.stop()
		enemy_mix = 0.0
		master_fade = 0.0
		normal_player.stop()
		enemy_player.stop()
		normal_player.stream_paused = false
		enemy_player.stream_paused = false
		_apply_volumes()
		if normal_player.stream:
			normal_player.play()
		if enemy_player.stream:
			enemy_player.play()
			enemy_player.stream_paused = true
		return

	normal_player.stop()
	enemy_player.stop()
	normal_player.stream_paused = false
	enemy_player.stream_paused = false
	enemy_mix = 0.0

	var track := "Menu"
	match mode:
		"bad": track = "BadEnd"
		"good": track = "GoodEnd"
	if track == current_track and music.playing:
		return
	current_track = track
	var s := load(SOUND_DIR + track + ".mp3") as AudioStreamMP3
	if s == null:
		return
	s.loop = (track == "Menu")
	music.stream = s
	if mode == "menu":
		master_fade = 0.0
		_apply_volumes()
	else:
		master_fade = 1.0
		music.volume_db = 0.0
	music.play()

func sfx(sound_name: String) -> void:
	var s := load(SOUND_DIR + sound_name + ".mp3") as AudioStream
	if s == null: return
	var p := AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func lose() -> void:
	if ended: return
	ended = true
	set_mode("bad")
	game_over.emit()

func win() -> void:
	if ended: return
	ended = true
	set_mode("good")
	game_won.emit()
