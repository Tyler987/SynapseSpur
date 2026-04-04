extends Enemy

# animation references
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")

@export var attack_damage: int = 15

func _ready():
	# set base stats for this enemy type
	base_health = 60.0
	base_damage = 8.0
	base_speed = 6.0
	attack_cooldown = 0.8
	experience_value = 8
	
	super._ready()
	
	# test direct animation playback
	var anim_player = get_node_or_null("Skeleton_Warrior/AnimationPlayer")
	if anim_player:
		# print("animationplayer found, has animations: ", anim_player.get_animation_list())
		anim_player.play("Idle_A")
		# print("playing idle_a directly")
	else:
		print("error: animationplayer not found!")
	
	# activate animationtree
	if animation_tree:
		animation_tree.active = true
		# print("enemy1 animationtree activated")
		
		await get_tree().process_frame
		if state_machine:
			state_machine.start("idle")
			print("started at state: ", state_machine.get_current_node())
		else:
			print("error: state_machine is null!")
	
	# find player reference
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta):
	# call parent physics first
	super._physics_process(delta)
	
	# handle animations
	if state_machine:
		update_animations()
	
	# check if player is in attack range
	if player and not is_attacking:
		var distance = global_position.distance_to(player.global_position)
		if distance <= attack_range and can_attack:
			attack_player()

# update animation state based on enemy state
func update_animations():
	if is_dead:
		state_machine.travel("death")
	elif is_attacking:
		state_machine.travel("attack")
	elif velocity.length() > 0.1:
		state_machine.travel("walk")
	else:
		state_machine.travel("idle")

# override parent die function to play death animation
func die():
	if is_dead:
		return
	
	is_dead = true
	
	# drop orb before playing death animation
	spawn_orb()
	
	# disable animationtree and play death animation directly
	animation_tree.active = false
	
	var anim_player = get_node_or_null("Skeleton_Warrior/AnimationPlayer")
	if anim_player:
		anim_player.play("Death_A")
	
	# wait for death animation to finish
	await get_tree().create_timer(2.0).timeout
	
	emit_signal("enemy_died", self, experience_value)
	queue_free()

func get_enemy_type() -> String:
	return "Fast"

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
	
func attack_player():
	is_attacking = true
	can_attack = false
	
	# play attack animation
	state_machine.travel("attack")
	
	# delay before applying damage
	await get_tree().create_timer(0.5).timeout
	if player and global_position.distance_to(player.global_position) <= attack_range:
		player.take_damage(attack_damage, 0.0, self)
	
	# finish attack animation
	await get_tree().create_timer(0.5).timeout
	is_attacking = false
	
	# wait for cooldown before next attack
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
