extends CharacterBody3D
class_name Enemy

# Base stats for the enemy
@export var base_health: float = 100.0
@export var base_damage: float = 10.0
@export var base_speed: float = 3.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 1.0
@export var experience_value: int = 10
@onready var hit : AudioStreamPlayer3D = $hit
@onready var walk: AudioStreamPlayer3D = $walk
@onready var die_sound: AudioStreamPlayer3D = $die

# Current stats (scaled by round/wave)
var current_health: float
var max_health: float
var current_damage: float
var current_speed: float

# State tracking
var player: Node3D
var is_attacking: bool = false
var can_attack: bool = true
var is_dead: bool = false

# audio assistance
var die_sound_played = false

signal enemy_died(enemy, exp_value)
signal enemy_damaged_player(damage)

func _ready():
	# Initialize stats
	current_health = base_health
	max_health = base_health
	current_damage = base_damage
	current_speed = base_speed
	
	# Find player and add to enemies group
	player = get_tree().get_first_node_in_group("player")
	add_to_group("enemies")
	print(name, " spawned with health: ", current_health)
	
	# Change walking sound
	if walk:
		walk.pitch_scale = 0.5

func _physics_process(delta):
	if is_dead or not player:
		return
	
	# Calculate direction to player
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0
	
	var distance_to_player = global_position.distance_to(player.global_position)
	
	# Stop movement while attacking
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
		# Apply gravity
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		else:
			# Jump if stuck and player is far away
			if velocity.length() < 0.5 and distance_to_player > attack_range * 2.5:
				velocity.y = 3.0
		
		# Move towards player
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed

	update_audio()
	move_and_slide()
	
	# Look at player horizontally
	var horizontal_direction = player.global_position - global_position
	horizontal_direction.y = 0
	
	if horizontal_direction.length() > 0.1:
		var target_position = global_position + horizontal_direction
		look_at(target_position, Vector3.UP)
		rotation.x = 0
		rotation.z = 0

func update_audio():
	# currently only used for walking for efficiency
	if not walk or not die_sound:
		print("no proper audio!")
		return
	if velocity.x == 0 and velocity.y == 0:
		walk.stop()
	elif not walk.playing:
		walk.play()

# Attack the player and deal damage
func attack_player():
	if not can_attack or is_attacking:
		return
	
	is_attacking = true
	can_attack = false
	
	emit_signal("enemy_damaged_player", current_damage)
	
	# Wait for attack cooldown
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
	is_attacking = false

# Take damage from player attacks
func take_damage(damage: float):
	if is_dead:
		return
	
	hit.play()
	current_health -= damage
	
	if current_health <= 0:
		die_sound.play()
		die()

# Handle enemy death
func die():
	if is_dead:
		print("DEAD!")
		return
	
	is_dead = true
	
	# Wait before removing from scene
	await get_tree().create_timer(1.5).timeout
	
	emit_signal("enemy_died", self, experience_value)
	queue_free()

# Scale stats based on round and wave number
func scale_stats(round_num: int, wave: int):
	var round_multiplier = 1.0 + (round_num - 1) * 0.3
	var wave_multiplier = 1.0 + (wave - 1) * 0.1
	
	var total_multiplier = round_multiplier * wave_multiplier
	
	# Apply scaling to stats
	max_health = base_health * total_multiplier
	current_health = max_health
	current_damage = base_damage * total_multiplier
	current_speed = base_speed * (1.0 + (total_multiplier - 1.0) * 0.5)

func get_enemy_type() -> String:
	return "Basic"
