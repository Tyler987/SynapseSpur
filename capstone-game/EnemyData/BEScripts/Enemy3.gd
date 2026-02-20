extends Enemy

@export var projectile_scene: PackedScene
@export var preferred_distance: float = 10.0
@export var projectile_speed: float = 20.0

func _ready():
	base_health = 80.0
	base_damage = 12.0
	base_speed = 3.5
	attack_range = 15.0
	attack_cooldown = 2.0
	experience_value = 12
	
	super._ready()

func _physics_process(delta):
	if is_dead or not player:
		return
	
	var distance_to_player = global_position.distance_to(player.global_position)
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0
	
	
	
	move_and_slide()
	look_at(player.global_position, Vector3.UP)
	rotation.x = 0
	rotation.z = 0

func shoot_projectile():
	if not can_attack or is_attacking or not projectile_scene:
		return
	
	is_attacking = true
	can_attack = false
	

	var projectile = projectile_scene.instantiate()
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector3(0, 1, 0)
	
	var direction = (player.global_position - global_position).normalized()
	if projectile.has_method("set_direction"):
		projectile.set_direction(direction, current_damage, projectile_speed)
	
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
	is_attacking = false

func attack_player():
	pass

func get_enemy_type() -> String:
	return "Ranged"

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
