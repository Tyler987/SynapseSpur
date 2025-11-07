extends CharacterBody3D

@export var speed = 5.0
@export var sprint_speed = 8.0
@export var jump_velocity = 4.5
@export var mouse_sensitivity = 0.001
@onready var camera_pivot = $CameraPivot
@onready var camera_arm = $CameraPivot/CameraArm

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var has_spawned = false

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	global_position.y = 150
	await get_tree().create_timer(0.8).timeout
	
	var world_gen = get_node_or_null("../WorldGenerator")
	if world_gen:
		var terrain_height = world_gen.get_terrain_height(global_position.x, global_position.z)
		global_position.y = terrain_height + 5.0
		print("Spawning player at Y=", global_position.y, " (terrain height: ", terrain_height, ")")
		has_spawned = true

func _physics_process(delta):
	if has_spawned and global_position.y < -10:
		var world_gen = get_node_or_null("../WorldGenerator")
		if world_gen:
			var terrain_height = world_gen.get_terrain_height(global_position.x, global_position.z)
			global_position.y = terrain_height + 10.0
			velocity = Vector3.ZERO
			print("Emergency respawn!")
	
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	
	var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		var current_speed = sprint_speed if Input.is_action_pressed("sprint") else speed
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	
	move_and_slide()

func _input(event):
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_arm.rotate_x(-event.relative.y * mouse_sensitivity)
		camera_arm.rotation.x = clamp(camera_arm.rotation.x, deg_to_rad(-30), deg_to_rad(60))
	
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
