extends Boss

@export var minion_scene: PackedScene
@export var max_minions: int = 5

var active_minions: int = 0

func _ready():
	boss_name = "Summoner"
	base_health = 300.0
	base_damage = 20.0
	base_speed = 2.5
	special_ability_cooldown = 8.0
	special_ability_range = 15.0
	super._ready()

func perform_special_ability():
	if active_minions < max_minions and minion_scene:
		summon_minions()
	else:
		area_damage_attack()

func summon_minions():
	var num_to_summon = min(2, max_minions - active_minions)
	print("%s summoning %d minions!" % [boss_name, num_to_summon])
	for i in range(num_to_summon):
		var angle = randf() * TAU
		var distance = 3.0
		var offset = Vector3(cos(angle) * distance, 0, sin(angle) * distance)
		var minion = minion_scene.instantiate()
		get_parent().add_child(minion)
		minion.global_position = global_position + offset
		if minion.has_signal("enemy_died"):
			minion.enemy_died.connect(_on_minion_died)
		active_minions += 1

func _on_minion_died(_enemy, _exp):
	active_minions -= 1

func area_damage_attack():
	print("%s uses Area Blast!" % boss_name)
	if player and global_position.distance_to(player.global_position) <= special_ability_range:
		emit_signal("enemy_damaged_player", special_ability_damage)

func get_enemy_type() -> String:
	return "Summoner Boss"

func get_current_health() -> float:
	return current_health

func get_maximum_health() -> float:
	return max_health

func set_current_health(value: float):
	current_health = value
	if current_health < 0:
		current_health = 0
	if current_health > max_health:
		current_health = max_health

func set_maximum_health(value: float):
	max_health = value
	if max_health < 0:
		max_health = 0
	if current_health > max_health:
		current_health = max_health
