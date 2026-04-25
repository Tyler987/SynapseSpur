extends CharacterBody3D
class_name Enemy

@export var healing_orb_scene: PackedScene = preload("res://EnemyData/Enemies/HealingOrb.tscn")
@export var damage_orb_scene: PackedScene = preload("res://EnemyData/Enemies/DamageOrb.tscn")
@export var orb_drop_chance: float = 0.5

@export var base_health: float = 100.0
@export var base_damage: float = 10.0
@export var base_speed: float = 4.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 0.0
@export var experience_value: int = 10

var current_health: float
var max_health: float
var current_damage: float
var current_speed: float

var _slow_effect_id: int = 0

var player: Node3D
var is_attacking: bool = false
var can_attack: bool = true
var is_dead: bool = false

@onready var hit: AudioStreamPlayer3D = $hit
@onready var walk: AudioStreamPlayer3D = $walk
@onready var die_sound: AudioStreamPlayer3D = $die

signal enemy_died(enemy, exp_value)
signal enemy_damaged_player(damage)

# obstacle avoidance information
@export var obstacle_probe_distance: float = 4.5
@export var obstacle_probe_radius: float = 0.9
@export var avoidance_angles: Array[float] = [30.0, 50.0, 70.0, 90.0]
@export var stuck_time_threshold: float = 0.25
@export var backup_time: float = 0.75

var _stuck_timer: float = 0.0
var _backup_timer: float = 0.0
var _backup_direction: Vector3 = Vector3.ZERO


func _ready():
	current_health = base_health
	max_health = base_health
	current_damage = base_damage
	current_speed = base_speed

	player = get_tree().get_first_node_in_group("player")
	add_to_group("enemies")
	print(name, " spawned with health: ", current_health)

	if hit and die_sound and walk:
		hit.set_volume_db(-3)
		die_sound.set_volume_db(-3)
		walk.set_volume_db(-6)

func is_player_dead() -> bool:
	if not is_instance_valid(player):
		return false
	if "is_dead" in player:
		return player.is_dead
	if player.has_method("get_is_dead"):
		return player.get_is_dead()
	return false

func _ray_hits_obstacle(direction: Vector3, lateral_offset: float = 0.0) -> bool:
	if direction.length_squared() <= 0.001:
		return true

	var flat_direction := direction.normalized()
	flat_direction.y = 0.0
	var origin := global_position + Vector3(0, obstacle_probe_radius, 0)
	if abs(lateral_offset) > 0.001:
		var side := flat_direction.cross(Vector3.UP).normalized()
		origin += side * lateral_offset

	var query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + flat_direction * obstacle_probe_distance
	)
	query.collision_mask = collision_mask
	query.exclude = [self]

	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return false

	var collider = result.get("collider")
	return collider != null and collider.is_in_group("obstacle")

func _get_steering_direction(target_direction: Vector3) -> Vector3:
	if target_direction.length_squared() <= 0.001:
		return Vector3.ZERO

	var desired := target_direction
	desired.y = 0.0

	var center_blocked := _ray_hits_obstacle(desired, 0.0)
	var left_blocked := _ray_hits_obstacle(desired, obstacle_probe_radius)
	var right_blocked := _ray_hits_obstacle(desired, -obstacle_probe_radius)

	if not center_blocked and not left_blocked and not right_blocked:
		return desired

	var best_direction := Vector3.ZERO
	var best_score := -1.0

	for angle_deg in avoidance_angles:
		var angle_rad := deg_to_rad(angle_deg)

		var left_dir := desired.rotated(Vector3.UP, angle_rad).normalized()
		left_dir.y = 0.0
		var left_hits := int(_ray_hits_obstacle(left_dir, 0.0)) + int(_ray_hits_obstacle(left_dir, obstacle_probe_radius)) + int(_ray_hits_obstacle(left_dir, -obstacle_probe_radius))
		var left_score := 3.0 - float(left_hits)
		if left_score > best_score:
			best_score = left_score
			best_direction = left_dir
		if left_hits == 0:
			return left_dir

		var right_dir := desired.rotated(Vector3.UP, -angle_rad).normalized()
		right_dir.y = 0.0
		var right_hits := int(_ray_hits_obstacle(right_dir, 0.0)) + int(_ray_hits_obstacle(right_dir, obstacle_probe_radius)) + int(_ray_hits_obstacle(right_dir, -obstacle_probe_radius))
		var right_score := 3.0 - float(right_hits)
		if right_score > best_score:
			best_score = right_score
			best_direction = right_dir
		if right_hits == 0:
			return right_dir

	if best_score > 0.0:
		return best_direction

	return Vector3.ZERO

func _start_backup_mode(target_direction: Vector3) -> void:
	var flat_target := target_direction.normalized()
	flat_target.y = 0.0

	if flat_target.length_squared() <= 0.001:
		_backup_direction = Vector3.BACK
	else:
		var backward_dir := -flat_target
		var left_dir := flat_target.rotated(Vector3.UP, deg_to_rad(90)).normalized()
		var right_dir := flat_target.rotated(Vector3.UP, deg_to_rad(-90)).normalized()
		left_dir.y = 0.0
		right_dir.y = 0.0

		if not _ray_hits_obstacle(backward_dir, 0.0):
			_backup_direction = backward_dir
		elif not _ray_hits_obstacle(left_dir, 0.0):
			_backup_direction = left_dir
		elif not _ray_hits_obstacle(right_dir, 0.0):
			_backup_direction = right_dir
		else:
			_backup_direction = backward_dir

	_backup_timer = backup_time
	_stuck_timer = 0.0

func freeze_and_idle(delta: float) -> void:
	velocity.x = 0
	velocity.z = 0
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0
	if walk and walk.playing:
		walk.stop()
	is_attacking = false
	move_and_slide()

func _physics_process(delta):
	if is_dead:
		return

	if not is_instance_valid(player) or not player.has_method("take_damage"):
		player = null
		var nodes = get_tree().get_nodes_in_group("player")
		for node in nodes:
			if node.has_method("take_damage") and node.visible:
				player = node as Node3D
				break

	if not player:
		return

	if is_player_dead():
		freeze_and_idle(delta)
		return

	var direction = (player.global_position - global_position).normalized()
	direction.y = 0

	var distance_to_player = global_position.distance_to(player.global_position)
	var pre_move_position := global_position

	if is_attacking:
		velocity.x = 0
		velocity.z = 0
		if not is_on_floor():
			velocity.y -= 9.8 * delta
	elif distance_to_player <= attack_range:
		velocity.x = 0
		velocity.z = 0
		if can_attack:
			attack_player()
	else:
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		else:
			if velocity.length() < 0.5 and distance_to_player > attack_range * 2.5:
				velocity.y = 3.0
		
		if _backup_timer > 0.0: # backup just incase
			_backup_timer -= delta # count down from time frame
			# move in the backup direction
			velocity.x = _backup_direction.x * current_speed
			velocity.z = _backup_direction.z * current_speed
		else:
			var steering_dir := _get_steering_direction(direction)
			if steering_dir == Vector3.ZERO:
				velocity.x = 0.0
				velocity.z = 0.0
			else:
				velocity.x = steering_dir.x * current_speed
				velocity.z = steering_dir.z * current_speed

	if position.y <= -10:
		push_error("enemy underground, killing!")
		die()

	update_audio()
	move_and_slide()
	var post_move_position := global_position
	var horizontal_delta := post_move_position - pre_move_position
	horizontal_delta.y = 0.0
	if _backup_timer <= 0.0 and distance_to_player > attack_range and (velocity.x != 0.0 or velocity.z != 0.0):
		var actual_distance := horizontal_delta.length()
		var expected_distance: float = Vector2(velocity.x, velocity.z).length() * delta
	
		if expected_distance > 0.001 and actual_distance < expected_distance * 0.2:
			_stuck_timer += delta
			if _stuck_timer >= stuck_time_threshold:
				_start_backup_mode(direction)
		else:
			_stuck_timer = 0.0
	else:
		if _backup_timer <= 0.0:
			_stuck_timer = 0.0

	var horizontal_direction = player.global_position - global_position
	horizontal_direction.y = 0
	if horizontal_direction.length() > 0.1:
		var target_position = global_position + horizontal_direction
		look_at(target_position, Vector3.UP)
		rotation.x = 0
		rotation.z = 0

func update_audio():
	if not walk:
		return
	if velocity.x == 0 and velocity.y == 0:
		walk.stop()
	elif not walk.playing:
		walk.play()

func attack_player():
	if not can_attack or is_attacking:
		return
	if is_player_dead():
		return

	is_attacking = true
	can_attack = false

	await get_tree().create_timer(0.0).timeout

	if player and not is_dead and not is_player_dead():
		if global_position.distance_to(player.global_position) <= attack_range:
			if player.has_method("take_damage"):
				player.take_damage(current_damage, 0.0, self)

	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
	is_attacking = false

func take_damage(damage: float, damage_type: float = 0.0, attacker: Node = null):
	if is_dead:
		return
	if hit:
		hit.play()
	current_health -= damage
	if current_health <= 0:
		if die_sound:
			die_sound.play()
		die()

func die():
	if is_dead:
		return
	is_dead = true

	var player_node = get_tree().get_first_node_in_group("player")
	if player_node and player_node.has_method("on_enemy_killed"):
		player_node.on_enemy_killed(self, false)

	spawn_orb()

	await get_tree().create_timer(1.5).timeout
	emit_signal("enemy_died", self, experience_value)
	queue_free()

func scale_stats(round_num: int, wave: int):
	var round_multiplier = 1.0 + (round_num - 1) * 0.3
	var wave_multiplier = 1.0 + (wave - 1) * 0.1
	var total_multiplier = round_multiplier * wave_multiplier
	max_health = base_health * total_multiplier
	current_health = max_health
	current_damage = base_damage * total_multiplier
	current_speed = base_speed * (1.0 + (total_multiplier - 1.0) * 0.5)

func apply_slow(slow_factor: float, duration: float) -> void:
	if is_dead:
		return
	slow_factor = clamp(slow_factor, 0.0, 1.0)
	_slow_effect_id += 1
	var this_id := _slow_effect_id
	current_speed = base_speed * slow_factor
	var timer := get_tree().create_timer(duration)
	await timer.timeout
	if is_dead or this_id != _slow_effect_id:
		return
	current_speed = base_speed

func get_enemy_type() -> String:
	return "Basic"

func get_current_health() -> float:
	return current_health

func get_maximum_health() -> float:
	return max_health

func set_current_health(value: float):
	current_health = clamp(value, 0, max_health)

func set_maximum_health(value: float):
	max_health = max(value, 0)
	current_health = min(current_health, max_health)

func spawn_orb():
	if randf() > orb_drop_chance:
		return
	var orb_scene = healing_orb_scene if randf() < 0.5 else damage_orb_scene
	if not orb_scene:
		return
	var orb = orb_scene.instantiate()
	get_tree().current_scene.add_child(orb)
	orb.global_position = global_position
	print("spawned orb at: ", global_position)
