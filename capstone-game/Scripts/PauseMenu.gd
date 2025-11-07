extends CanvasLayer

@export_file("*.tscn") var main_menu_scene_path := "res://scenes/MainMenu.tscn"
@export_file("*.tscn") var settings_scene_path := "res://scenes/Settings.tscn"

@onready var resume_button: Button = %ResumeButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton

var is_open := false

func _ready() -> void:
	hide()
	resume_button.pressed.connect(_on_resume_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func open_pause_menu() -> void:
	is_open = true
	get_tree().paused = true
	show()
	resume_button.grab_focus()

func close_pause_menu() -> void:
	is_open = false
	get_tree().paused = false
	hide()

func _on_resume_pressed() -> void:
	close_pause_menu()

func _on_settings_pressed() -> void:
	# Optional behavior:
	# - unpause and go to Settings scene
	# OR keep paused and change scene
	get_tree().paused = false
	get_tree().change_scene_to_file(settings_scene_path)

func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_scene_path)
