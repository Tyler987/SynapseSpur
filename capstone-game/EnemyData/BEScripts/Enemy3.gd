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
	

	if distance_to_player < preferred_distance:
		velocity.x = -direction.x * current_speed
		velocity.z = -direction.z * current_speed
	elif distance_to_player > attack_range:

		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = 0
		velocity.z = 0
		
		if can_attack:
			shoot_projectile()
	
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	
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
