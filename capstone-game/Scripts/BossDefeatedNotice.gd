extends Control

@onready var label: Label = $CenterContainer/Label

func _ready() -> void:
	visible = false

func show_notice() -> void:
	visible = true
	label.text = "Next Room Unlocked!"

	await get_tree().create_timer(3.0).timeout
	visible = false
