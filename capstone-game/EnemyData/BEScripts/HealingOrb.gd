extends Area3D

@export var heal_amount: int = 10
@export var rotation_speed: float = 2.0
@export var float_amplitude: float = 0.3
@export var float_speed: float = 2.0
@export var ground_height_offset: float = 2.0

var time_passed: float = 0.0
var initial_y: float = 0.0

func _ready():
	# Fix position immediately on spawn
	_fix_ground_position()
	
	# Store initial Y position for floating
	initial_y = global_position.y
	
	# Connect the body_entered signal to detect player collision
	body_entered.connect(_on_body_entered)
	
	print("Healing orb ready at: ", global_position)

func _fix_ground_position():
	# Raycast downward to find ground
	var space_state = get_world_3d().direct_space_state
	var ray_origin = global_position + Vector3(0, 50.0, 0)
	var ray_end = global_position + Vector3(0, -50.0, 0)
	
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collision_mask = 4
	
	var result = space_state.intersect_ray(query)
	
	if result:
		# Position above ground
		global_position.y = result.position.y + ground_height_offset
		print("Orb adjusted to ground height: ", global_position.y)
	else:
		#if there is no ground then it will be pushed higehr
		global_position.y += 3.0
		print("No ground detected, moved orb up")

func _process(delta):
	time_passed += delta
	
	# Rotate the orb
	rotate_y(rotation_speed * delta)
	
	# Float up and down
	var new_y = initial_y + sin(time_passed * float_speed) * float_amplitude
	global_position.y = new_y

func _on_body_entered(body: Node):
	# Check if the body is the player
	if body.is_in_group("player"):
		print("Player touched healing orb!")
		
		# Heal the player
		if body.has_method("heal"):
			body.heal(heal_amount)
			print("Healed player for ", heal_amount, " HP")

		# Destroy the orb
		queue_free()
