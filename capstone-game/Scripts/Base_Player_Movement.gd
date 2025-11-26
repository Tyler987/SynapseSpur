extends CharacterBody3D

@export var speed = 5.0
@export var sprint_speed = 8.0
@export var jump_velocity = 4.5
@export var mouse_sensitivity = 0.001
@export var fly_speed := 12.0               # horizontal fly speed
@export var fly_vertical_speed := 8.0       # vertical climb/descent speed
@export var fly_accel := 20.0               # smoothing for velocity changes while flying
@export var fly_toggle_action := "fly_toggle" # add this action in InputMap

@onready var camera_pivot = $CameraPivot
@onready var camera_arm = $CameraPivot/CameraArm

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var has_spawned = false
var flying = false

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	global_position.y = 10
	await get_tree().create_timer(0.8).timeout
	
	var world_gen = get_node_or_null("../WorldGenerator")
	if world_gen:
		var terrain_height = world_gen.get_terrain_height(global_position.x, global_position.z)
		global_position.y = terrain_height + 5.0
		print("Spawning player at Y=", global_position.y, " (terrain height: ", terrain_height, ")")
		has_spawned = true

func _physics_process(delta):
	# emergency respawn
	if has_spawned and global_position.y < -10:
		var world_gen = get_node_or_null("../WorldGenerator")
		if world_gen:
			var terrain_height = world_gen.get_terrain_height(global_position.x, global_position.z)
			global_position.y = terrain_height + 10.0
			velocity = Vector3.ZERO
			print("Emergency respawn!")

	if flying:
		_process_flying(delta)
	else:
		_process_ground(delta)

	move_and_slide()

func _process_ground(delta):
	# regular gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# jump (only if on floor)
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# movement — keep original local movement (relative to player rotation)
	var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		var current_speed = sprint_speed if Input.is_action_pressed("sprint") else speed
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

func _process_flying(delta):
	# flying: free 3D movement aligned to camera orientation
	# use camera pivot to get forward/right/up directions
	var cam_basis = camera_pivot.global_transform.basis
	var forward = -cam_basis.z.normalized()  # forward in world-space
	var right = cam_basis.x.normalized()
	var up = cam_basis.y.normalized()

	# read horizontal input (x = right/left, y = forward/back)
	var input_dir = Input.get_vector("move_right", "move_left", "move_forward", "move_backward")
	var horizontal = (right * input_dir.x + forward * input_dir.y)

	# normalize so diagonal isn't faster; if no input, horizontal = Vector3.ZERO
	if horizontal.length_squared() > 0:
		horizontal = horizontal.normalized() * (fly_speed if not Input.is_action_pressed("sprint") else fly_speed * 1.5)

	# vertical input using existing actions:
	# - ascend with "jump"
	# - descend with "crouch" (make sure you have a "crouch" action, or change this to your desired key)
	var vertical_speed_target := 0.0
	if Input.is_action_pressed("jump"):
		vertical_speed_target = fly_vertical_speed
	elif Input.is_action_pressed("crouch"):
		vertical_speed_target = -fly_vertical_speed

	# target velocity is horizontal + vertical along up direction
	var target_velocity = horizontal + up * vertical_speed_target

	# smooth velocity change toward target
	velocity = velocity.move_toward(target_velocity, fly_accel * delta)

func _input(event):
	# mouse look (unchanged)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_arm.rotate_x(event.relative.y * mouse_sensitivity)
		# clamp camera pitch so you don't flip over
		camera_arm.rotation.x = clamp(camera_arm.rotation.x, deg_to_rad(-80), deg_to_rad(80))

	# toggle mouse capture with Escape (existing)
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# toggle flying mode
	if event.is_action_pressed(fly_toggle_action):
		flying = not flying
		if flying:
			# when entering flying mode, zero out vertical velocity so you don't keep falling
			velocity.y = 0.0
			# optional: print or UI feedback
			print("Flight enabled")
		else:
			# when exiting flying, leave current vertical velocity 0 so you don't instantly fall
			velocity.y = 0.0
			print("Flight disabled")
