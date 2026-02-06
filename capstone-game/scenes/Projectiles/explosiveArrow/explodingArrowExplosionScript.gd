extends Area3D

# Projectile properties
@export var speed: float = 0.0
@export var lifetime: float = 0.5
@export var damage: float = 11.0
@export var manacost: float = 0.0
@export var blast_radius: float = 25.0
@export var damage_multiplier: float = 1.0
@export var attack_cooldown: float = 0.0

var direction: Vector3 = Vector3.ZERO
var shooter: Node3D = null

func _ready():
	# Enable monitoring for Area3D to detect bodies
	monitoring = true
	# Use set_deferred to avoid signal callback issues
	set_deferred("monitorable", false)
	
	# Set collision mask to detect enemies (layer 2)
	# Based on project.godot: layer_2="enemy"
	collision_mask = 2  # Detect enemies (layer 2)
	
	# Connect body_entered signal
	body_entered.connect(_on_body_entered)
	
	# Scale the CollisionShape3D node instead of the Area3D to avoid transform issues
	var collision_shape = get_node_or_null("CollisionShape3D")
	if collision_shape:
		var initial_scale = Vector3(blast_radius, blast_radius, blast_radius)
		collision_shape.scale = initial_scale
		
		# Animate shrinking the collision shape
		var tween = create_tween()
		# Use a small minimum scale instead of Vector3.ZERO to avoid determinant issues
		var min_scale = Vector3(0.01, 0.01, 0.01)
		tween.tween_property(collision_shape, "scale", min_scale, lifetime)
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
	
	# Scale the visual mesh separately (it's a child of CollisionShape3D, so we need to compensate)
	var mesh_instance = get_node_or_null("CollisionShape3D/MeshInstance3D")
	if mesh_instance:
		# Mesh is already scaled by parent CollisionShape3D, so we scale it to 1 initially
		# then animate to zero for visual effect
		mesh_instance.scale = Vector3.ONE
		
		var mesh_tween = create_tween()
		# Use a small minimum scale instead of Vector3.ZERO to avoid issues
		var min_mesh_scale = Vector3(0.01, 0.01, 0.01)
		mesh_tween.tween_property(mesh_instance, "scale", min_mesh_scale, lifetime)
		mesh_tween.set_ease(Tween.EASE_OUT)
		mesh_tween.set_trans(Tween.TRANS_CUBIC)
	
	# Check for enemies already inside the explosion area
	# Wait one frame for the Area3D to properly detect overlapping bodies
	await get_tree().process_frame
	check_overlapping_bodies()
	
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func check_overlapping_bodies():
	# Check for enemies that are already inside the explosion when it spawns
	var overlapping_bodies = get_overlapping_bodies()
	for body in overlapping_bodies:
		if body != shooter and body.is_in_group("enemies"):
			onCollision(body)

func initialize(initial_shooter: Node3D, initial_direction: Vector3, initial_speed: float = -1.0, initial_damage: float = 10.0, initial_damage_multiplier: float = 1.0):
	shooter = initial_shooter
	direction = initial_direction
	damage = initial_damage
	damage_multiplier = initial_damage_multiplier
	if initial_speed > 0.0:
		speed = initial_speed

func _on_body_entered(_body: Node) -> void:
	if _body == shooter:
		return
	onCollision(_body)

func onCollision(collided_body: Node) -> void:
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
	pass

func get_attack_cooldown() -> float:
	return attack_cooldown
