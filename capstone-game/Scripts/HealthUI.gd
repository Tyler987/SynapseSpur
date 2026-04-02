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
		player.health_changed.connect(set_health)

func show_game_over() -> void:
	game_over_text.visible = true
