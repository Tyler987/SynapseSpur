extends Control

const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
const SETTINGS_SCENE := "res://scenes/Settings.tscn"

@onready var resume_btn: Button = %ResumeButton
@onready var settings_btn: Button = %SettingsButton
@onready var quit_btn: Button = %QuitButton

func _ready() -> void:
	visible = false
	resume_btn.pressed.connect(_on_resume_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

func show_pause_menu() -> void:
	visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	resume_btn.grab_focus()

func hide_pause_menu() -> void:
	visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_resume_pressed() -> void:
	hide_pause_menu()

func _on_settings_pressed() -> void:
	var settings_scene = preload(SETTINGS_SCENE)
	var settings_instance = settings_scene.instantiate()
	settings_instance.return_to = "pause_menu"
	get_parent().add_child(settings_instance)
	hide()

func _on_quit_pressed() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if ResourceLoader.exists(MAIN_MENU_SCENE):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	else:
		push_warning("Main menu scene not found at: %s" % MAIN_MENU_SCENE)
