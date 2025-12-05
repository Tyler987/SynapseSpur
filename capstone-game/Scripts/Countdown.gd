extends Control

const GAME_SCENE := "res://Map1/World1.tscn"

@onready var label: Label = %CountdownLabel
@onready var timer: Timer = %TickTimer

var count: int = 5

func _ready() -> void:
	# Initialize the text
	_update_label()
	# Connect timer timeout
	timer.timeout.connect(_on_timer_timeout)
	# Start the countdown
	timer.start()


func _on_timer_timeout() -> void:
	count -= 1

	if count > 0:
		_update_label()
	elif count == 0:
		label.text = "GO!"
	else:
		# After GO, stop timer and change to game scene
		timer.stop()
		if ResourceLoader.exists(GAME_SCENE):
			get_tree().change_scene_to_file(GAME_SCENE)
		else:
			push_warning("Game scene not found at: %s" % GAME_SCENE)


func _update_label() -> void:
	label.text = str(count)
