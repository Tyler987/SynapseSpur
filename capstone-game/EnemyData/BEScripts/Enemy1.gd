extends Enemy

func _ready():
	base_health = 60.0
	base_damage = 8.0
	base_speed = 6.0
	attack_cooldown = 0.8
	experience_value = 8
	
	super._ready()

func get_enemy_type() -> String:
	return "Fast"
