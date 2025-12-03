extends Control

@onready var play_btn: Button      = %Play
@onready var settings_btn: Button  = %Settings
@onready var chars_btn: Button     = %Characters

# TODO: change these to your real scene paths
const GAME_SCENE_PATH        := "res://scenes/start.tscn"
const SETTINGS_SCENE_PATH    := "res://scenes/Settings.tscn"
const CHAR_SELECT_SCENE_PATH := "res://scenes/CharacterSelection.tscn"

func _ready() -> void:
	# Connect button presses
	play_btn.pressed.connect(_on_play_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	chars_btn.pressed.connect(_on_characters_pressed)

	# Make keyboard/controller start on the Play button
	play_btn.grab_focus()

func _on_play_pressed() -> void:
	if ResourceLoader.exists(GAME_SCENE_PATH):
		get_tree().change_scene_to_file(GAME_SCENE_PATH)
	else:
		push_warning("Game scene not found at: %s" % GAME_SCENE_PATH)

func _on_settings_pressed() -> void:
	if ResourceLoader.exists(SETTINGS_SCENE_PATH):
		get_tree().change_scene_to_file(SETTINGS_SCENE_PATH)
	else:
		push_warning("Settings scene not found at: %s" % SETTINGS_SCENE_PATH)

func _on_characters_pressed() -> void:
	if ResourceLoader.exists(CHAR_SELECT_SCENE_PATH):
		get_tree().change_scene_to_file(CHAR_SELECT_SCENE_PATH)
	else:
		push_warning("Character selection scene not found at: %s" % CHAR_SELECT_SCENE_PATH)
