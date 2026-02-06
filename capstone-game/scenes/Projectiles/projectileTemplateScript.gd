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
	contact_monitor = true
	max_contacts_reported = 1
	body_entered.connect(_on_body_entered)
	
	if shooter != null and shooter is PhysicsBody3D:
		add_collision_exception_with(shooter)
	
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
	
	if shooter != null and shooter is PhysicsBody3D:
		add_collision_exception_with(shooter)
	
	linear_velocity = direction.normalized() * speed

func _on_body_entered(_body: Node) -> void:
	if _body == shooter:
		return
	
	onCollision(_body)
	queue_free()

func onCollision(collided_body: Node) -> void:
	# This function should be overridden in child scripts
	
	#if collided_body.is_in_group("enemies"):
		#if collided_body.has_method("take_damage"):
			#var final_damage = damage * damage_multiplier
			#collided_body.take_damage(final_damage)
	pass

func get_mana_cost() -> float:
	return manacost

func get_attack_cooldown() -> float:
	return attack_cooldown
