extends Control

@onready var play_btn: Button = %Play
@onready var settings_btn: Button = %Settings
@onready var quit_btn: Button = %Quit  # <-- ADD THIS LINE
@onready var chars_btn: Button = %Characters if has_node("%Characters") else null

const GAME_SCENE_PATH = "res://Map1/World1.tscn"
const SETTINGS_SCENE_PATH = "res://scenes/Settings.tscn"
const CHAR_SELECT_SCENE_PATH = "res://scenes/CharacterSelection.tscn"

func _ready() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	MusicManager.play_title_music()
	
	play_btn.pressed.connect(_on_play_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	
	# Make keyboard/controller start on the Play button
	play_btn.grab_focus()

func _on_play_pressed() -> void:
	# Go to character selection first
	if ResourceLoader.exists(CHAR_SELECT_SCENE_PATH):
		get_tree().change_scene_to_file(CHAR_SELECT_SCENE_PATH)
	else:
		push_warning("Character selection scene not found at: %s" % CHAR_SELECT_SCENE_PATH)

func _on_settings_pressed() -> void:
	print("Opening settings")
	get_tree().change_scene_to_file(SETTINGS_SCENE_PATH)

func _on_quit_pressed() -> void:
	get_tree().quit()
