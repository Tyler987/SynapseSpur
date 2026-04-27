extends Control

const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"
var return_to = "main_menu"
const KEYBINDS_KEY := "keybinds"

# --- Node refs ---------------------------------------------------

@onready var difficulty_option: OptionButton = %DifficultyOption

@onready var slider_master: HSlider = %MasterVolume
@onready var slider_music: HSlider = %MusicVolume
@onready var slider_sfx: HSlider = %SfxVolume

@onready var label_master: Label = %MasterValue
@onready var label_music: Label = %MusicValue
@onready var label_sfx: Label = %SfxValue

@onready var back_button: Button = %Back
@onready var controls_vbox: VBoxContainer = $"RootMargin/RootVBox/Scroll/ContentVBox/ControlsPanel/ControlsVBox"

var _rebind_buttons: Dictionary = {}
var _pending_action: StringName = &""
var _is_building_ui := false

# --- Lifecycle ---------------------------------------------------

func _ready() -> void:
	MusicManager.play_title_music()
	difficulty_option.item_selected.connect(_on_difficulty_option_item_selected)
	slider_master.value_changed.connect(_on_master_volume_value_changed)
	slider_music.value_changed.connect(_on_music_volume_value_changed)
	slider_sfx.value_changed.connect(_on_sfx_volume_value_changed)
	back_button.pressed.connect(_on_back_pressed)

	_load_keybinds_from_save()
	_load_from_save()
	_build_controls_ui()

func _unhandled_input(event: InputEvent) -> void:
	if _pending_action == &"":
		return

	if event is InputEventMouseMotion:
		return

	if event is InputEventKey and (event as InputEventKey).echo:
		return

	if event.is_action_pressed("ui_cancel"):
		_cancel_rebind()
		accept_event()
		return

	if not (event.is_pressed() or event is InputEventJoypadMotion):
		return

	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < 0.5:
		return

	_apply_rebind(_pending_action, event)
	accept_event()

# --- Load current settings from SaveManager ----------------------

func _load_from_save() -> void:
	if not SaveManager.data.has("settings"):
		SaveManager.data["settings"] = {}

	var s: Dictionary = SaveManager.data["settings"]

	# Difficulty
	if s.has("difficulty"):
		var diff_text: String = str(s["difficulty"])
		var idx := _find_difficulty_index(diff_text)
		if idx != -1:
			difficulty_option.select(idx)

	# Master Volume
	if s.has("master_volume"):
		slider_master.value = float(s["master_volume"])
	else:
		slider_master.value = 1.0

	_apply_volume("Master", slider_master.value)

	# Music Volume
	if s.has("music_volume"):
		slider_music.value = float(s["music_volume"])
	else:
		slider_music.value = 1.0

	_apply_volume("Music", slider_music.value)

	# SFX Volume
	if s.has("sfx_volume"):
		slider_sfx.value = float(s["sfx_volume"])
	else:
		slider_sfx.value = 1.0

	_apply_volume("SFX", slider_sfx.value)

	_update_volume_label(label_master, slider_master.value)
	_update_volume_label(label_music, slider_music.value)
	_update_volume_label(label_sfx, slider_sfx.value)

func _load_keybinds_from_save() -> void:
	if not SaveManager.data.has("settings"):
		return

	var s: Dictionary = SaveManager.data["settings"]
	if not s.has(KEYBINDS_KEY):
		return

	var saved_keybinds: Dictionary = s[KEYBINDS_KEY]
	for action_variant in saved_keybinds.keys():
		var action_name := StringName(action_variant)
		if not InputMap.has_action(action_name):
			continue

		var saved_events_variant = saved_keybinds[action_variant]
		if typeof(saved_events_variant) != TYPE_ARRAY:
			continue

		var saved_events: Array = saved_events_variant
		InputMap.action_erase_events(action_name)
		for saved_event in saved_events:
			var input_event := _deserialize_input_event(saved_event)
			if input_event != null:
				InputMap.action_add_event(action_name, input_event)

func _find_difficulty_index(text: String) -> int:
	for i in range(difficulty_option.item_count):
		if difficulty_option.get_item_text(i) == text:
			return i
	return -1

# --- Save into SaveManager --------------------------------------

func _save_to_manager() -> void:
	if not SaveManager.data.has("settings"):
		SaveManager.data["settings"] = {}

	var s: Dictionary = SaveManager.data["settings"]

	s["difficulty"] = difficulty_option.get_item_text(difficulty_option.selected)
	s["master_volume"] = slider_master.value
	s["music_volume"] = slider_music.value
	s["sfx_volume"] = slider_sfx.value
	s[KEYBINDS_KEY] = _serialize_all_keybinds()

	SaveManager.save_data()

# --- UI callbacks -----------------------------------------------

func _on_difficulty_option_item_selected(_idx: int) -> void:
	_save_to_manager()

func _on_master_volume_value_changed(value: float) -> void:
	_apply_volume("Master", value)
	_update_volume_label(label_master, value)
	_save_to_manager()


func _on_music_volume_value_changed(value: float) -> void:
	_apply_volume("Music", value)
	_update_volume_label(label_music, value)
	_save_to_manager()


func _on_sfx_volume_value_changed(value: float) -> void:
	_apply_volume("SFX", value)
	_update_volume_label(label_sfx, value)
	_save_to_manager()


func _apply_volume(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		push_warning("Audio bus not found: " + bus_name)
		return

	var db: float = linear_to_db(value) if value > 0.0 else -80.0
	AudioServer.set_bus_volume_db(bus_index, db)

func _on_back_pressed() -> void:
	if return_to == "pause_menu":
		get_parent().get_node("PauseMenu").show()
		queue_free()
	else:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)

# --- Helpers -----------------------------------------------------

func _update_volume_label(lbl: Label, value: float) -> void:
	if lbl == null:
		return

	var percent: int = int(round(value * 100.0))
	lbl.text = "%d%%" % percent

func _build_controls_ui() -> void:
	if controls_vbox == null:
		return

	_is_building_ui = true
	_rebind_buttons.clear()

	var header := controls_vbox.get_node_or_null("ControlsHeader")
	for child in controls_vbox.get_children():
		if child == header:
			continue
		child.queue_free()

	var hint := Label.new()
	hint.text = "Select an action and press a new key/button. Press Esc to cancel."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_vbox.add_child(hint)

	var actions: Array[StringName] = []
	for action in InputMap.get_actions():
		if _should_show_action(action):
			actions.append(action)
	actions.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	for action in actions:
		var row := HBoxContainer.new()

		var action_label := Label.new()
		action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_label.text = _display_name_for_action(action)
		row.add_child(action_label)

		var rebind_button := Button.new()
		rebind_button.custom_minimum_size = Vector2(180.0, 0.0)
		rebind_button.text = _event_to_text(_get_primary_event(action))
		rebind_button.pressed.connect(func() -> void:
			_begin_rebind(action)
		)
		row.add_child(rebind_button)

		_rebind_buttons[action] = rebind_button
		controls_vbox.add_child(row)

	_is_building_ui = false

func _should_show_action(action: StringName) -> bool:
	var action_name := String(action)
	if action_name.begins_with("ui_"):
		return false
	return action != &"pickup"

func _display_name_for_action(action: StringName) -> String:
	var words := String(action).replace("_", " ").split(" ", false)
	for i in range(words.size()):
		words[i] = words[i].capitalize()
	return " ".join(words)

func _begin_rebind(action: StringName) -> void:
	if _is_building_ui:
		return

	_pending_action = action
	for action_name in _rebind_buttons.keys():
		var button: Button = _rebind_buttons[action_name]
		if StringName(action_name) == action:
			button.text = "Press input..."
			button.disabled = false
		else:
			button.disabled = true

func _cancel_rebind() -> void:
	_pending_action = &""
	_refresh_rebind_buttons()

func _apply_rebind(action: StringName, event: InputEvent) -> void:
	var duplicate_action := _find_duplicate_action(event, action)
	if duplicate_action != &"":
		InputMap.action_erase_events(duplicate_action)

	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)

	_pending_action = &""
	_refresh_rebind_buttons()
	_save_to_manager()

func _find_duplicate_action(event: InputEvent, except_action: StringName) -> StringName:
	for action in InputMap.get_actions():
		if action == except_action:
			continue
		for existing_event in InputMap.action_get_events(action):
			if existing_event.is_match(event):
				return action
	return &""

func _refresh_rebind_buttons() -> void:
	for action in _rebind_buttons.keys():
		var button: Button = _rebind_buttons[action]
		button.disabled = false
		button.text = _event_to_text(_get_primary_event(StringName(action)))

func _get_primary_event(action: StringName) -> InputEvent:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	if events.is_empty():
		return null
	return events[0]

func _event_to_text(event: InputEvent) -> String:
	if event == null:
		return "Unbound"
	return event.as_text()

func _serialize_all_keybinds() -> Dictionary:
	var keybinds: Dictionary = {}
	for action in InputMap.get_actions():
		if not _should_show_action(action):
			continue

		var serialized_events: Array = []
		for event in InputMap.action_get_events(action):
			var event_data := _serialize_input_event(event)
			if not event_data.is_empty():
				serialized_events.append(event_data)

		keybinds[String(action)] = serialized_events
	return keybinds

func _serialize_input_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return {
			"type": "key",
			"physical_keycode": key_event.physical_keycode,
			"keycode": key_event.keycode,
			"shift_pressed": key_event.shift_pressed,
			"alt_pressed": key_event.alt_pressed,
			"ctrl_pressed": key_event.ctrl_pressed,
			"meta_pressed": key_event.meta_pressed
		}

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return {
			"type": "mouse_button",
			"button_index": mouse_event.button_index
		}

	if event is InputEventJoypadButton:
		var joy_button_event := event as InputEventJoypadButton
		return {
			"type": "joypad_button",
			"button_index": joy_button_event.button_index
		}

	if event is InputEventJoypadMotion:
		var joy_motion_event := event as InputEventJoypadMotion
		return {
			"type": "joypad_motion",
			"axis": joy_motion_event.axis,
			"axis_value": joy_motion_event.axis_value
		}

	return {}

func _deserialize_input_event(event_data: Variant) -> InputEvent:
	if typeof(event_data) != TYPE_DICTIONARY:
		return null

	var d: Dictionary = event_data
	if not d.has("type"):
		return null

	match String(d["type"]):
		"key":
			var key_event := InputEventKey.new()
			key_event.physical_keycode = int(d.get("physical_keycode", 0))
			key_event.keycode = int(d.get("keycode", 0))
			key_event.shift_pressed = bool(d.get("shift_pressed", false))
			key_event.alt_pressed = bool(d.get("alt_pressed", false))
			key_event.ctrl_pressed = bool(d.get("ctrl_pressed", false))
			key_event.meta_pressed = bool(d.get("meta_pressed", false))
			return key_event
		"mouse_button":
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = int(d.get("button_index", MOUSE_BUTTON_LEFT))
			return mouse_event
		"joypad_button":
			var joy_button_event := InputEventJoypadButton.new()
			joy_button_event.button_index = int(d.get("button_index", JOY_BUTTON_A))
			return joy_button_event
		"joypad_motion":
			var joy_motion_event := InputEventJoypadMotion.new()
			joy_motion_event.axis = int(d.get("axis", JOY_AXIS_LEFT_X))
			joy_motion_event.axis_value = float(d.get("axis_value", 1.0))
			return joy_motion_event

	return null
