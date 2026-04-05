extends Boss

var is_enraged: bool = false
var enrage_threshold: float = 0.5
var is_frenzied: bool = false
var frenzy_threshold: float = 0.25

func _ready():
	boss_name = "Berserker"
	base_health = 100.0
	base_damage = 25.0
	base_speed = 3.0
	special_ability_cooldown = 6.0
	special_ability_range = 8.0
	attack_cooldown = 1.5
	
	super._ready()

func _physics_process(delta):
	check_rage_state()
	super._physics_process(delta)

func check_rage_state():
	var health_percent = current_health / max_health
	
	if health_percent <= frenzy_threshold and not is_frenzied:
		enter_frenzy()
	elif health_percent <= enrage_threshold and not is_enraged:
		enter_enrage()

func enter_enrage():
	if is_enraged:
		return
	
	is_enraged = true
	print("%s is ENRAGED!" % boss_name)
	
	# attack animation as enraged
	if state_machine:
		state_machine.travel("attack")
	
	current_speed *= 1.5
	current_damage *= 1.3
	attack_cooldown *= 0.8

func enter_frenzy():
	if is_frenzied:
		return
	
	is_frenzied = true
	print("%s enters FRENZY!" % boss_name)
	
	# like enraged but lower hp
	if state_machine:
		state_machine.travel("attack")
	
	current_speed *= 1.8
	current_damage *= 1.5
	attack_cooldown *= 0.6
	special_ability_cooldown *= 0.5

func perform_special_ability():
	charge_attack()

func charge_attack():
	if not player:
		return
	
	print("%s uses Charge Attack!" % boss_name)
	
	# animation before charge
	if state_machine:
		state_machine.travel("attack")
	await get_tree().create_timer(0.4).timeout
	
	if is_dead:
		return
	
	var direction = (player.global_position - global_position).normalized()
	direction.y = 0
	
	var charge_speed = current_speed * 3.0
	var charge_duration = 1.0
	var elapsed = 0.0
	
	while elapsed < charge_duration:
		velocity.x = direction.x * charge_speed
		velocity.z = direction.z * charge_speed
		move_and_slide()
		
		if global_position.distance_to(player.global_position) <= attack_range * 2:
			emit_signal("enemy_damaged_player", special_ability_damage)
			break
		
		await get_tree().create_timer(0.05).timeout
		elapsed += 0.05

# mirror enemy death
func die():
	if is_dead:
		return
	
	is_dead = true
	
	var player_node = get_tree().get_first_node_in_group("player")
	if player_node and player_node.has_method("on_enemy_killed"):
		player_node.on_enemy_killed(self, true)  # true = is a boss
	
	spawn_orb()
	
	# hands off the animation player
	if animation_tree:
		animation_tree.active = false
	
	var anim_player = get_node_or_null("AnimationPlayer")
	if anim_player:
		anim_player.play("death")
	
	await get_tree().create_timer(2.0).timeout
	emit_signal("enemy_died", self, experience_value)
	queue_free()

func take_damage(damage: float, damage_type: float = 0.0, attacker: Node = null):
	super.take_damage(damage, damage_type, attacker)
	
	# enraged absorbs 10% damage as health
	if is_enraged and not is_dead:
		current_health += damage * 0.1
		current_health = min(current_health, max_health)
	
	# enraged absorbs 10% damage as health
	if is_enraged and not is_dead:
		current_health += damage * 0.1
		current_health = min(current_health, max_health)

func get_enemy_type() -> String:
	return "Berserker Boss"

func get_current_health() -> float:
	return current_health

func get_maximum_health() -> float:
	return max_health

func set_current_health(value: float):
	current_health = clamp(value, 0.0, max_health)

func set_maximum_health(value: float):
	max_health = max(value, 0.0)
	if current_health > max_health:
		current_health = max_health
