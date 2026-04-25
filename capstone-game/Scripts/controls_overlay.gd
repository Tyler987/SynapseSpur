# aidan hadley 2026
# used to toggle controls really
extends CanvasLayer

@onready var controls: VBoxContainer = %ToggleableControls
@onready var controls_toggle_label: Label = $"MarginContainer/VBoxContainer/Label11"

func _ready() -> void:
	_refresh_control_labels()
	controls.hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_shortcuts"):
		# print(controls.hidden)
		if controls.visible:
			controls.hide()
		else:
			_refresh_control_labels()
			controls.show()

func _refresh_control_labels() -> void:
	controls_toggle_label.text = "%s - Show/hide controls" % InputPromptUtils.action_text("toggle_shortcuts")

	for child in controls.get_children():
		child.queue_free()

	_add_label("Controls:")
	_add_label("%s - Move" % InputPromptUtils.action_list_text(["move_forward", "move_left", "move_backward", "move_right"]))
	_add_label("%s - Pause" % InputPromptUtils.action_text("pause"))
	_add_label("%s - Dash" % InputPromptUtils.action_text("dash"))
	_add_label("%s - Fly" % InputPromptUtils.action_text("fly_toggle"))
	_add_label("%s - Upwards" % InputPromptUtils.action_text("jump"))
	_add_label("%s - Downwards" % InputPromptUtils.action_text("ui_down"))
	_add_label("%s - Shoot" % InputPromptUtils.action_text("shoot"))
	_add_label("%s - Use item" % InputPromptUtils.action_text("use_item"))
	_add_label("Scroll Wheel - Change item from hotbar")
	_add_label("%s - Swap weapon" % InputPromptUtils.action_text("swap_weapon"))
	_add_label("%s - Pickup item" % InputPromptUtils.action_text("pickup"))
	_add_label("%s - Drop item" % InputPromptUtils.action_text("drop"))
	_add_label("Debug/Testing")
	_add_label("%s - Kill all enemies" % InputPromptUtils.action_text("kill_all_enemies"))
	_add_label("%s - Skip to boss wave" % InputPromptUtils.action_text("skip_to_boss_wave"))
	_add_label("%s - Advance to next room" % InputPromptUtils.action_text("advance_room"))
	_add_label("%s - Query if player is in current room" % InputPromptUtils.action_text("check_in_room"))

func _add_label(text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	controls.add_child(label)
	
