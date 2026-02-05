extends Control

const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"

# --- Node refs ---------------------------------------------------

@onready var difficulty_option: OptionButton = %DifficultyOption

@onready var slider_master: HSlider = %MasterVolume
@onready var slider_music:  HSlider = %MusicVolume
@onready var slider_sfx:    HSlider = %SfxVolume

@onready var label_master: Label = %MasterValue
@onready var label_music:  Label = %MusicValue
@onready var label_sfx:    Label = %SfxValue

@onready var back_button: Button = %Back

# --- Lifecycle ---------------------------------------------------

func _ready() -> void:
	# connect UI signals
	difficulty_option.item_selected.connect(_on_difficulty_option_item_selected)
	slider_master.value_changed.connect(_on_master_volume_value_changed)
	slider_music.value_changed.connect(_on_music_volume_value_changed)
	slider_sfx.value_changed.connect(_on_sfx_volume_value_changed)
	back_button.pressed.connect(_on_back_pressed)

	_load_from_save()

# --- Load current settings from SaveManager ----------------------

func _load_from_save() -> void:
	# Make sure the dictionary exists
	if not SaveManager.data.has("settings"):
		return

	var s: Dictionary = SaveManager.data["settings"]
	
	# Difficulty ---------------------------------------------------
	if s.has("difficulty"):
		var diff_text: String = s["difficulty"]
		var idx := _find_difficulty_index(diff_text)
		if idx != -1:
			difficulty_option.select(idx)

	# Volumes ------------------------------------------------------
	if s.has("master_volume"):
		slider_master.value = float(s["master_volume"])
	if s.has("music_volume"):
		slider_music.value = float(s["music_volume"])
	if s.has("sfx_volume"):
		slider_sfx.value = float(s["sfx_volume"])

	_update_volume_label(label_master, slider_master.value)
	_update_volume_label(label_music,  slider_music.value)
	_update_volume_label(label_sfx,    slider_sfx.value)

# Find index in OptionButton by visible text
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

	s["difficulty"]    = difficulty_option.get_item_text(difficulty_option.selected)
	s["master_volume"] = slider_master.value
	s["music_volume"]  = slider_music.value
	s["sfx_volume"]    = slider_sfx.value

	SaveManager.save_data()  # writes to disk

# --- UI callbacks -----------------------------------------------

func _on_difficulty_option_item_selected(_idx: int) -> void:
	_save_to_manager()

func _on_master_volume_value_changed(value: float) -> void:
	_update_volume_label(label_master, value)
	_save_to_manager()

func _on_music_volume_value_changed(value: float) -> void:
	_update_volume_label(label_music, value)
	_save_to_manager()

func _on_sfx_volume_value_changed(value: float) -> void:
	_update_volume_label(label_sfx, value)
	_save_to_manager()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)

# --- Helpers -----------------------------------------------------

func _update_volume_label(lbl: Label, value: float) -> void:
	if lbl == null:
		return
	var percent: int = int(round(value * 100.0))
	lbl.text = "%d%%" % percent
	
