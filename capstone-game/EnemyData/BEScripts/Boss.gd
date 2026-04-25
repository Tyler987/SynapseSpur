extends Enemy
class_name Boss

@export var boss_name: String = "Boss"
@export var special_ability_cooldown: float = 10.0
@export var special_ability_damage: float = 50.0
@export var special_ability_range: float = 10.0

var can_use_special: bool = true

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")

func _ready():
	base_health *= 5.0
	base_damage *= 2.0
	base_speed *= 0.8
	attack_cooldown = 1.2  # slower boss attack

	super._ready()
	
	# lower pitch to be boss soundy
	if hit:
		hit.pitch_scale = 0.8
	if walk:
		walk.pitch_scale = 0.8
	if die_sound:
		die_sound.pitch_scale = 0.7
	
	experience_value *= 10

	# uses animation tree like enemy
	if animation_tree:
		animation_tree.active = true
		await get_tree().process_frame
		if state_machine:
			state_machine.start("idle")
			print(boss_name, " animation tree started")
		else:
			print("ERROR: Boss state_machine is null!")
	else:
		print("ERROR: Boss AnimationTree not found!")

func _physics_process(delta):
	super._physics_process(delta)
	if is_dead or not player or is_player_dead():
		return
	if state_machine:
		update_animations()
	if can_use_special:
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= special_ability_range:
			use_special_ability()

func update_animations():
	if is_dead:
		state_machine.travel("death")
	elif is_player_dead():
		state_machine.travel("idle")
	elif is_attacking:
		state_machine.travel("attack")
	elif velocity.length() > 0.1:
		state_machine.travel("run")
	else:
		state_machine.travel("idle")

# override attack
func attack_player():
	if not can_attack or is_attacking:
		return
	if is_player_dead():
		return
	is_attacking = true
	can_attack = false
	if state_machine:
		state_machine.travel("attack")
	await get_tree().create_timer(0.6).timeout
	if player and not is_dead and not is_player_dead():
		if global_position.distance_to(player.global_position) <= attack_range:
			if player.has_method("take_damage"):
				player.take_damage(current_damage, 0.0, self)
	await get_tree().create_timer(attack_cooldown).timeout
	is_attacking = false
	can_attack = true

func use_special_ability():
	can_use_special = false
	perform_special_ability()
	await get_tree().create_timer(special_ability_cooldown).timeout
	can_use_special = true

func perform_special_ability():
	if player and global_position.distance_to(player.global_position) <= special_ability_range:
		emit_signal("enemy_damaged_player", special_ability_damage)

func die():
	if is_dead:
		return

	is_dead = true

	var player_node = get_tree().get_first_node_in_group("player")
	if player_node and player_node.has_method("on_enemy_killed"):
		player_node.on_enemy_killed(self, true)

	spawn_orb()

	#death animation
	if animation_tree:
		animation_tree.active = false

	var anim_player = get_node_or_null("AnimationPlayer")
	if anim_player:
		anim_player.play("death") 

	await get_tree().create_timer(2.0).timeout

	emit_signal("enemy_died", self, experience_value)
	queue_free()

func scale_stats(round_num: int, _wave: int):
	var round_multiplier = 1.0 + (round_num - 1) * 0.4
	max_health = base_health * round_multiplier
	current_health = max_health
	current_damage = base_damage * round_multiplier
	current_speed = base_speed * (1.0 + (round_multiplier - 1.0) * 0.3)
	special_ability_damage = special_ability_damage * round_multiplier

func get_enemy_type() -> String:
	return boss_name
