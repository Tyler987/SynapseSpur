extends CharacterBody3D

# Added inputs: move_forward: w, move_backward: s, move_right: d, move_left: a, jump: SPACE, sprint: Left Shift, dash: e
# Inputs located: profject -> project settings -> input map
# Press ESC to free your mouse

# Movement
@export var speed = 5.0
@export var sprint_speed = 8.0
@export var jump_velocity = 4.5
@export var mouse_sensitivity = 0.005
@export var dash_speed = 20.0
@export var dash_duration = 0.2
@export var dash_cooldown = 1.0
@export var is_dashing = false
@export var dash_timer = 0.0
@export var dash_cooldown_timer = 0.0
@export var dash_direction = Vector3.ZERO

# Combat / Shooting
@export var projectile_scene: PackedScene = preload("res://projectiles/lightningBoltProjectile.tscn")
@export var projectile_speed_multiplier: float = 1.0
@export var projectile_spawn_offset: float = 0.75

# Camera
@onready var camera_pivot = $CameraPivot
@onready var camera_arm = $CameraPivot/CameraArm

# Gravity
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	if event.is_action_pressed("dash") and dash_cooldown_timer == 0 and not is_dashing:
		_start_dash()
	
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		
		camera_arm.rotate_x(event.relative.y * mouse_sensitivity)
		camera_arm.rotation.x = clamp(camera_arm.rotation.x, -1.5, 1.5)
	
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event.is_action_pressed("shoot"):
		_shoot()

func _physics_process(delta):
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0:
			is_dashing = false
		else:
			velocity = dash_direction * dash_speed
	else:
		dash_cooldown_timer = max(dash_cooldown_timer - delta, 0)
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

func _shoot():
	if projectile_scene == null:
		return
	var projectile = projectile_scene.instantiate()
	
	# Add to scene root first
	get_tree().current_scene.add_child(projectile)
	
	# Now safe to set transform
	var cam: Node3D = $CameraPivot/CameraArm/Camera3D
	var origin: Vector3 = cam.global_transform.origin + (-cam.global_transform.basis.z) * projectile_spawn_offset
	var dir: Vector3 = -cam.global_transform.basis.z
	
	projectile.global_transform.origin = origin
	projectile.global_transform.basis = cam.global_transform.basis
	
	if projectile.has_method("initialize"):
		projectile.initialize(self, dir, projectile.speed * projectile_speed_multiplier)

func _start_dash():
	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	
	# If player is moving, dash in movement direction; else dash forward
	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	print_debug("Horizontal velocity: ")
	print_debug(horizontal_velocity)
	if horizontal_velocity.length() > 0.1:
		dash_direction = horizontal_velocity.normalized()
		print_debug("True")
	else:
		dash_direction = transform.basis.z.normalized()
		print_debug("false")
