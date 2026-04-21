extends Control

@onready var health_bar: TextureProgressBar = $HealthBar
@onready var health_text: Label = $HealthText
@onready var game_over_text: Label = $GameOverText

func set_health(current: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current
	health_text.text = "HP: %d / %d" % [current, max_hp]

func connect_to_player(player: Node) -> void:
	if player.has_signal("health_changed"):
		if not player.health_changed.is_connected(set_health):
			player.health_changed.connect(set_health)

	var current_hp := 0
	var max_hp := 0
	if player.has_method("get_current_health"):
		current_hp = player.get_current_health()
	elif "current_health" in player:
		current_hp = player.current_health

	if player.has_method("get_max_health"):
		max_hp = player.get_max_health()
	elif "max_health" in player:
		max_hp = player.max_health

	if max_hp > 0:
		set_health(current_hp, max_hp)

func show_game_over() -> void:
	game_over_text.visible = true
