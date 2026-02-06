extends CharacterBody3D

@onready var animation_tree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")
@onready var walk: AudioStreamPlayer = $Walk
@onready var jump: AudioStreamPlayer = $Jump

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
@export var current_mana = 10
var mana_regen_timer := 0.0
var is_jumping = false
var is_shooting = false
var jump_played = false

# Stamina system
@export var maximum_stamina = 100
@export var current_stamina = 100
var stamina_drain_timer := 0.0
var stamina_regen_timer := 0.0
var stamina_use_cooldown_timer := 0.0
const sprint_stamina_cost_per_second = 15.0
const dash_stamina_cost = 25.0
const stamina_regen_per_second = 2.0
const stamina_regen_delay = 3.0

@export_group("Health")
@export var max_health: int = 100
@export var current_health: int = 100
@export var invincibility_duration: float = 1.0
var is_invincible: bool = false
var is_dead: bool = false

signal health_changed(new_health: int, max_health: int)

# Damage boost system
var damage_multiplier: float = 1.0
var damage_boost_timer: float = 0.0
var has_damage_boost: bool = false

# Flying
@export var fly_speed := 12.0
@export var fly_vertical_speed := 8.0
@export var fly_accel := 20.0
@export var fly_toggle_action := "fly_toggle"
var flying = false

# Combat / Shooting
@export var projectile_scene: PackedScene = preload("res://scenes/Projectiles/homingProjectile/homingProjectile.tscn")
@export var projectile_speed_multiplier: float = 1.0
@export var projectile_spawn_offset: float = 0.75
@export var mouse_sensitivity = 0.001
@export var crit_chance: float = 2
@export var crit_damage_multiplier: float = 1.25
var attack_cooldown_timer: float = 0.0

# Array of all projectiles in scenes/Projectiles folder
var all_projectiles: Array[PackedScene] = [
	preload("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn"),
	preload("res://scenes/Projectiles/explosiveArrow/explosiveArrowProjectile.tscn"),
	preload("res://scenes/Projectiles/fireball/fireballProjectile.tscn"),
	preload("res://scenes/Projectiles/homingProjectile/homingProjectile.tscn"),
	preload("res://scenes/Projectiles/iceShard/ice_shard_projectile.tscn"),
	preload("res://scenes/Projectiles/lightningBolt/lightningBoltProjectile.tscn"),
	preload("res://scenes/Projectiles/spinningRocks/spinningRocksProjectile.tscn")
]
var current_projectile_index: int = 0

@onready var camera_pivot = $CameraPivot
@onready var camera_arm = $CameraPivot/CameraArm

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var has_spawned = false
var h_key_pressed_last_frame = false

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	animation_tree.active = true
	
	add_to_group("player")
	
	current_health = max_health
	current_stamina = maximum_stamina
	emit_signal("health_changed", current_health, max_health)
	
	# Find the index of the default projectile in the array
	for i in range(all_projectiles.size()):
		if all_projectiles[i] == projectile_scene:
			current_projectile_index = i
			break
	
	process_mode = Node.PROCESS_MODE_DISABLED
	
	global_position = Vector3(0.0, 2.0, 0.0)
	velocity = Vector3.ZERO
	
	# Wait for terrain to fully generate
	print("Waiting for terrain to generate...")
	await get_tree().create_timer(5.0).timeout
	
	var terrain_root = get_node_or_null("../TerrainRoot")
	if terrain_root:
		var spawn_x = 0.0
		var spawn_z = 0.0
		var terrain_height = terrain_root.get_terrain_height(spawn_x, spawn_z)
		
		global_position = Vector3(spawn_x, terrain_height + 5.0, spawn_z)
		velocity = Vector3.ZERO
		has_spawned = true
		
		print("Player spawned at: ", global_position)
		print("Terrain height at spawn: ", terrain_height)
		
		process_mode = Node.PROCESS_MODE_INHERIT
	else:
		push_error("TerrainRoot not found! Cannot spawn player.")
		process_mode = Node.PROCESS_MODE_INHERIT

func _physics_process(delta):
	if is_dead:
		return
	
	if Engine.get_physics_frames() % 60 == 0:
		var boost_text = " [boost: %.1fx]" % damage_multiplier if has_damage_boost else ""
		print("Y Position: ", global_position.y, " | Health: %d/%d%s" % [current_health, max_health, boost_text])
	
	var h_key_currently_pressed = Input.is_key_pressed(KEY_H)
	if h_key_currently_pressed and not h_key_pressed_last_frame:
		print("h pressed - Skipping to boss!")
		_skip_to_boss_wave()
	h_key_pressed_last_frame = h_key_currently_pressed
	
	mana_regen_timer += delta
	while mana_regen_timer >= 1.0:
		mana_regen_timer -= 1.0
		if current_mana < maximum_mana:
			current_mana += 5
	
	# Handle stamina regeneration
	stamina_use_cooldown_timer = max(stamina_use_cooldown_timer - delta, 0.0)
	if stamina_use_cooldown_timer <= 0.0 and current_stamina < maximum_stamina:
		stamina_regen_timer += delta
		while stamina_regen_timer >= 1.0:
			stamina_regen_timer -= 1.0
			if current_stamina < maximum_stamina:
				current_stamina = min(current_stamina + stamina_regen_per_second, maximum_stamina)
	else:
		# Reset regen timer when not regenerating
		stamina_regen_timer = 0.0

	# Handle attack cooldown timer
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = max(attack_cooldown_timer - delta, 0.0)
	
	# Handle damage boost timer
	if has_damage_boost:
		damage_boost_timer -= delta
		if damage_boost_timer <= 0:
			damage_multiplier = 1.0
			has_damage_boost = false
			print("Damage boost expired")
	
	if flying:
		_handle_flying(delta)
		update_animations()
		move_and_slide()
		return
	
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
		else:
			is_jumping = false
		
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
			is_jumping = true
		
		var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
		var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		# Handle stamina drain for sprinting
		var wants_to_sprint = Input.is_action_pressed("sprint")
		var can_sprint = wants_to_sprint and current_stamina > 0
		var is_sprinting = can_sprint and direction.length() > 0
		
		if is_sprinting:
			# Reset stamina regen cooldown while actively sprinting
			stamina_use_cooldown_timer = stamina_regen_delay
			stamina_drain_timer += delta
			while stamina_drain_timer >= 1.0:
				stamina_drain_timer -= 1.0
				current_stamina = max(current_stamina - sprint_stamina_cost_per_second, 0)
		else:
			# Reset timer when not sprinting
			stamina_drain_timer = 0.0
		
		if direction:
			var current_speed = sprint_speed if can_sprint else speed
			velocity.x = direction.x * current_speed
			velocity.z = direction.z * current_speed
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.z = move_toward(velocity.z, 0, speed)
	
	update_animations()
	update_audio()
	move_and_slide()

func _handle_flying(delta):
	var input_dir = Input.get_vector("move_right", "move_left", "move_backward", "move_forward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	var target_velocity = Vector3.ZERO
	
	if direction:
		target_velocity.x = direction.x * fly_speed
		target_velocity.z = direction.z * fly_speed
	
	if Input.is_action_pressed("jump"):
		target_velocity.y = fly_vertical_speed
	elif Input.is_action_pressed("ui_down"):
		target_velocity.y = -fly_vertical_speed
	else:
		target_velocity.y = 0
	
	velocity = velocity.lerp(target_velocity, fly_accel * delta)

func update_audio():
	# walking tech
	if not walk:
		print("no walking audio!")
		return
	if is_dashing:
		walk.pitch_scale = 1.2
	else:
		walk.pitch_scale = 1
	if velocity.x == 0 and velocity.z == 0:
		walk.stop()
	else:
		if not walk.playing:
			walk.play()
	#jumping
	if not jump:
		print("no jumping audio!")
		return
	if is_jumping:
		if not jump_played:
			print("jampu!")
			jump.play()
			jump_played = true
	else:
		jump.stop()
		jump_played = false

func update_animations():
	if flying:
		state_machine.travel("Idle")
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
	if event.is_action_pressed(fly_toggle_action):
		flying = !flying
		if flying:
			velocity.y = 0
			print("Flying enabled")
		else:
			print("Flying disabled")
	
	if event.is_action_pressed("kill_all_enemies"):
		_kill_all_enemies()
	
	if Input.is_action_just_pressed("ui_page_down"):
		take_damage(10)
		print("debug: Took 10 damage")
	
	if event.is_action_pressed("dash") and dash_cooldown_timer == 0 and not is_dashing and not flying:
		_start_dash()
	if event.is_action_pressed("shoot") and attack_cooldown_timer <= 0.0:
		_shoot()
	
	if event is InputEventKey and event.pressed and event.keycode == KEY_0:
		_swap_to_next_projectile()
		
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_arm.rotate_x(event.relative.y * mouse_sensitivity)
		camera_arm.rotation.x = clamp(camera_arm.rotation.x, deg_to_rad(-80), deg_to_rad(80))
	
	if event.is_action_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _shoot():
	if projectile_scene == null:
		return
	var projectile = projectile_scene.instantiate()
	var mana_cost := 0
	if projectile.has_method("get_mana_cost"):
		mana_cost = projectile.get_mana_cost()
		print("Mana cost: ", mana_cost)
	if current_mana < mana_cost:
		projectile.free()
		return
	current_mana -= mana_cost

	# Set attack cooldown based on the projectile's configured cooldown
	if projectile.has_method("get_attack_cooldown"):
		var attack_cd: float = projectile.get_attack_cooldown()
		if attack_cd > 0.0:
			attack_cooldown_timer = attack_cd
	
	is_shooting = true
	state_machine.travel("Spellcast_Shoot")
	
	get_tree().current_scene.add_child(projectile)
	
	var cam: Node3D = $CameraPivot/CameraArm/Camera3D
	var shoot_direction: Vector3 = -cam.global_transform.basis.z
	
	var right_offset = global_transform.basis.x * -0.8
	var spawn_position = global_position + Vector3(0, 1.0, 0) + right_offset + (shoot_direction * projectile_spawn_offset)
	
	projectile.global_transform.origin = spawn_position
	projectile.look_at(spawn_position + shoot_direction, Vector3.UP)
	
	if projectile.has_method("initialize"):
		# Roll for critical hit
		var crit_roll = randi_range(1, 100)
		var final_damage_multiplier = damage_multiplier
		
		if crit_roll <= crit_chance:
			final_damage_multiplier = damage_multiplier * crit_damage_multiplier
			print("Critical hit! Roll: ", crit_roll, " <= ", crit_chance, " | Damage multiplier: ", final_damage_multiplier)
		
		# Pass damage multiplier to projectile
		projectile.initialize(self, shoot_direction, projectile.speed * projectile_speed_multiplier, final_damage_multiplier)
		
	
	await get_tree().create_timer(0.5).timeout
	is_shooting = false

func _swap_to_next_projectile():
	if all_projectiles.is_empty():
		return
	
	# Cycle to the next projectile
	current_projectile_index = (current_projectile_index + 1) % all_projectiles.size()
	projectile_scene = all_projectiles[current_projectile_index]
	
	print("Swapped to projectile: ", current_projectile_index + 1, "/", all_projectiles.size())

func _start_dash():
	# Check if player has enough stamina for dash
	if current_stamina < dash_stamina_cost:
		return
	
	# Deduct stamina cost
	current_stamina = max(current_stamina - dash_stamina_cost, 0)
	# Reset stamina regen cooldown when using stamina
	stamina_use_cooldown_timer = stamina_regen_delay
	
	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	
	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	if horizontal_velocity.length() > 0.1:
		dash_direction = horizontal_velocity.normalized()
	else:
		dash_direction = -transform.basis.z.normalized()

# health
func heal(amount: int) -> void:
	if is_dead:
		return
	
	var old_health = current_health
	current_health = min(current_health + amount, max_health)
	
	var actual_heal = current_health - old_health
	print("Player healed for %d HP! Health: %d/%d" % [actual_heal, current_health, max_health])
	emit_signal("health_changed", current_health, max_health)

# Damage boost
func apply_damage_boost(multiplier: float, duration: float) -> void:
	damage_multiplier = multiplier
	damage_boost_timer = duration
	has_damage_boost = true
	print("Damage boost applied! Multiplier: ", multiplier, "x for ", duration, " seconds")
	
func take_damage(damage: int, attacker: Node = null) -> void:
	if is_dead or is_invincible:
		return
	
	current_health -= damage
	current_health = max(current_health, 0)
	
	print("Player took %d damage! Health: %d/%d" % [damage, current_health, max_health])
	emit_signal("health_changed", current_health, max_health)
	
	if current_health <= 0:
		die()
	else:
		# Start invincibility frames
		is_invincible = true
		await get_tree().create_timer(invincibility_duration).timeout
		is_invincible = false

func die() -> void:
	if is_dead:
		return
	
	is_dead = true
	print("Player died!")
	velocity = Vector3.ZERO
	
	await get_tree().create_timer(2.0).timeout
	respawn()

func respawn() -> void:
	print("Player respawning")
	
	current_health = max_health
	current_mana = maximum_mana
	current_stamina = maximum_stamina
	is_dead = false
	is_invincible = false
	damage_multiplier = 1.0
	has_damage_boost = false
	
	var terrain_root = get_node_or_null("../TerrainRoot")
	if terrain_root:
		var spawn_x = 0.0
		var spawn_z = 0.0
		var terrain_height = terrain_root.get_terrain_height(spawn_x, spawn_z)
		global_position = Vector3(spawn_x, terrain_height + 5.0, spawn_z)
	else:
		global_position = Vector3(0, 5, 0)
	
	velocity = Vector3.ZERO
	emit_signal("health_changed", current_health, max_health)
	print("Player respawned with %d health" % current_health)

# debug

func _kill_all_enemies():
	var enemies = get_tree().get_nodes_in_group("enemies")
	print("kill all enemies")
	print("Found ", enemies.size(), " enemies")
	
	for enemy in enemies:
		if enemy.has_method("die"):
			enemy.die()
	
	print("All enemies killed!")

func _skip_to_boss_wave():
	print("skip to boss wave")
	_kill_all_enemies()
	
	var wave_manager = get_node_or_null("../WaveManager")
	if wave_manager == null:
		wave_manager = get_tree().get_first_node_in_group("wave_manager")
	
	if wave_manager and wave_manager.has_method("skip_to_boss_wave"):
		wave_manager.skip_to_boss_wave()
	else:
		print("error: Wave manager not found or skip method missing!")
