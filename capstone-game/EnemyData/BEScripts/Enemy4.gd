extends Enemy

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine = animation_tree.get("parameters/playback")
@export var attack_damage: int = 15

func _ready():
	base_health = 60.0
	base_damage = 8.0
	base_speed = 6.0
	attack_cooldown = 0.8
	experience_value = 8

	super._ready()

	var anim_player = get_node_or_null("Skeleton_Warrior/AnimationPlayer")
	if anim_player:
		print("animationplayer found, has animations: ", anim_player.get_animation_list())
		anim_player.play("Idle_A")
		print("playing idle_a directly")
	else:
		print("error: animationplayer not found!")

	if animation_tree:
		animation_tree.active = true
		print("enemy1 animationtree activated")
		await get_tree().process_frame
		if state_machine:
			state_machine.start("idle")
			print("started at state: ", state_machine.get_current_node())
		else:
			print("error: state_machine is null!")

	# find visable player
	var nodes = get_tree().get_nodes_in_group("player")
	for node in nodes:
		if node.has_method("take_damage") and node.visible:
			player = node as Node3D
			break

func _physics_process(delta):
	super._physics_process(delta)

# func take_damage(damage: float, _damage_type: float):
func take_damage(damage: float, damage_type: float = 0.0, attacker: Node = null):
	super.take_damage(damage, damage_type, attacker)
	
	if current_health <= max_health * 0.2 and not is_dead:
		explode()

	if player and not is_attacking:
		var distance = global_position.distance_to(player.global_position)
		if distance <= attack_range and can_attack:
			attack_player()

func update_animations():
	if is_dead:
		state_machine.travel("death")
	elif is_attacking:
		state_machine.travel("attack")
	elif velocity.length() > 0.1:
		state_machine.travel("walk")
	else:
		state_machine.travel("idle")

func die():
	if is_dead:
		return

	can_attack = false
	is_dead = true

	spawn_orb()

	animation_tree.active = false

	var anim_player = get_node_or_null("Skeleton_Warrior/AnimationPlayer")
	if anim_player:
		anim_player.play("Death_A")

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
	current_health = clamp(value, 0, max_health)

func set_maximum_health(value: float):
	max_health = max(value, 0)
	current_health = min(current_health, max_health)

func attack_player():
	is_attacking = true
	can_attack = false

	state_machine.travel("attack")

	await get_tree().create_timer(0.5).timeout
	if player and global_position.distance_to(player.global_position) <= attack_range:
		player.take_damage(attack_damage, 0.0, self)

	await get_tree().create_timer(0.5).timeout
	is_attacking = false

	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true
