extends Node3D

@onready var pause_menu: Control = $UI/PauseMenu
@onready var mage:   CharacterBody3D = $MageCharacter
@onready var knight: CharacterBody3D = $KnightCharacter

func _ready() -> void:
	var selected = SaveManager.get_selected_character()
	if selected == "knight":
		_deactivate(mage)
	else:
		_deactivate(knight)
	_start_countdown()

func _deactivate(character: Node) -> void:
	character.process_mode = Node.PROCESS_MODE_DISABLED
	character.visible = false
	character.global_position = Vector3(0, -1000, 0)
	character.remove_from_group("player")
	var col = character.get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", true)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()

func _toggle_pause() -> void:
	if get_tree().paused:
		pause_menu.hide_pause_menu()
	else:
		pause_menu.show_pause_menu()

func _start_countdown() -> void:
	var countdown_scene = preload("res://scenes/Countdown.tscn")
	var countdown = countdown_scene.instantiate()
	countdown.finished.connect(_on_countdown_finished)
	add_child(countdown)

func _on_countdown_finished() -> void:
	MusicManager.play_game_music()
