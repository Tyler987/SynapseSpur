extends CharacterBody3D
class_name Enemy
@export var base_health: float = 100.0
@export var base_damage: float = 10.0
@export var base_speed: float = 3.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 1.0
@export var experience_value: int = 10

var current_health: float
var max_health: float
var current_damage: float
var current_speed: float

var player: Node3D
var is_attacking: bool = false
var can_attack: bool = true
var is_dead: bool = false

signal enemy_died(enemy, exp_value)
signal enemy_damaged_player(damage)

func _ready():
	current_health = base_health
	max_health = base_health
	current_damage = base_damage
	current_speed = base_speed
	
	player = get_tree().get_first_node_in_group("player")
	
	add_to_group("enemies")

func _physics_process(delta):
	if is_dead or not player:
		return
	
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0
	
	var distance_to_player = global_position.distance_to(player.global_position)
	
	if distance_to_player <= attack_range:
		if can_attack:
			attack_player()
	else:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		
		if not is_on_floor():
			velocity.y -= 9.8 * delta
		
		move_and_slide()
		
		look_at(player.global_position, Vector3.UP)
		rotation.x = 0
		rotation.z = 0

func attack_player():
	if not can_attack or is_attacking:
		return
	
	is_attacking = true
	can_attack = false
	
	emit_signal("enemy_damaged_player", current_damage)
	
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
	is_attacking = false

func take_damage(damage: float):
	if is_dead:
		return
	
	current_health -= damage
	
	flash_damage()
	
	if current_health <= 0:
		die()

func flash_damage():
	pass

func die():
	if is_dead:
		return
	
	is_dead = true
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

func get_enemy_type() -> String:
	return "Basic"
