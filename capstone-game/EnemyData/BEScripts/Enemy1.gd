extends Enemy

# Animation references
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")
@export var attack_damage: int = 15


func _ready():
	# Set base stats for this enemy type
	base_health = 60.0
	base_damage = 8.0
	base_speed = 6.0
	attack_cooldown = 0.8
	experience_value = 8
	
	super._ready()
	
	# Test direct animation playback
	var anim_player = get_node_or_null("Skeleton_Warrior/AnimationPlayer")
	if anim_player:
		print("AnimationPlayer found, has animations: ", anim_player.get_animation_list())
		anim_player.play("Idle_A")
		print("Playing Idle_A directly")
	else:
		print("ERROR: AnimationPlayer not found!")
	
	# Activate AnimationTree
	if animation_tree:
		animation_tree.active = true
		print("Enemy1 AnimationTree activated")
		
		await get_tree().process_frame
		if state_machine:
			state_machine.start("idle")
			print("Started at state: ", state_machine.get_current_node())
		else:
			print("ERROR: state_machine is null!")
			
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta):
	# Call parent physics first
	super._physics_process(delta)
	
	# Handle animations
	if state_machine:
		update_animations()
		
	if player and not is_attacking:
		var distance = global_position.distance_to(player.global_position)
		if distance <= attack_range and can_attack:
			attack_player()

# Update animation state based on enemy state
func update_animations():
	if is_dead:
		state_machine.travel("death")
	elif is_attacking:
		state_machine.travel("attack")
	elif velocity.length() > 0.1:
		state_machine.travel("walk")
	else:
		state_machine.travel("idle")

# Override parent die function to play death animation
func die():
	if is_dead:
		return
	
	is_dead = true
	
	# Drop healing orb BEFORE playing death animation
	if drop_healing_orb and healing_orb_scene:
		spawn_healing_orb()
	
	# Disable AnimationTree and play death animation directly
	animation_tree.active = false
	
	var anim_player = get_node_or_null("Skeleton_Warrior/AnimationPlayer")
	if anim_player:
		anim_player.play("Death_A")
	
	await get_tree().create_timer(2.0).timeout
	
	emit_signal("enemy_died", self, experience_value)
	queue_free()

func get_enemy_type() -> String:
	return "Fast"
	
	
func attack_player():
	is_attacking = true
	can_attack = false
	
	# Play attack animation
	state_machine.travel("attack")
	
	await get_tree().create_timer(0.5).timeout
	if player and global_position.distance_to(player.global_position) <= attack_range:
		player.take_damage(attack_damage, self)

	await get_tree().create_timer(0.5).timeout
	is_attacking = false

	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
