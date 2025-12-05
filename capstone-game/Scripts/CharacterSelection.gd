extends Control

const COUNTDOWN_SCENE := "res://scenes/Countdown.tscn"
 
@onready var start_game_btn: Button = %StartGame   


func _ready() -> void:
	# Safety checks so we see problems in the Output if something is wrong
	if start_game_btn:
		start_game_btn.pressed.connect(_on_start_game_pressed)
	else:
		push_error("CharacterSelection: StartGame button not found. Make sure the node is named 'StartGame' and marked as a unique name (*)")

	
	if start_game_btn:
		start_game_btn.grab_focus()


func _on_start_game_pressed() -> void:
	print("Start Game pressed → going to Countdown")
	if ResourceLoader.exists(COUNTDOWN_SCENE):
		get_tree().change_scene_to_file(COUNTDOWN_SCENE)
	else:
		push_warning("Countdown scene not found at: %s" % COUNTDOWN_SCENE)
