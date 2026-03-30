extends Control

const GAME_SCENE := "res://Map1/World1.tscn"

const COUNTDOWN_SCENE := "res://scenes/Bootstrap.tscn"
 
@onready var start_game_btn: Button = %StartGame   

func _ready() -> void:
	if start_game_btn:
		start_game_btn.pressed.connect(_on_start_game_pressed)
		start_game_btn.grab_focus()
	else:
		push_error("CharacterSelection: StartGame button not found.")

func _on_start_game_pressed() -> void:
	print("Start Game pressed → loading World1")
	
	if ResourceLoader.exists(GAME_SCENE):
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		push_warning("Game scene not found at: %s" % GAME_SCENE)
