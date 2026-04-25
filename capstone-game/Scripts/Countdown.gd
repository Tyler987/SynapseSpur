extends CanvasLayer

signal finished

@onready var label: Label = %CountdownLabel
@onready var timer: Timer = %TickTimer

var count: int = 5

func _ready() -> void:
	_update_label()
	timer.timeout.connect(_on_timer_timeout)
	timer.start()
	MusicManager.play_countdown_music()

func _on_timer_timeout() -> void:
	count -= 1

	if count > 0:
		_update_label()
	elif count == 0:
		label.text = "GO!"
	else:
		timer.stop()
		await get_tree().create_timer(0.5).timeout
		finished.emit()
		queue_free()

func _update_label() -> void:
	label.text = str(count)
