# aidan hadley 2026
extends Node

const MUSIC_ATTENUATION_DB := -12.0

const TITLE_INTROS := [
	"res://MusicManagement/titlescreen/title_intro.ogg",
]

const TITLE_LOOPS := [
	"res://MusicManagement/titlescreen/title_loop_1.ogg",
	"res://MusicManagement/titlescreen/title_loop_2.ogg",
]

const GAME_INTROS := [
	"res://MusicManagement/game/game_main.ogg",
]

const GAME_LOOPS := [
	"res://MusicManagement/game/game_loop_1.ogg",
]

const COUNTDOWN_LOOPS := [
	"res://MusicManagement/waiting/wind.ogg",
]

var intro_player: AudioStreamPlayer
var loop_player: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var current_mode := ""
var last_loop := ""

func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS

	intro_player = AudioStreamPlayer.new()
	intro_player.name = "IntroPlayer"
	intro_player.bus = "Music"
	intro_player.volume_db = MUSIC_ATTENUATION_DB
	intro_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(intro_player)
	intro_player.finished.connect(_on_intro_finished)

	loop_player = AudioStreamPlayer.new()
	loop_player.name = "LoopPlayer"
	loop_player.bus = "Music"
	loop_player.volume_db = MUSIC_ATTENUATION_DB
	loop_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(loop_player)
	loop_player.finished.connect(_on_loop_finished)

func play_title_music() -> void:
	_play_music("title", TITLE_INTROS, TITLE_LOOPS)

func play_game_music() -> void:
	_play_music("game", GAME_INTROS, GAME_LOOPS)

func play_countdown_music() -> void:
	_play_music("countdown", [], COUNTDOWN_LOOPS)

func stop_music() -> void:
	current_mode = ""
	last_loop = ""
	intro_player.stop()
	loop_player.stop()

func _play_music(mode: String, intros: Array, loops: Array) -> void:
	if current_mode == mode and (intro_player.playing or loop_player.playing):
		return

	current_mode = mode
	last_loop = ""
	intro_player.stop()
	loop_player.stop()

	if intros.size() > 0:
		intro_player.stream = load(intros[rng.randi_range(0, intros.size() - 1)])
		intro_player.play()
	else:
		_play_random_loop(loops)

func _on_intro_finished() -> void:
	if current_mode == "title":
		_play_random_loop(TITLE_LOOPS)
	elif current_mode == "game":
		_play_random_loop(GAME_LOOPS)
	elif current_mode == "countdown":
		_play_random_loop(COUNTDOWN_LOOPS)

func _on_loop_finished() -> void:
	if current_mode == "title":
		_play_random_loop(TITLE_LOOPS)
	elif current_mode == "game":
		_play_random_loop(GAME_LOOPS)
	elif current_mode == "countdown":
		_play_random_loop(COUNTDOWN_LOOPS)

func _play_random_loop(loop_list: Array) -> void:
	if loop_list.is_empty():
		return

	var choices := loop_list.filter(func(path): return path != last_loop)
	if choices.is_empty():
		choices = loop_list

	var next_track: String = choices[rng.randi_range(0, choices.size() - 1)]
	last_loop = next_track
	loop_player.stream = load(next_track)
	loop_player.play()
