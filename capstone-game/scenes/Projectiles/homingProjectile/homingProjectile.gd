extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 4.0

# How strongly the projectile turns toward targets
@export var homing_strength: float = 5.0

# Maximum range to detect enemies
@export var detection_range: float = 50.0  

# How often to update target (seconds)
@export var update_rate: float = 0.1 

var target_enemy: Node3D = null
var time_since_last_update: float = 0.0

func _init():
	manacost = 5.0
	attack_cooldown = 2.0
	speed = 12.0
	lifetime = 5.0
	damage = 15.0

func _ready():
	super._ready()
	# Disable gravity for homing projectiles
	gravity_scale = 0.0
	# Find initial target
	find_nearest_enemy()

func _physics_process(delta):
	time_since_last_update += delta
	
	# Update target periodically
	if time_since_last_update >= update_rate:
		find_nearest_enemy()
		time_since_last_update = 0.0
	
	# If target found, home in on it
	if target_enemy != null and is_instance_valid(target_enemy):
		home_toward_target(delta)
	else:
		# No target found, continue in current direction
		if direction != Vector3.ZERO:
			linear_velocity = direction.normalized() * speed

func find_nearest_enemy():
	var enemies = get_tree().get_nodes_in_group("enemies")
	var nearest_enemy: Node3D = null
	var nearest_distance: float = detection_range
	
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		
		# Check if enemy is dead (ignores dead enemies)
		if "is_dead" in enemy and enemy.is_dead:
			continue
		
		var distance = global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy
	
	target_enemy = nearest_enemy

func home_toward_target(delta: float):
	if target_enemy == null or not is_instance_valid(target_enemy):
		return
	
	# Calculate direction to target
	var to_target = (target_enemy.global_position - global_position).normalized()
	
	# Interpolate between current direction and target direction to create smooth homing behavior
	var current_dir = linear_velocity.normalized() if linear_velocity.length() > 0 else direction.normalized()
	var new_direction = current_dir.lerp(to_target, homing_strength * delta).normalized()
	
	# Update velocity
	linear_velocity = new_direction * speed
	
	# Update direction for consistency
	direction = new_direction
	
	# Rotate projectile to face movement direction
	if new_direction != Vector3.ZERO:
		look_at(global_position + new_direction, Vector3.UP)

func onCollision(collided_body: Node) -> void:
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
