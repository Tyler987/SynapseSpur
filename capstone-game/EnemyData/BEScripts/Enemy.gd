extends CharacterBody3D
class_name Enemy

# orb drop system
@export var healing_orb_scene: PackedScene = preload("res://EnemyData/Enemies/HealingOrb.tscn")
@export var damage_orb_scene: PackedScene = preload("res://EnemyData/Enemies/DamageOrb.tscn")
@export var orb_drop_chance: float = 0.5

# base stats for the enemy
@export var base_health: float = 100.0
@export var base_damage: float = 10.0
@export var base_speed: float = 4.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 0.0
@export var experience_value: int = 10

# current stats (scaled by round/wave)
var current_health: float
var max_health: float
var current_damage: float
var current_speed: float

# slow effect tracking
var _slow_effect_id: int = 0

# state tracking
var player: Node3D
var is_attacking: bool = false
var can_attack: bool = true
var is_dead: bool = false
var last_pos: Array[Vector3] = []

# audio assistance
@onready var hit : AudioStreamPlayer3D = $hit
@onready var walk: AudioStreamPlayer3D = $walk
@onready var die_sound: AudioStreamPlayer3D = $die

signal enemy_died(enemy, exp_value)
signal enemy_damaged_player(damage)

func _ready():
	# initialize stats
	current_health = base_health
	max_health = base_health
	current_damage = base_damage
	current_speed = base_speed
	
	# find player and add to enemies group
	player = get_tree().get_first_node_in_group("player")
	add_to_group("enemies")
	print(name, " spawned with health: ", current_health)
	
	# lower volume for enemies
	if hit and die_sound and walk:
		hit.set_volume_db(-3)
		die_sound.set_volume_db(-3)
		walk.set_volume_db(-6)

func _physics_process(delta):
	# skip processing if dead or no player
	if is_dead or not player:
		return
	
	# calculate direction to player
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0
	
	var distance_to_player = global_position.distance_to(player.global_position)
	
	# stop movement while attacking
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
		# apply gravity
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		else:
			# jump if stuck and player is far away
			if velocity.length() < 0.5 and distance_to_player > attack_range * 2.5:
				velocity.y = 3.0
		
		# move towards player
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	
	# aidan: fallback in case the enemy spawns under the arena
	if position.y <= -10:
		# kill it, we can't reach it
		push_error("enemy underground, killing!")
		die()
	# also check if it's been stuck
	if last_pos.size() >= 3:
		var last = last_pos[-1]
		var last2 = last_pos[-2]
		var last3 = last_pos[-3]
		if not is_attacking and last == last2 and last2 == last3:
			# stuck
			push_error("enemy stuck, killing!")
			die()
	
	# trim the array so it doesn't take a TON of space
	if last_pos.size() >=4:
		last_pos.pop_front()
	
	update_audio()
	move_and_slide()
	
	# look at player horizontally
	var horizontal_direction = player.global_position - global_position
	horizontal_direction.y = 0
	
	if horizontal_direction.length() > 0.1:
		var target_position = global_position + horizontal_direction
		look_at(target_position, Vector3.UP)
		rotation.x = 0
		rotation.z = 0

func update_audio():
	# Currently only for walking; placing audio processing for one offs is more efficient
	if not walk or not die_sound:
		# print("no proper audio!") # should make a warning instead of a print
		return
	if velocity.x == 0 and velocity.y == 0:
		walk.stop()
	elif not walk.playing:
		walk.play()

# attack the player and deal damage
func attack_player():
	if not can_attack or is_attacking:
		return

	is_attacking = true
	can_attack = false

	# wait before hit lands
	await get_tree().create_timer(0.0).timeout

	# only deal damage if still in range when hit lands
	if player and not is_dead:
		if global_position.distance_to(player.global_position) <= attack_range:
			if player.has_method("take_damage"):
				player.take_damage(current_damage, 0.0, self)

	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
	is_attacking = false

# take damage from player attacks
func take_damage(damage: float):
	if is_dead:
		return
	
	if hit:
		hit.play()
	current_health -= damage
	
	if current_health <= 0:
		if die_sound:
			die_sound.play()
		die()

# handle enemy death
func die():
	if is_dead:
		return
	
	is_dead = true
	
	# Notify player of kill BEFORE death animation
	var player_node = get_tree().get_first_node_in_group("player")
	if player_node and player_node.has_method("on_enemy_killed"):
		player_node.on_enemy_killed(self, false)  # false = not a boss
	
	spawn_orb()
	
	await get_tree().create_timer(1.5).timeout
	
	emit_signal("enemy_died", self, experience_value)
	queue_free()

# scale stats based on round and wave number
func scale_stats(round_num: int, wave: int):
	# calculate multipliers based on progression
	var round_multiplier = 1.0 + (round_num - 1) * 0.3
	var wave_multiplier = 1.0 + (wave - 1) * 0.1
	
	var total_multiplier = round_multiplier * wave_multiplier
	
	# apply scaling to stats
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
	current_health = value
	if current_health < 0:
		current_health = 0
	if current_health > max_health:
		current_health = max_health

func set_maximum_health(value: float):
	max_health = value
	if max_health < 0:
		max_health = 0
	if current_health > max_health:
		current_health = max_health

func spawn_orb():
	# 50% chance to spawn an orb
	if randf() > orb_drop_chance:
		return
	
	# randomly choose between healing and damage orb (50/50)
	var orb_scene = healing_orb_scene if randf() < 0.5 else damage_orb_scene
	
	if not orb_scene:
		return
	
	var orb = orb_scene.instantiate()
	get_tree().current_scene.add_child(orb)
	orb.global_position = global_position
	print("spawned orb at: ", global_position)
