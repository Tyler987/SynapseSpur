# aidan hadley 2026
# used to toggle controls really
extends CanvasLayer

@onready var controls: VBoxContainer = %ToggleableControls

func _ready() -> void:
	controls.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_shortcuts"):
		# print(controls.hidden)
		if controls.visible:
			controls.hide()
		else:
			controls.show()
	
