extends Node3D

@onready var pause_menu: Control = $UI/PauseMenu

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()

func _toggle_pause() -> void:
	if get_tree().paused:
		pause_menu.hide_pause_menu()
	else:
		pause_menu.show_pause_menu()
