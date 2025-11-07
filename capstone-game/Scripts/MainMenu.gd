extends Control

@export_file("*.tscn") var game_scene_path := "res://start.tscn"
@export_file("*.tscn") var settings_scene_path := "res://scenes/Settings.tscn"

@onready var btn_start: Button = %StartGame
@onready var btn_settings: Button = %Settings
@onready var btn_quit: Button = %Quit

func _ready() -> void:
	# Focus first button for keyboard/controller users
	btn_start.grab_focus()

	# Connect button signals
	btn_start.pressed.connect(_on_start_pressed)
	btn_settings.pressed.connect(_on_settings_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(game_scene_path)

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file(settings_scene_path)

func _on_quit_pressed() -> void:
	get_tree().quit()
