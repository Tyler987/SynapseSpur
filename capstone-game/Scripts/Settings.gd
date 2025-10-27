extends Control

@export_file("*.tscn") var main_menu_scene_path := "res://scenes/MainMenu.tscn"

@onready var volume_slider: HSlider = %VolumeSlider
@onready var difficulty_select: OptionButton = %DifficultySelect
@onready var back_button: Button = %BackButton

func _ready() -> void:
	# Load current settings into the UI (placeholder for now)
	volume_slider.value = 100
	difficulty_select.select(1) # "Normal"

	# Connect signals
	volume_slider.value_changed.connect(_on_volume_changed)
	difficulty_select.item_selected.connect(_on_difficulty_selected)
	back_button.pressed.connect(_on_back_pressed)

func _on_volume_changed(value: float) -> void:
	# Future: call AudioBus.gd to actually set bus volume and save it
	print("Volume set to: ", value)

func _on_difficulty_selected(index: int) -> void:
	var choice := difficulty_select.get_item_text(index)
	# Future: store this in GameState or Settings.cfg
	print("Difficulty changed to: ", choice)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(main_menu_scene_path)
