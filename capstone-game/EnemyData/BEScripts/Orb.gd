extends Area3D
class_name Orb

# common orb properties
@export var rotation_speed: float = 2.0
@export var float_amplitude: float = 0.3
@export var float_speed: float = 2.0
@export var ground_height_offset: float = 1.0
@export var lifetime: float = 20.0

var time_passed: float = 0.0
var initial_y: float = 0.0

func _ready():
	# fix position immediately on spawn
	_fix_ground_position()
	
	# store initial y position for floating
	initial_y = global_position.y
	
	# connect the body_entered signal to detect player collision
	body_entered.connect(_on_body_entered)
	
	# start lifetime timer
	await get_tree().create_timer(lifetime).timeout
	_on_lifetime_expired()
	
	print("orb ready at: ", global_position)

func _fix_ground_position():
	# raycast downward to find ground
	var space_state = get_world_3d().direct_space_state
	var ray_origin = global_position + Vector3(0, 50.0, 0)
	var ray_end = global_position + Vector3(0, -50.0, 0)
	
	# setup raycast query for terrain collision
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collision_mask = 4
	
	var result = space_state.intersect_ray(query)
	
	if result:
		# position above ground
		global_position.y = result.position.y + ground_height_offset
		print("orb adjusted to ground height: ", global_position.y)
	else:
		# if there is no ground then it will be pushed higher
		global_position.y += 3.0
		print("no ground detected, moved orb up")

func _process(delta):
	time_passed += delta
	
	# rotate the orb
	rotate_y(rotation_speed * delta)
	
	# float up and down
	var new_y = initial_y + sin(time_passed * float_speed) * float_amplitude
	global_position.y = new_y

func _on_body_entered(body: Node):
	# check if the body is the player
	if body.is_in_group("player"):
		print("player touched orb!")
		apply_effect(body)
		queue_free()

# override this in child classes
func apply_effect(player: Node):
	pass

func _on_lifetime_expired():
	print("orb lifetime expired")
	queue_free()
