extends RigidBody3D

# Projectile properties
@export var speed: float = 0.0
@export var lifetime: float = 0.0
@export var damage: float = 0.0
@export var manacost: float = 0.0
@export var damage_multiplier: float = 1.0
@export var attack_cooldown: float = 0.0

var direction: Vector3 = Vector3.ZERO
var shooter: Node3D = null

func _ready():
	# Disable collisions - phasing projectiles pass through everything
	collision_layer = 0
	collision_mask = 0
	contact_monitor = false
	# Disable gravity for phasing projectiles
	gravity_scale = 0.0
	if direction != Vector3.ZERO:
		linear_velocity = direction.normalized() * speed
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func initialize(initial_shooter: Node3D, initial_direction: Vector3, initial_speed: float = -1.0, initial_damage_multiplier: float = 1.0):
	shooter = initial_shooter
	direction = initial_direction
	damage_multiplier = initial_damage_multiplier
	if initial_speed > 0.0:
		speed = initial_speed
	# Disable collisions - phasing projectiles pass through everything
	collision_layer = 0
	collision_mask = 0
	contact_monitor = false
	# Disable gravity for phasing projectiles
	gravity_scale = 0.0
	linear_velocity = direction.normalized() * speed

func _on_body_entered(_body: Node) -> void:
	# This function is disabled for phasing projectiles
	# They pass through all objects without collision detection
	pass

func onCollision(collided_body: Node) -> void:
	# This function should be overridden in child scripts
	pass

func get_mana_cost() -> float:
	return manacost

func get_attack_cooldown() -> float:
	return attack_cooldown
