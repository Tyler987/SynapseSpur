# aidan hadley
# used for debugging
extends Node3D

func _ready() -> void:
	print("debug begin")

@onready var pause_menu: CanvasLayer = $PauseMenu

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()

func _toggle_pause() -> void:
	if pause_menu.is_open:
		pause_menu.close_pause_menu()
	else:
		pause_menu.open_pause_menu()
