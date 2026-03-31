extends Boss

@export var minion_scene: PackedScene
@export var max_minions: int = 5
var active_minions: int = 0

func _ready():
	boss_name = "Summoner"
	base_health = 300.0
	base_damage = 20.0
	base_speed = 2.5
	special_ability_cooldown = 8.0
	special_ability_range = 15.0
	super._ready()

func perform_special_ability():
	if active_minions < max_minions and minion_scene:
		#animation b4 summoning
		if state_machine:
			state_machine.travel("attack")  # plays the cast aniamtion
		await get_tree().create_timer(0.4).timeout
		summon_minions()
	else:
		area_damage_attack()

func summon_minions():
	var num_to_summon = min(2, max_minions - active_minions)
	print("%s summoning %d minions!" % [boss_name, num_to_summon])
	for i in range(num_to_summon):
		var angle = randf() * TAU
		var offset = Vector3(cos(angle) * 3.0, 0, sin(angle) * 3.0)
		var minion = minion_scene.instantiate()
		get_parent().add_child(minion)
		minion.global_position = global_position + offset
		if minion.has_signal("enemy_died"):
			minion.enemy_died.connect(_on_minion_died)
		active_minions += 1

func _on_minion_died(_enemy, _exp):
	active_minions -= 1

func area_damage_attack():
	print("%s uses Area Blast!" % boss_name)
	if state_machine:
		state_machine.travel("attack")
	await get_tree().create_timer(0.4).timeout
	if player and global_position.distance_to(player.global_position) <= special_ability_range:
		emit_signal("enemy_damaged_player", special_ability_damage)

func get_enemy_type() -> String:
	return "Summoner Boss"
