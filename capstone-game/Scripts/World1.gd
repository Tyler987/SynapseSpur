extends Node3D

@onready var pause_menu: Control = $UI/PauseMenu
# @onready var label: Label = $CenterContainer/CountdownText

var count := 5

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()

func _toggle_pause() -> void:
	if get_tree().paused:
		pause_menu.hide_pause_menu()
	else:
		pause_menu.show_pause_menu()

func _ready() -> void:
	_start_countdown()

func _start_countdown() -> void:
	var countdown_scene = preload("res://scenes/Countdown.tscn")
	var countdown = countdown_scene.instantiate()
	add_child(countdown)
