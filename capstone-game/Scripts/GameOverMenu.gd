extends CanvasLayer

const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"
const GAME_SCENE := "res://Map1/World1.tscn"

@onready var restart_btn: Button = %RestartButton
@onready var main_menu_btn: Button = %MainMenuButton
@onready var exit_btn: Button = %ExitButton

func _ready() -> void:
	visible = false

	restart_btn.pressed.connect(_on_restart_pressed)
	main_menu_btn.pressed.connect(_on_main_menu_pressed)
	exit_btn.pressed.connect(_on_exit_pressed)

func show_game_over_menu() -> void:
	visible = true
	get_tree().paused = true
	restart_btn.grab_focus()

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func _on_exit_pressed() -> void:
	get_tree().quit()
