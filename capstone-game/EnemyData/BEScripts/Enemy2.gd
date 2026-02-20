extends Enemy

func _ready():
	base_health = 200.0
	base_damage = 15.0
	base_speed = 1.5
	attack_cooldown = 2.0
	experience_value = 15
	
	super._ready()
	

func get_enemy_type() -> String:
	return "Tank"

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
