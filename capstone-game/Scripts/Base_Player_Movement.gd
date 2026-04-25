extends CharacterBody3D

@onready var animation_tree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")
@onready var walk: AudioStreamPlayer = $Walk
@onready var jump: AudioStreamPlayer = $Jump
@onready var health_ui := get_tree().current_scene.get_node("HealthUI")
@export var character_id: String = "mage"

@export var movement_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var dash_speed: float = 20.0
@export var dash_duration: float = 0.2
@export var dash_cooldown: float = 1.0
@export var is_dashing: bool = false
@export var dash_timer: float = 0.0
@export var dash_cooldown_timer: float = 0.0
@export var dash_direction: Vector3 = Vector3.ZERO

@export var max_mana: int = 100
@export var current_mana: int = 100
var mana_regen_timer: float = 0.0
var is_jumping = false
var is_shooting = false
var jump_played = false

@export var max_stamina: int = 30
@export var current_stamina: int = 30
var stamina_drain_timer: float = 0.0
var stamina_regen_timer: float = 0.0
var stamina_use_cooldown_timer: float = 0.0
const sprint_stamina_cost_per_second: float = 5.0
const dash_stamina_cost: float = 15.0
const stamina_regen_per_second: float = 10.0
const stamina_regen_delay: float = 3.0

@export_group("Health")
@export var max_health: int = 100
@export var current_health: int = 100
@export var invincibility_duration: float = 0.0
var is_invincible: bool = false
var is_dead: bool = false
var recently_hit_by: Array = []
var is_flashing_damage: bool = false

var character_name: String = ""
var character_class: String = ""
var base_damage: float = 100000.0
var base_defence: float = 0.0
var current_defence: float = 0.0
var health_percentage: float = 1.0
var is_stunned: bool = false
var is_slowed: bool = false
var is_poisoned: bool = false
var is_alive: bool = true
var is_invulnerable: bool:
	get:
		return is_invincible
	set(value):
		is_invincible = value

var total_experience: int = 0
var character_level: int = 1
var coins: int = 0
var ability_slots: Array = []
var ability_levels: Dictionary = {}

var run_currency_collected: int = 0
var run_xp_collected: int = 0
var run_enemies_killed: int = 0
var run_bosses_killed: int = 0
var run_damage_dealt: float = 0.0
var run_damage_taken: float = 0.0
var run_highest_wave: int = 0

var damage_multiplier: float = 1.0
var damage_boost_timer: float = 0.0
var has_damage_boost: bool = false
var attack_speed_multiplier: float = 1.0
var lifesteal: float = 10.0
var active_effects: Array = []
var can_attack: bool = true

signal health_changed(new_health: int, max_health: int)

@export var fly_speed := 12.0
@export var fly_vertical_speed := 8.0
@export var fly_accel := 20.0
@export var fly_toggle_action := "fly_toggle"
var flying = false

@export var projectile_scene: PackedScene = preload("res://scenes/Projectiles/fireball/fireballProjectile.tscn")
@export var projectile_speed_multiplier: float = 1.0
@export var projectile_spawn_offset: float = 0.75
@export var mouse_sensitivity = 0.001
@export var crit_chance: float = 2
@export var crit_damage_multiplier: float = 1.25
var attack_cooldown_timer: float = 0.0

var equipped_projectiles: Array[PackedScene] = [
	preload("res://scenes/Projectiles/fireball/fireballProjectile.tscn")
]
var current_projectile_index: int = 0

@export_group("Melee")
@export var melee_range: float = 10.0
@export var melee_angle: float = 120.0
@export var melee_cooldown: float = 0.75
@export var melee_hit_delay: float = 0.25
@export var melee_knockback_strength: float = 4.0
var is_attacking_melee: bool = false

@onready var camera_pivot = $CameraPivot
@onready var camera_arm = $CameraPivot/CameraArm

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var has_spawned = false
var h_key_pressed_last_frame = false
var spawn_offset = 0.5
var debug_tree_scenes: Array[PackedScene] = [
	preload("res://Terrain/Obstacles/tree1.tscn"),
	preload("res://Terrain/Obstacles/tree2.tscn")
]

func _ready():
	# debug: log which instance is starting up
	#print("selected from save: ", SaveManager.get_selected_character())
	#print("knight unlocked? ", SaveManager.is_character_unlocked("knight"))
	#print("knight raw data: ", SaveManager.get_character_data("knight"))
	#print("[_ready] node=%s character_id=%s selected=%s" % [name, character_id, SaveManager.get_selected_character()])

	# debug: verify all required children exist
	for path in ["CollisionShape3D", "CameraPivot", "CameraPivot/CameraArm", "CameraPivot/CameraArm/Camera3D", "Walk", "Jump", "AnimationTree"]:
		if not has_node(path):
			push_error("[%s] missing required node: %s" % [name, path])

	_change_transparency(1.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	animation_tree.active = true
	_reconcile_equipped_projectiles()

	if SaveManager.get_selected_character() != character_id:
		#print("[%s] not selected character — disabling this instance" % character_id)
		remove_from_group("player")
		process_mode = Node.PROCESS_MODE_DISABLED
		visible = false
		var col = get_node_or_null("CollisionShape3D")
		if col:
			col.set_deferred("disabled", true)
		global_position = Vector3(0, -1000, 0)
		return

	#print("[%s] this IS the selected character — proceeding with spawn" % character_id)

	add_to_group("player")
	visible = true
	process_mode = Node.PROCESS_MODE_DISABLED

	global_position = Vector3(0.0, spawn_offset, 0.0)
	velocity = Vector3.ZERO

	load_character_for_run()
	print("character class loaded as: '%s'" % character_class)

	var cam = get_node_or_null("CameraPivot/CameraArm/Camera3D")
	if cam:
		cam.make_current()
		print("[%s] camera set to current" % character_id)
	else:
		push_error("[%s] camera not found at CameraPivot/CameraArm/Camera3D!" % character_id)

	await get_tree().process_frame
	await get_tree().process_frame

	var room_manager: RoomManager = get_node_or_null("../../RoomManager")
	if not room_manager:
		room_manager = get_tree().get_first_node_in_group("room_manager")
	if not room_manager:
		push_error("RoomManager not found! Cannot spawn player.")
		process_mode = Node.PROCESS_MODE_INHERIT
		return

	print("[%s] room_manager found: %s" % [character_id, room_manager])
	print("[%s] waiting for terrain to generate..." % character_id)
	await get_tree().create_timer(2.0).timeout

	var terrain_root = room_manager.get_current_room()
	print("[%s] terrain_root = %s" % [character_id, terrain_root])

	if terrain_root:
		var spawn_x = 0.0
		var spawn_z = 0.0
		var terrain_height = terrain_root.get_terrain_height(spawn_x, spawn_z)
		print("[%s] terrain_height at (%.1f, %.1f) = %f" % [character_id, spawn_x, spawn_z, terrain_height])
		global_position = Vector3(spawn_x, terrain_height + spawn_offset, spawn_z)
		velocity = Vector3.ZERO
		has_spawned = true
		print("[%s] player spawned at: %s" % [character_id, global_position])
		process_mode = Node.PROCESS_MODE_INHERIT
	else:
		push_error("[%s] get_current_room() returned null!" % character_id)
		process_mode = Node.PROCESS_MODE_INHERIT

	var health_ui_node = get_tree().current_scene.get_node_or_null("HealthUI")
	if health_ui_node:
		health_ui_node.connect_to_player(self)

func _physics_process(delta):
	if is_dead:
		return

	can_attack = attack_cooldown_timer <= 0.0 and not is_stunned and not is_dead

	if Engine.get_physics_frames() % 60 == 0:
		var boost_text = " [boost: %.1fx]" % damage_multiplier if has_damage_boost else ""

	var h_key_currently_pressed = Input.is_key_pressed(KEY_H)
	if h_key_currently_pressed and not h_key_pressed_last_frame:
		print("h pressed - skipping to boss!")
		_skip_to_boss_wave()
	h_key_pressed_last_frame = h_key_currently_pressed

	update_effects(delta)
	regenerate_mana(delta)
	regenerate_stamina(delta)

	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = max(attack_cooldown_timer - delta, 0.0)

	if has_damage_boost:
		damage_boost_timer -= delta
		if damage_boost_timer <= 0:
			damage_multiplier = 1.0
			has_damage_boost = false
			print("damage boost expired")

	if flying:
		_handle_flying(delta)
		update_animations()
		move_and_slide()
		return

	if is_stunned:
		velocity.x = move_toward(velocity.x, 0, movement_speed)
		velocity.z = move_toward(velocity.z, 0, movement_speed)
		update_animations()
		update_audio()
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

		var wants_to_sprint = Input.is_action_pressed("sprint")
		var can_sprint = wants_to_sprint and current_stamina > 0
		var is_sprinting = can_sprint and direction.length() > 0

		if is_sprinting:
			stamina_use_cooldown_timer = stamina_regen_delay
			stamina_drain_timer += delta
			while stamina_drain_timer >= 1.0:
				stamina_drain_timer -= 1.0
				current_stamina = max(current_stamina - sprint_stamina_cost_per_second, 0)
		else:
			stamina_drain_timer = 0.0

		if direction:
			var current_speed = sprint_speed if can_sprint else movement_speed
			if is_slowed:
				current_speed *= 0.5
			velocity.x = direction.x * current_speed
			velocity.z = direction.z * current_speed
		else:
			velocity.x = move_toward(velocity.x, 0, movement_speed)
			velocity.z = move_toward(velocity.z, 0, movement_speed)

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
	if not walk:
		print("no walking audio!")
		return
	if is_dashing:
		walk.pitch_scale = 1.2
	else:
		walk.pitch_scale = 1
	if flying or not is_on_floor() or (velocity.x == 0 and velocity.z == 0):
		walk.stop()
	elif not walk.playing:
		walk.play()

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
		return

	if character_class == "knight":
		_update_knight_animations()
	else:
		_update_mage_animations()

func _update_mage_animations():
	if is_shooting:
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

func _update_knight_animations():
	if is_attacking_melee:
		return
	if is_dashing:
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
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J:
		_trap_boss_between_trees()

	if event.is_action_pressed(fly_toggle_action):
		flying = !flying
		if flying:
			velocity.y = 0
			print("flying enabled")
		else:
			velocity.x = 0
			velocity.z = 0
			if walk and walk.playing:
				walk.stop()
			print("flying disabled")

	if event.is_action_pressed("kill_all_enemies"):
		_kill_all_enemies()

	if event.is_action_pressed("ui_page_down"):
		take_damage(10)
		print("debug: took 10 damage")

	if event.is_action_pressed("dash") and dash_cooldown_timer == 0 and not is_dashing and not flying:
		_start_dash()

	if event.is_action_pressed("shoot"):
		attack()

	if event.is_action_pressed("swap_weapon"):
		if character_class != "knight":
			_swap_to_next_projectile()

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_arm.rotate_x(event.relative.y * mouse_sensitivity)
		camera_arm.rotation.x = clamp(camera_arm.rotation.x, deg_to_rad(-80), deg_to_rad(80))

func attack() -> void:
	if not can_attack or is_stunned or is_dead:
		return
	if attack_cooldown_timer > 0.0:
		return

	if character_class == "knight":
		_melee_attack()
	else:
		_shoot()

func _melee_attack() -> void:
	if is_attacking_melee:
		return

	is_attacking_melee = true
	attack_cooldown_timer = melee_cooldown

	state_machine.travel("Slice")

	await get_tree().create_timer(melee_hit_delay).timeout

	if is_dead:
		is_attacking_melee = false
		return

	_apply_melee_hit()

	var remaining = melee_cooldown - melee_hit_delay
	await get_tree().create_timer(maxf(remaining, 0.05)).timeout
	is_attacking_melee = false

func _apply_melee_hit() -> void:
	var enemies = get_tree().get_nodes_in_group("enemies")
	print("melee check: found %d enemies in group" % enemies.size())
	var hit_count = 0

	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.has_method("take_damage"):
			continue

		var to_enemy: Vector3 = enemy.global_position - global_position
		var distance: float = to_enemy.length()
		print("enemy distance: %.2f (range: %.2f)" % [distance, melee_range])

		if distance > melee_range:
			continue

		var forward: Vector3 = transform.basis.z.normalized()
		var angle_to_enemy: float = rad_to_deg(forward.angle_to(to_enemy.normalized()))
		print("angle to enemy: %.2f (max: %.2f)" % [angle_to_enemy, melee_angle * 0.5])

		if angle_to_enemy > melee_angle * 0.5:
			continue

		var final_multiplier = roll_critical_hit()
		var damage = base_damage * final_multiplier
		run_damage_dealt += damage
		enemy.take_damage(damage, 0.0, self)

		if lifesteal > 0.0:
			heal(damage * lifesteal)

		if to_enemy != Vector3.ZERO:
			apply_knockback_to(enemy, to_enemy.normalized(), melee_knockback_strength)

		hit_count += 1
		print("knight melee hit: %s for %.1f damage" % [enemy.name, damage])

	if hit_count == 0:
		print("knight swing: no enemies in range")

func _shoot():
	if projectile_scene == null:
		return
	var projectile = projectile_scene.instantiate()
	var mana_cost := 0
	if projectile.has_method("get_mana_cost"):
		mana_cost = projectile.get_mana_cost()
		print("mana cost: ", mana_cost)
	if not consume_mana(mana_cost):
		projectile.free()
		return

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
		var final_damage_multiplier = roll_critical_hit()
		projectile.initialize(self, shoot_direction, projectile.speed * projectile_speed_multiplier, final_damage_multiplier)

	await get_tree().create_timer(0.5).timeout
	is_shooting = false

func _swap_to_next_projectile():
	_reconcile_equipped_projectiles()
	if equipped_projectiles.is_empty():
		return

	current_projectile_index = clamp(current_projectile_index, 0, max(equipped_projectiles.size() - 1, 0))
	var tries := 0
	while tries < equipped_projectiles.size():
		current_projectile_index = (current_projectile_index + 1) % equipped_projectiles.size()
		var candidate: PackedScene = equipped_projectiles[current_projectile_index]
		if candidate != null:
			projectile_scene = candidate
			break
		tries += 1

	print("swapped to projectile: ", current_projectile_index + 1, "/", equipped_projectiles.size())

func add_equipped_projectile(scene: PackedScene) -> void:
	if scene == null:
		return
	if equipped_projectiles.has(scene):
		return
	equipped_projectiles.append(scene)
	_reconcile_equipped_projectiles()

func _reconcile_equipped_projectiles() -> void:
	for i in range(equipped_projectiles.size() - 1, -1, -1):
		if equipped_projectiles[i] == null:
			equipped_projectiles.remove_at(i)

	if projectile_scene != null and not equipped_projectiles.has(projectile_scene):
		equipped_projectiles.insert(0, projectile_scene)

	if equipped_projectiles.is_empty():
		current_projectile_index = 0
		return

	if projectile_scene != null:
		var idx := equipped_projectiles.find(projectile_scene)
		if idx != -1:
			current_projectile_index = idx
			return

	current_projectile_index = clamp(current_projectile_index, 0, equipped_projectiles.size() - 1)

func _start_dash():
	if current_stamina < dash_stamina_cost:
		return

	current_stamina = max(current_stamina - dash_stamina_cost, 0)
	stamina_use_cooldown_timer = stamina_regen_delay

	is_dashing = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown

	var horizontal_velocity = Vector3(velocity.x, 0, velocity.z)
	if horizontal_velocity.length() > 0.1:
		dash_direction = horizontal_velocity.normalized()
	else:
		dash_direction = -transform.basis.z.normalized()

func heal(amount: float) -> void:
	if is_dead:
		return

	var old_health = current_health
	current_health = min(current_health + int(round(amount)), max_health)

	var actual_heal = current_health - old_health
	print("player healed for %d hp! health: %d/%d" % [actual_heal, current_health, max_health])
	emit_signal("health_changed", current_health, max_health)

func apply_damage_boost(multiplier: float, duration: float) -> void:
	damage_multiplier = multiplier
	damage_boost_timer = duration
	has_damage_boost = true
	print("damage boost applied! multiplier: ", multiplier, "x for ", duration, " seconds")

func take_damage(damage: float, damage_type: float = 0.0, attacker: Node = null) -> void:
	if is_dead:
		return
	if attacker != null and recently_hit_by.has(attacker):
		return
	if attacker == null and is_invincible:
		return

	var final_damage: float = calculate_damage(damage, attacker)
	current_health -= int(round(final_damage))
	current_health = max(current_health, 0)
	run_damage_taken += final_damage

	print("player took %d damage from %s! health: %d/%d" % [int(round(final_damage)), str(attacker), current_health, max_health])
	emit_signal("health_changed", current_health, max_health)
	_flash_damage_tint()

	if current_health <= 0:
		die()
	else:
		if attacker != null:
			recently_hit_by.append(attacker)
			await get_tree().create_timer(invincibility_duration).timeout
			recently_hit_by.erase(attacker)
		else:
			is_invincible = true
			await get_tree().create_timer(invincibility_duration).timeout
			is_invincible = false

func die() -> void:
	if is_dead:
		return

	is_dead = true
	print("Player died!")
	velocity = Vector3.ZERO

	if state_machine:
		state_machine.travel("Death_A")

	show_game_over()

	await get_tree().create_timer(2.0).timeout

	var game_over_menu = get_parent().get_node_or_null("GameOverMenu")
	if game_over_menu:
		game_over_menu.show_game_over_menu()
	else:
		push_error("GameOverMenu node not found.")

func show_game_over():
	var health_ui_node = get_tree().current_scene.get_node_or_null("HealthUI")
	if health_ui_node:
		health_ui_node.show_game_over()

func go_to_main_menu():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func respawn() -> void:
	print("player respawning")

	current_health = max_health
	current_mana = max_mana
	current_stamina = max_stamina
	is_dead = false
	is_alive = true
	is_invincible = false
	is_attacking_melee = false
	damage_multiplier = 1.0
	has_damage_boost = false

	if state_machine:
		state_machine.travel("Idle")

	var room_manager = get_tree().get_first_node_in_group("room_manager")
	if room_manager:
		var terrain_root = room_manager.get_current_room()
		if terrain_root:
			var terrain_height = terrain_root.get_terrain_height(0.0, 0.0)
			global_position = Vector3(0.0, terrain_height + spawn_offset, 0.0)
		else:
			global_position = Vector3(0, 5, 0)
	else:
		global_position = Vector3(0, 5, 0)

	velocity = Vector3.ZERO
	emit_signal("health_changed", current_health, max_health)
	print("player respawned with %d health" % current_health)

func get_player_stats() -> Dictionary:
	return {
		"name": character_name,
		"class": character_class,
		"level": character_level,
		"health": current_health,
		"max_health": max_health,
		"mana": current_mana,
		"max_mana": max_mana,
		"stamina": current_stamina,
		"max_stamina": max_stamina,
		"damage": base_damage,
		"defence": base_defence,
		"current_defence": current_defence,
		"crit_chance": crit_chance,
		"crit_multiplier": crit_damage_multiplier,
		"damage_multiplier": damage_multiplier,
		"lifesteal": lifesteal,
		"is_alive": is_alive,
		"is_dead": is_dead,
		"total_experience": total_experience,
		"coins": coins
	}

func get_player_position() -> Vector3:
	return global_position

func set_player_position(position: Vector3) -> void:
	global_position = position

func is_player_alive() -> bool:
	return not is_dead

func get_character_name() -> String:
	return character_name

func set_character_name(value: String) -> void:
	character_name = value

func get_character_class() -> String:
	return character_class

func set_character_class(value: String) -> void:
	character_class = value

func get_max_health() -> int:
	return max_health

func set_max_health(value: int) -> void:
	max_health = max(value, 1)
	current_health = clamp(current_health, 0, max_health)

func get_max_mana() -> int:
	return max_mana

func set_max_mana(value: int) -> void:
	max_mana = max(value, 0)
	current_mana = clamp(current_mana, 0, max_mana)

func get_max_stamina() -> int:
	return max_stamina

func set_max_stamina(value: int) -> void:
	max_stamina = max(value, 0)
	current_stamina = clamp(current_stamina, 0, max_stamina)

func get_movement_speed() -> float:
	return movement_speed

func set_movement_speed(value: float) -> void:
	movement_speed = max(value, 0.0)

func get_base_damage() -> float:
	return base_damage

func set_base_damage(value: float) -> void:
	base_damage = max(value, 0.0)

func get_base_defence() -> float:
	return base_defence

func set_base_defence(value: float) -> void:
	base_defence = max(value, 0.0)

func get_current_health() -> int:
	return current_health

func set_current_health(value: int) -> void:
	current_health = clamp(value, 0, max_health)
	is_dead = current_health <= 0
	is_alive = not is_dead
	emit_signal("health_changed", current_health, max_health)

func get_current_mana() -> int:
	return current_mana

func set_current_mana(value: int) -> void:
	current_mana = clamp(value, 0, max_mana)

func get_current_stamina() -> int:
	return current_stamina

func set_current_stamina(value: int) -> void:
	current_stamina = clamp(value, 0, max_stamina)

func get_health_percentage() -> float:
	if max_health <= 0:
		return 0.0
	return float(current_health) / float(max_health)

func set_health_percentage(value: float) -> void:
	value = clamp(value, 0.0, 1.0)
	set_current_health(int(round(max_health * value)))

func get_is_alive() -> bool:
	return not is_dead

func set_is_alive(value: bool) -> void:
	is_dead = not value
	is_alive = value

func get_is_dead() -> bool:
	return is_dead

func set_is_dead(value: bool) -> void:
	is_dead = value
	is_alive = not value

func get_damage_multiplier() -> float:
	return damage_multiplier

func set_damage_multiplier(value: float) -> void:
	damage_multiplier = max(value, 0.0)

func get_current_defence() -> float:
	return current_defence

func set_current_defence(value: float) -> void:
	current_defence = max(value, 0.0)

func get_crit_chance() -> float:
	return crit_chance

func set_crit_chance(value: float) -> void:
	crit_chance = clamp(value, 0.0, 100.0)

func get_crit_multiplier() -> float:
	return crit_damage_multiplier

func set_crit_multiplier(value: float) -> void:
	crit_damage_multiplier = max(value, 1.0)

func get_attack_speed_multiplier() -> float:
	return attack_speed_multiplier

func set_attack_speed_multiplier(value: float) -> void:
	attack_speed_multiplier = max(value, 0.1)

func get_lifesteal() -> float:
	return lifesteal

func set_lifesteal(value: float) -> void:
	lifesteal = max(value, 0.0)

func get_active_effects() -> Array:
	return active_effects.duplicate()

func set_active_effects(effects: Array) -> void:
	active_effects = effects.duplicate()

func get_is_stunned() -> bool:
	return is_stunned

func set_is_stunned(value: bool) -> void:
	is_stunned = value

func get_is_slowed() -> bool:
	return is_slowed

func set_is_slowed(value: bool) -> void:
	is_slowed = value

func get_is_poisoned() -> bool:
	return is_poisoned

func set_is_poisoned(value: bool) -> void:
	is_poisoned = value

func get_is_invulnerable() -> bool:
	return is_invincible

func set_is_invulnerable(value: bool) -> void:
	is_invincible = value

func get_can_attack() -> bool:
	return can_attack

func set_can_attack(value: bool) -> void:
	can_attack = value

func add_effect(effect_type: String, duration: float, strength: float) -> void:
	var effect = {
		"type": effect_type,
		"duration": duration,
		"strength": strength
	}
	active_effects.append(effect)

func remove_effect(effect_type: String) -> void:
	for i in range(active_effects.size() - 1, -1, -1):
		if active_effects[i].get("type", "") == effect_type:
			active_effects.remove_at(i)

func has_effect(effect_type: String) -> bool:
	for effect in active_effects:
		if effect.get("type", "") == effect_type:
			return true
	return false

func update_effects(delta: float) -> void:
	if active_effects.is_empty():
		return

	for effect in active_effects:
		effect.duration -= delta

	for i in range(active_effects.size() - 1, -1, -1):
		if active_effects[i].duration <= 0.0:
			active_effects.remove_at(i)

	is_stunned  = has_effect("stun")
	is_slowed   = has_effect("slow")
	is_poisoned = has_effect("poison")

func add_experience(amount: int) -> void:
	if amount <= 0:
		return
	run_xp_collected += amount
	total_experience += amount
	print("xp collected this run: +%d (total: %d)" % [amount, run_xp_collected])

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	run_currency_collected += amount
	coins = run_currency_collected
	print("currency collected this run: +%d (total: %d)" % [amount, run_currency_collected])

func _get_experience_to_next_level() -> int:
	return 100 * character_level

func restore_mana(amount: float) -> void:
	if amount <= 0.0:
		return
	current_mana = clamp(current_mana + int(round(amount)), 0, max_mana)

func consume_mana(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if current_mana < int(round(amount)):
		return false
	current_mana -= int(round(amount))
	return true

func consume_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if current_stamina < int(round(amount)):
		return false
	current_stamina -= int(round(amount))
	stamina_use_cooldown_timer = stamina_regen_delay
	return true

func regenerate_health(delta: float) -> void:
	pass

func regenerate_mana(delta: float) -> void:
	mana_regen_timer += delta
	while mana_regen_timer >= 1.0:
		mana_regen_timer -= 1.0
		if current_mana < max_mana:
			current_mana = min(current_mana + 5, max_mana)

func regenerate_stamina(delta: float) -> void:
	stamina_use_cooldown_timer = max(stamina_use_cooldown_timer - delta, 0.0)
	if stamina_use_cooldown_timer <= 0.0 and current_stamina < max_stamina:
		stamina_regen_timer += delta
		while stamina_regen_timer >= 1.0:
			stamina_regen_timer -= 1.0
			if current_stamina < max_stamina:
				current_stamina = min(current_stamina + stamina_regen_per_second, max_stamina)
	else:
		stamina_regen_timer = 0.0

func deal_damage_to(target: Node, amount: float, damage_type: float = 0.0) -> void:
	if target == null:
		return
	var final_damage = calculate_damage(amount, target)
	run_damage_dealt += final_damage

	if target.has_method("take_damage"):
		target.take_damage(final_damage, damage_type, self)
	if lifesteal > 0.0 and final_damage > 0.0:
		heal(final_damage * lifesteal)

func calculate_damage(base_value: float, target: Node = null) -> float:
	var value = max(base_value, 0.0)
	value *= damage_multiplier
	value -= current_defence
	value = max(value, 0.0)
	return value

func roll_critical_hit() -> float:
	var final_multiplier = damage_multiplier
	var crit_roll = randi_range(1, 100)
	if crit_roll <= crit_chance:
		final_multiplier *= crit_damage_multiplier
		print("critical hit! roll: ", crit_roll, " <= ", crit_chance, " | damage multiplier: ", final_multiplier)
	return final_multiplier

func apply_knockback_to(target: Node, direction: Vector3, strength: float = 1.0) -> void:
	if target == null or direction == Vector3.ZERO:
		return
	if target is CharacterBody3D:
		var body := target as CharacterBody3D
		body.velocity += direction.normalized() * strength

func load_character_for_run() -> void:
	# renamed local to avoid shadowing the member character_id
	var selected_id = SaveManager.get_selected_character()
	var char_data = SaveManager.get_character_data(selected_id)

	if char_data.is_empty():
		print("error: no character data found! using mage defaults")
		character_name = "Mage"
		character_class = "mage"
	else:
		character_name = selected_id.capitalize()
		character_class = selected_id

	match character_class:
		"knight":
			max_health     = 150
			max_mana       = 20
			max_stamina    = 120
			base_damage    = 18.0
			crit_chance    = 5.0
			movement_speed = 4.0
			base_defence   = 5.0
		_:
			max_health     = 80
			max_mana       = 100
			max_stamina    = 100
			base_damage    = 10.0
			crit_chance    = 2.0
			movement_speed = 5.0
			base_defence   = 0.0

	if not char_data.is_empty():
		var bonuses = char_data.get("stat_bonuses", {})
		max_health     += bonuses.get("max_health", 0)
		max_mana       += bonuses.get("max_mana", 0)
		max_stamina    += bonuses.get("max_stamina", 0)
		base_damage    += bonuses.get("base_damage", 0.0)
		crit_chance    += bonuses.get("crit_chance", 0.0)
		movement_speed += bonuses.get("movement_speed", 0.0)

		print("loaded character: %s | class: %s | hp: %d | dmg: %.1f | speed: %.1f"
			% [character_name, character_class, max_health, base_damage, movement_speed])

	current_health  = max_health
	current_mana    = max_mana
	current_stamina = max_stamina

	emit_signal("health_changed", current_health, max_health)

	run_currency_collected = 0
	run_xp_collected       = 0
	run_enemies_killed     = 0
	run_bosses_killed      = 0
	run_damage_dealt       = 0.0
	run_damage_taken       = 0.0
	run_highest_wave       = 0
	coins                  = 0
	total_experience       = 0

func update_run_wave(wave: int) -> void:
	if wave > run_highest_wave:
		run_highest_wave = wave
		print("reached wave %d!" % wave)

func on_enemy_killed(enemy: Node, is_boss: bool = false) -> void:
	run_enemies_killed += 1

	if is_boss:
		run_bosses_killed += 1

	var xp_reward       = 100 if is_boss else 10
	var currency_reward = 50  if is_boss else 5

	xp_reward       = int(xp_reward       * (1.0 + run_highest_wave * 0.1))
	currency_reward = int(currency_reward * (1.0 + run_highest_wave * 0.1))

	add_experience(xp_reward)
	add_coins(currency_reward)

	if is_boss:
		print("boss killed! +%d xp, +%d currency" % [xp_reward, currency_reward])

	var notice = get_parent().get_node_or_null("BossDefeatedNotice")
	if notice:
		notice.show_notice()
	else:
			push_warning("BossDefeatedNotice not found")

func end_run(victory: bool) -> void:
	# renamed local to avoid shadowing the member character_id
	var selected_id = SaveManager.get_selected_character()

	SaveManager.complete_run(
		selected_id,
		run_highest_wave,
		run_currency_collected,
		run_xp_collected,
		run_enemies_killed,
		run_damage_dealt,
		run_damage_taken,
		run_bosses_killed
	)

	if victory:
		print("run completed successfully!")
	else:
		SaveManager.fail_run()
		print("run failed!")

	print("=== run summary ===")
	print("character: %s" % character_name)
	print("currency earned: %d" % run_currency_collected)
	print("xp earned: %d" % run_xp_collected)
	print("highest wave: %d" % run_highest_wave)
	print("enemies killed: %d" % run_enemies_killed)
	print("bosses killed: %d" % run_bosses_killed)
	print("damage dealt: %.0f" % run_damage_dealt)
	print("damage taken: %.0f" % run_damage_taken)
	print("==================")

func _change_transparency(translucent_alpha: float = 0.5) -> void:
	var model_node = get_node_or_null("Mage")
	if model_node == null:
		model_node = get_node_or_null("Knight")
	if model_node == null:
		return

	var meshes = model_node.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes:
		if mesh.mesh == null:
			continue
		var surface_count = mesh.mesh.get_surface_count()
		for surface_index in range(surface_count):
			var material = mesh.get_surface_override_material(surface_index)
			if material == null:
				material = mesh.mesh.surface_get_material(surface_index)
			if material == null:
				continue
			var new_material = material.duplicate()
			if new_material is BaseMaterial3D:
				new_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				new_material.depth_draw_mode = new_material.DEPTH_DRAW_ALWAYS
				var color = new_material.albedo_color
				color.a = translucent_alpha
				new_material.albedo_color = color
				mesh.set_surface_override_material(surface_index, new_material)

func _flash_damage_tint(duration: float = 0.15) -> void:
	if is_flashing_damage:
		return
	is_flashing_damage = true

	var model_node = get_node_or_null("Mage")
	if model_node == null:
		model_node = get_node_or_null("Knight")
	if model_node == null:
		is_flashing_damage = false
		return

	var meshes = model_node.find_children("*", "MeshInstance3D", true, false)
	var original_colors: Array = []

	for mesh: MeshInstance3D in meshes:
		if mesh.mesh == null:
			original_colors.append(null)
			continue
		var surface_count = mesh.mesh.get_surface_count()
		var mesh_originals: Array = []
		for surface_index in range(surface_count):
			var material = mesh.get_surface_override_material(surface_index)
			if material == null:
				material = mesh.mesh.surface_get_material(surface_index)
			if material == null:
				mesh_originals.append(null)
				continue
			var new_material = material.duplicate()
			if new_material is BaseMaterial3D:
				mesh_originals.append(new_material.albedo_color)
				new_material.albedo_color = Color(1.0, 0.1, 0.1, new_material.albedo_color.a)
				mesh.set_surface_override_material(surface_index, new_material)
			else:
				mesh_originals.append(null)
		original_colors.append(mesh_originals)

	await get_tree().create_timer(duration).timeout

	for i in range(meshes.size()):
		var mesh: MeshInstance3D = meshes[i]
		if mesh == null or mesh.mesh == null or original_colors[i] == null:
			continue
		var surface_count = mesh.mesh.get_surface_count()
		for surface_index in range(surface_count):
			var material = mesh.get_surface_override_material(surface_index)
			if material is BaseMaterial3D and original_colors[i][surface_index] != null:
				material.albedo_color = original_colors[i][surface_index]

	is_flashing_damage = false

func _return_to_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _kill_all_enemies():
	var enemies = get_tree().get_nodes_in_group("enemies")
	print("kill all enemies — found ", enemies.size())
	for enemy in enemies:
		if enemy.has_method("die"):
			enemy.die()
	print("all enemies killed!")

func _skip_to_boss_wave():
	print("skip to boss wave")
	_kill_all_enemies()

	var wave_manager = get_node_or_null("../WaveManager")
	if wave_manager == null:
		wave_manager = get_tree().get_first_node_in_group("wave_manager")

	if wave_manager and wave_manager.has_method("skip_to_boss_wave"):
		wave_manager.skip_to_boss_wave()
	else:
		print("error: wave manager not found or skip method missing!")

func _trap_boss_between_trees() -> void:
	var boss := _find_active_boss()
	if boss == null:
		print("debug trap: no active boss found")
		return

	if debug_tree_scenes.is_empty():
		print("debug trap: tree scenes missing")
		return

	# Keep the boss centered and place two nearby trees with a narrow gap.
	var root := get_tree().current_scene
	var trap_center := boss.global_position
	boss.velocity = Vector3.ZERO
	boss.global_position = trap_center

	var forward := Vector3.FORWARD
	var debug_player := get_tree().get_first_node_in_group("player") as Node3D
	if debug_player == null:
		debug_player = self
	if debug_player != null:
		forward = (debug_player.global_position - trap_center).normalized()
		forward.y = 0.0
		if forward.length_squared() <= 0.001:
			forward = Vector3.FORWARD
	var side := forward.cross(Vector3.UP).normalized()
	if side.length_squared() <= 0.001:
		side = Vector3.RIGHT

	var gap := 1.1
	var spawn_points := [
		trap_center + side * gap,
		trap_center - side * gap
	]

	for i in range(spawn_points.size()):
		var scene: PackedScene = debug_tree_scenes[i % debug_tree_scenes.size()]
		var tree := scene.instantiate() as Node3D
		if tree == null:
			continue
		tree.global_position = spawn_points[i]
		tree.rotation.y = randf() * TAU
		tree.add_to_group("obstacle")
		root.add_child(tree)

	print("debug trap: boss trapped between trees (J)")

func _find_active_boss() -> Enemy:
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		if enemy_node == null or not is_instance_valid(enemy_node):
			continue
		if enemy_node is Boss:
			return enemy_node as Enemy
	return null
