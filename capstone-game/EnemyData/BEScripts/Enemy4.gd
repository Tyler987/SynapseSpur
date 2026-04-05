extends Enemy

@export var explosion_radius: float = 5.0
@export var explosion_damage: float = 30.0

func _ready():
	base_health = 50.0
	base_damage = 5.0
	base_speed = 5.0
	attack_range = 1.5
	experience_value = 10
	
	super._ready()

func attack_player():
	explode()

# func take_damage(damage: float, _damage_type: float):
func take_damage(damage: float, damage_type: float = 0.0, attacker: Node = null):
	super.take_damage(damage, damage_type, attacker)
	
	if current_health <= max_health * 0.2 and not is_dead:
		explode()

func explode():
	if is_dead:
		return
	
	is_dead = true
	
	if player and global_position.distance_to(player.global_position) <= explosion_radius:
		var damage_to_deal = explosion_damage * (current_damage / base_damage)
		emit_signal("enemy_damaged_player", damage_to_deal)
		
	emit_signal("enemy_died", self, experience_value)
	queue_free()

func get_enemy_type() -> String:
	return "Exploder"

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
