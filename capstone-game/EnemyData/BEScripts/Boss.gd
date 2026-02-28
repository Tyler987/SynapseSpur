extends Enemy
class_name Boss
@export var boss_name: String = "Boss"
@export var special_ability_cooldown: float = 10.0
@export var special_ability_damage: float = 50.0
@export var special_ability_range: float = 10.0

var can_use_special: bool = true

func _ready():
	base_health *= 5.0
	base_damage *= 2.0
	base_speed *= 0.8
	
	super._ready()
	
	experience_value *= 10

func _physics_process(delta):
	super._physics_process(delta)
	
	if is_dead or not player:
		return
	
	if can_use_special:
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= special_ability_range:
			use_special_ability()

func use_special_ability():
	can_use_special = false
	
	perform_special_ability()
	
	await get_tree().create_timer(special_ability_cooldown).timeout
	can_use_special = true

func perform_special_ability():
	if player and global_position.distance_to(player.global_position) <= special_ability_range:
		emit_signal("enemy_damaged_player", special_ability_damage)

func scale_stats(round_num: int, _wave: int):
	var round_multiplier = 1.0 + (round_num - 1) * 0.4
	
	var total_multiplier = round_multiplier
	
	max_health = base_health * total_multiplier
	current_health = max_health
	current_damage = base_damage * total_multiplier
	current_speed = base_speed * (1.0 + (total_multiplier - 1.0) * 0.3)
	special_ability_damage = special_ability_damage * total_multiplier

func get_enemy_type() -> String:
	return boss_name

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

func die():
	if is_dead:
		return
	
	is_dead = true
	
	# Notify player of BOSS kill
	var player_node = get_tree().get_first_node_in_group("player")
	if player_node and player_node.has_method("on_enemy_killed"):
		player_node.on_enemy_killed(self, true)  # true = is a boss
	
	spawn_orb()
	
	await get_tree().create_timer(1.5).timeout
	
	emit_signal("enemy_died", self, experience_value)
	queue_free()
