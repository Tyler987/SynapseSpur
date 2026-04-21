extends "res://scenes/Projectiles/phasingProjectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 7.0

func _init():
	manacost = 0.0
	attack_cooldown = 0.0
	speed = 6.0
	lifetime = 5.0
	damage = 40.0

func _ready():
	super._ready()
	# Enable collision detection for rock shield projectiles
	enable_collisions()

func initialize(initial_shooter: Node3D, initial_direction: Vector3, initial_speed: float = -1.0, initial_damage_multiplier: float = 1.0):
	super.initialize(initial_shooter, initial_direction, initial_speed, initial_damage_multiplier)
	# Re-enable collisions after parent's initialize disables them
	enable_collisions()

func enable_collisions():
	# Enable collision detection - rock shield should hit enemies
	contact_monitor = true
	max_contacts_reported = 10
	
	# Set collision mask to detect enemies (layer 2) and world (layer 3)
	# Based on project.godot: layer_1="player", layer_2="enemy", layer_3="world"
	# Use mask = 6 (2 + 4) to detect both enemies and world geometry
	collision_mask = 6  # Detect enemies (layer 2) and world (layer 3)
	# Don't set collision_layer - let it use default RigidBody3D settings
	
	# Connect body_entered signal if not already connected
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	
	# Add collision exception with shooter
	if shooter != null and shooter is PhysicsBody3D:
		add_collision_exception_with(shooter)

func _on_body_entered(_body: Node) -> void:
	if _body == shooter:
		return
	
	onCollision(_body)

func onCollision(collided_body: Node) -> void:
	# Rock shield projectile collision logic
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
