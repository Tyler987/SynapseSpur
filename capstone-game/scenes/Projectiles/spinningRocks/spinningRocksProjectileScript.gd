extends "res://scenes/Projectiles/phasingProjectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 8.0
@export var orbit_radius: float = 5.0
@export var rotation_speed: float = 2.0  # radians per second

var wall_pierce_scene: PackedScene = preload("res://scenes/Projectiles/rockShield/rockShieldProjectile.tscn")
var orbiting_projectiles: Array[Node] = []
var rotation_angle: float = 0.0

func _init():
	manacost = 4.0
	attack_cooldown = 7.0
	speed = 0.0
	lifetime = 5.0
	damage = 12.0
	rotation.x = 0
	rotation.z = 0

func _ready():
	super._ready()
	# Wait a frame to ensure direction is set if initialize was called before _ready
	await get_tree().process_frame
	_spawn_orbiting_projectiles()

func initialize(initial_shooter: Node3D, initial_direction: Vector3, initial_speed: float = -1.0, initial_damage_multiplier: float = 1.0):
	super.initialize(initial_shooter, initial_direction, initial_speed)
	# Re-spawn orbiting projectiles after initialization if they don't exist yet
	if orbiting_projectiles.is_empty():
		_spawn_orbiting_projectiles()
	else:
		# Update existing projectiles' positions based on new direction
		call_deferred("_update_orbiting_positions")

func _spawn_orbiting_projectiles():
	# Clear any existing orbiting projectiles
	for proj in orbiting_projectiles:
		if is_instance_valid(proj):
			proj.queue_free()
	orbiting_projectiles.clear()
	
	# Spawn 3 wallPierceProjectiles evenly spaced around a circle
	for i in range(3):
		if wall_pierce_scene == null:
			push_error("wallPierceProjectile scene not found!")
			return
		
		var projectile = wall_pierce_scene.instantiate()
		add_child(projectile)
		
		# Calculate initial angle (120 degrees apart)
		var angle = (i * 2.0 * PI) / 3.0
		
		# Set initial position in a circle (will be updated in _physics_process)
		var offset = Vector3(cos(angle) * orbit_radius, 0, sin(angle) * orbit_radius)
		projectile.position = offset
		
		# Initialize the projectile - orbiting projectiles don't need their own velocity
		# They'll be moved by the parent's position updates
		if projectile.has_method("initialize"):
			# Pass zero speed since they're being moved by the parent
			projectile.initialize(shooter, Vector3.ZERO, 0.0)
		
		orbiting_projectiles.append(projectile)

func _update_orbiting_positions():
	# Update positions based on current direction
	_physics_process(0.0)

func _physics_process(delta):
	# Rotate the orbiting projectiles around the Y axis (vertical axis)
	# They will always stay at the same Y coordinate as the main projectile
	rotation_angle += rotation_speed * delta
	rotation.x = 0
	rotation.z = 0
	global_position = (shooter as Node3D).global_position + Vector3(0, 2, 0)
	
	if orbiting_projectiles.is_empty():
		return
	
	# Rotate projectiles in a horizontal circle (XZ plane) around the Y axis
	# Y coordinate is always 0 (same as parent, since they're children)
	for i in range(orbiting_projectiles.size()):
		var projectile = orbiting_projectiles[i]
		if not is_instance_valid(projectile):
			continue
		
		# Calculate angle for this projectile (120 degrees apart, plus rotation)
		var angle = (i * 2.0 * PI) / 3.0 + rotation_angle
		
		# Calculate offset in the XZ plane (horizontal circle, Y stays at 0)
		var offset = Vector3(cos(angle) * orbit_radius, 0, sin(angle) * orbit_radius)
		projectile.position = offset
		
		# Rotate the projectile to face tangent to its orbit (in the XZ plane)
		var tangent = Vector3(-sin(angle), 0, cos(angle)).normalized()
		if tangent.length() > 0.1:
			projectile.look_at(projectile.global_position + tangent, Vector3.UP)

func onCollision(collided_body: Node) -> void:
	
	pass
