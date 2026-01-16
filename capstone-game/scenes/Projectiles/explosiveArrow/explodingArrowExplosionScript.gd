extends Area3D

# Projectile properties
@export var speed: float = 0.0
@export var lifetime: float = 0.5
@export var damage: float = 15.0
@export var manacost: float = 0.0
@export var blast_radius: float = 10.0

var direction: Vector3 = Vector3.ZERO
var shooter: Node3D = null

func _ready():
	# Area3D is incorporeal by default - no physical collisions
	body_entered.connect(_on_body_entered)
	
	# Start at very large size
	var initial_scale = Vector3(blast_radius, blast_radius, blast_radius)
	scale = initial_scale
	
	# Animate shrinking to nothing over lifetime
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, lifetime)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func initialize(initial_shooter: Node3D, initial_direction: Vector3, initial_speed: float = -1.0):
	shooter = initial_shooter
	direction = initial_direction
	if initial_speed > 0.0:
		speed = initial_speed

func _on_body_entered(_body: Node) -> void:
	if _body == shooter:
		return
	onCollision(_body)

func onCollision(collided_body: Node) -> void:
	# This function should be overridden in child scripts
	pass
