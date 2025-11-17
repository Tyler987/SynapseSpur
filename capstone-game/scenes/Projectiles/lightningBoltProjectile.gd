extends RigidBody3D

# Projectile properties
@export var speed: float = 35.0
@export var lifetime: float = 0.7
@export var damage: float = 10.0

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

func initialize(initial_shooter: Node3D, initial_direction: Vector3, initial_speed: float = -1.0):
	shooter = initial_shooter
	direction = initial_direction
	if initial_speed > 0.0:
		speed = initial_speed
	if shooter != null and shooter is PhysicsBody3D:
		add_collision_exception_with(shooter)
	linear_velocity = direction.normalized() * speed

func _on_body_entered(_body: Node) -> void:
	if _body == shooter:
		return
	queue_free()

 
