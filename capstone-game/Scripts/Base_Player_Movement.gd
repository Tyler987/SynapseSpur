extends CharacterBody3D

# Added inputs: move_forward: w, move_backward: s, move_right: d, move_left: a, jump: SPACE, sprint: Left Shift, dash: e, fly_toggle: F
# Inputs located: project -> project settings -> input map
# Press ESC to free your mouse

@onready var animation_tree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")

# Movement
@export var speed = 5.0
@export var sprint_speed = 8.0
@export var jump_velocity = 4.5
@export var dash_speed = 20.0
@export var dash_duration = 0.2
@export var dash_cooldown = 1.0
@export var is_dashing = false
@export var dash_timer = 0.0
@export var dash_cooldown_timer = 0.0
@export var dash_direction = Vector3.ZERO
@export var maximum_mana = 10
@export var current_mana = 0
var mana_regen_timer := 0.0
var is_jumping = false
var is_shooting = false

# Flying
@export var fly_speed := 12.0               # horizontal fly speed
@export var fly_vertical_speed := 8.0       # vertical climb/descent speed
@export var fly_accel := 20.0               # smoothing for velocity changes while flying
@export var fly_toggle_action := "fly_toggle" # add this action in InputMap (F key)
var flying = false

# Combat / Shooting
@export var projectile_scene: PackedScene = preload("res://scenes/Projectiles/explosiveArrowProjectile.tscn")
@export var projectile_speed_multiplier: float = 1.0
@export var projectile_spawn_offset: float = 0.75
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
	animation_tree.active = true

	# Wait for terrain to generate
	await get_tree().create_timer(1.5).timeout
	
	var map_manager = get_node_or_null("../MapManager")
	if map_manager:
		# Spawn high up and let physics bring us down
		global_position.y = 100
		var terrain_height = map_manager.get_terrain_height(global_position.x, global_position.z)
		global_position.y = terrain_height + 5.0
		has_spawned = true
		print("Player spawned at: ", global_position)

func _physics_process(delta):
	mana_regen_timer += delta
	while mana_regen_timer >= 1.0:
		mana_regen_timer -= 1.0
		if current_mana < maximum_mana:
			current_mana += 1
			print("Current mana:", current_mana)
		else:
			print("Current mana:", current_mana)
			break
	
	# Flying mode
	if flying:
		_handle_flying(delta)
		update_animations()
		move_and_slide()
		return
	
	# Runs when the player dashes
	if is_dashing:
		# Decrease duration of dash
		dash_timer -= delta
		if dash_timer <= 0:
			# stop dashing when dash timer reaches 0
			is_dashing = false
		else:
			# Dash
			velocity = dash_direction * dash_speed
	else:
		dash_cooldown_timer = max(dash_cooldown_timer - delta, 0)
		# Further code for movement should be placed in this segment.
		# Not doing so would break the dash ability where the player can only dash when not moving
		if has_spawned and global_position.y < -10:
			var map_manager = get_node_or_null("../MapManager")
			if map_manager:
				var terrain_height = map_manager.get_terrain_height(global_position.x, global_position.z)
				global_position.y = terrain_height + 10.0
				velocity = Vector3.ZERO
			print("Emergency respawn!")
		
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			# Reset jump flag when we land
			is_jumping = false
		
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
			is_jumping = true
		
		var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		if direction:
			var current_speed = sprint_speed if Input.is_action_pressed("sprint") else speed
			velocity.x = direction.x * current_speed
			velocity.z = direction.z * current_speed
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.z = move_toward(velocity.z, 0, speed)
	
	update_animations()
	
	move_and_slide()

func _handle_flying(delta):
	# Get horizontal input
	var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# Target velocity
	var target_velocity = Vector3.ZERO
	
	if direction:
		target_velocity.x = direction.x * fly_speed
		target_velocity.z = direction.z * fly_speed
	
	# Vertical movement (jump to go up, crouch to go down)
	if Input.is_action_pressed("jump"):
		target_velocity.y = fly_vertical_speed
	elif Input.is_action_pressed("ui_down"):  # or you can use crouch if you have it
		target_velocity.y = -fly_vertical_speed
	else:
		target_velocity.y = 0
	
	# Smoothly interpolate to target velocity
	velocity = velocity.lerp(target_velocity, fly_accel * delta)
	
func update_animations():
	if flying:
		# You can add flying animation here if you have one
		state_machine.travel("Idle")  # or a flying animation
	elif is_shooting:
		state_machine.travel("Spellcast_Shoot")
	elif is_dashing:
		state_machine.travel("Dodge_Forward")
	elif is_jumping:
		state_machine.travel("Jump_Full_Long")
	else:
		var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
		
		if input_dir.length() > 0.1:
			if Input.is_action_pressed("sprint"):
				state_machine.travel("Running_A")
			else:
				state_machine.travel("Walking_A")
		else:
			state_machine.travel("Idle")
			
func _input(event):
	# Toggle flying
	if event.is_action_pressed(fly_toggle_action):
		flying = !flying
		if flying:
			velocity.y = 0  # Stop falling when entering fly mode
			print("Flying enabled")
		else:
			print("Flying disabled")
	
	if event.is_action_pressed("dash") and dash_cooldown_timer == 0 and not is_dashing and not flying:
		_start_dash()
	if event.is_action_pressed("shoot"):
		_shoot()
		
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

# shoots a projectile
func _shoot():
	# return if there is no projectile scene to shoot or insufficient mana
	if projectile_scene == null:
		return
	# instantiate the projectile to inspect its mana cost
	var projectile = projectile_scene.instantiate()
	var mana_cost := 0
	if projectile.has_method("get_mana_cost"):
		mana_cost = projectile.get_mana_cost()
		print("Mana cost: ", mana_cost)
	if current_mana < mana_cost:
		# not enough mana, discard projectile
		projectile.free()
		return
	current_mana -= mana_cost
	
	# Start shooting animation
	is_shooting = true
	state_machine.travel("Spellcast_Shoot")
	
	# Add to scene root first
	get_tree().current_scene.add_child(projectile)
	
	# Now safe to set transform
	var cam: Node3D = $CameraPivot/CameraArm/Camera3D
	var origin: Vector3 = cam.global_transform.origin + (-cam.global_transform.basis.z) * projectile_spawn_offset
	var dir: Vector3 = -cam.global_transform.basis.z
	
	projectile.global_transform.origin = origin
	projectile.global_transform.basis = cam.global_transform.basis
	
	if projectile.has_method("initialize"):
		# Function to make the projectile move
		# All projectiles will have "projectile.speed * projectile_speed_multiplier" when being instantiated
		# this takes various projectile speeds into account along with the players current projectile speed stat
		projectile.initialize(self, dir, projectile.speed * projectile_speed_multiplier)
	
	# Wait for animation to finish (adjust time as needed based on your animation length)
	await get_tree().create_timer(0.5).timeout
	is_shooting = false

# runs when the player starts to dash
func _start_dash():
	# start dashing
	is_dashing = true
	# how long the player dashes
	dash_timer = dash_duration
	# delay between next dash
	dash_cooldown_timer = dash_cooldown
	
	# print the players horizontal velocity
	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	print_debug("Horizontal velocity: ")
	print_debug(horizontal_velocity)
	if horizontal_velocity.length() > 0.1:
		dash_direction = horizontal_velocity.normalized()
		print_debug("True")
	else:
		dash_direction = transform.basis.z.normalized()
		print_debug("false")
