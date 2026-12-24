extends Node

signal game_over
signal game_won

const NUMS_COIN_TO_WIN = 5
const SOUND_DIR := "res://Assets/Sound/"
var coins := 0
var ended := false

var mode := "menu" # menu | game | bad | good
var enemy_near := false
var music: AudioStreamPlayer
var current_track := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	add_child(music)
	set_mode("menu")

func set_mode(m: String) -> void:
	mode = m
	if m != "game":
		enemy_near = false
	_update_music()

# Quai lai gan (<13) -> nhac Enemy, ra xa (>15) -> nhac Normal
func set_enemy_near(near: bool) -> void:
	if enemy_near == near: return
	enemy_near = near
	_update_music()

func _update_music() -> void:
	var track := "Menu"
	match mode:
		"game": track = "Enemy" if enemy_near else "Normal"
		"bad": track = "BadEnd"
		"good": track = "GoodEnd"
	if track == current_track: return
	current_track = track
	var s := load(SOUND_DIR + track + ".mp3") as AudioStreamMP3
	if s == null: return
	s.loop = track in ["Menu", "Normal", "Enemy"]
	music.stream = s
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
