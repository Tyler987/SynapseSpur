extends Area3D
class_name Projectile

var direction: Vector3 = Vector3.FORWARD
var damage: float = 10.0
var speed: float = 20.0
var lifetime: float = 5.0

func _ready():
	await get_tree().create_timer(lifetime).timeout
	queue_free()
	
	body_entered.connect(_on_body_entered)

func _process(delta):
	global_position += direction * speed * delta
	
	if direction != Vector3.ZERO:
		look_at(global_position + direction, Vector3.UP)

func set_direction(dir: Vector3, proj_damage: float, proj_speed: float):
	direction = dir.normalized()
	damage = proj_damage
	speed = proj_speed

func _on_body_entered(body: Node3D):
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	elif body is StaticBody3D or body is CharacterBody3D:
		queue_free()
