extends Enemy

func _ready():
	base_health = 200.0
	base_damage = 15.0
	base_speed = 1.5
	attack_cooldown = 2.0
	experience_value = 15
	
	super._ready()
	
	# Slow down animations for tank


func get_enemy_type() -> String:
	return "Tank"
