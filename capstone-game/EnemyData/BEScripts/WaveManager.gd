extends Node

# Wave configuration
@export var base_enemies_per_wave: int = 5
@export var enemy_increase_per_wave: int = 2
@export var boss_minion_base: int = 2

# State tracking
var current_wave: int = 1
var total_waves: int = 6
var is_active: bool = false
var is_boss_wave: bool = false
var enemies_spawned: int = 0
var enemies_to_spawn: int = 0
var enemy_spawner

signal wave_starting(wave_number, total_waves, enemy_count)
signal wave_started(wave_number)
signal enemy_spawned_in_wave(enemy, index, total)
signal wave_completed(wave_number)
signal wave_failed()

#
func _ready():
	add_to_group("wave_manager")
	
	enemy_spawner = get_node_or_null("../EnemySpawner")
	if not enemy_spawner:
		push_error("WaveManager: EnemySpawner not found!")
		

# Start a new wave with specified parameters
func start_wave(wave_number: int, round_number: int, is_boss: bool = false):
	current_wave = wave_number
	is_boss_wave = is_boss
	is_active = true
	enemies_spawned = 0
	
	# Notify player of wave change
	_update_player_wave(wave_number)
	
	# Calculate number of enemies to spawn
	if is_boss_wave:
		enemies_to_spawn = calculate_boss_minions(round_number)
	else:
		enemies_to_spawn = calculate_wave_enemies(wave_number, round_number)
	
	emit_signal("wave_starting", current_wave, total_waves, enemies_to_spawn)
	
	# Spawn enemies based on wave type
	if is_boss_wave:
		await spawn_boss_wave(round_number)
	else:
		await spawn_regular_wave(round_number)
	
	emit_signal("wave_started", current_wave)

# Spawn enemies for a regular wave
func spawn_regular_wave(round_number: int):
	print("Wave %d/%d - Spawning %d enemies" % [current_wave, total_waves, enemies_to_spawn])
	
	for i in range(enemies_to_spawn):
		if enemy_spawner and enemy_spawner.has_method("spawn_enemy"):
			var enemy_type = randi() % 4
			
			var enemy = enemy_spawner.spawn_enemy(enemy_type, round_number, current_wave)
			
			if enemy:
				enemies_spawned += 1
				emit_signal("enemy_spawned_in_wave", enemy, enemies_spawned, enemies_to_spawn)
				print("  Spawned enemy %d/%d" % [enemies_spawned, enemies_to_spawn])
		
		await get_tree().create_timer(0.5).timeout

# Spawn boss and minions for boss wave
func spawn_boss_wave(round_number: int):
	print("Boss Wave! - Round %d" % round_number)
	
	var boss_type = get_boss_type_for_round(round_number)
	
	# Spawn the boss first
	if enemy_spawner and enemy_spawner.has_method("spawn_boss"):
		var boss = enemy_spawner.spawn_boss(boss_type, round_number)
		if boss:
			enemies_spawned += 1
			emit_signal("enemy_spawned_in_wave", boss, enemies_spawned, enemies_to_spawn + 1)
			print("  Boss spawned!")
	
	await get_tree().create_timer(1.0).timeout
	
	# Spawn minions after boss
	for i in range(enemies_to_spawn):
		if enemy_spawner and enemy_spawner.has_method("spawn_enemy"):
			var enemy_type = randi() % 4
			var enemy = enemy_spawner.spawn_enemy(enemy_type, round_number, current_wave)
			
			if enemy:
				enemies_spawned += 1
				emit_signal("enemy_spawned_in_wave", enemy, enemies_spawned, enemies_to_spawn + 1)
				print("  Minion %d/%d spawned" % [i + 1, enemies_to_spawn])
		
		await get_tree().create_timer(0.5).timeout

# Calculate number of enemies based on wave and round
func calculate_wave_enemies(wave_number: int, round_number: int) -> int:
	var count = base_enemies_per_wave
	count += (wave_number - 1) * enemy_increase_per_wave
	count += (round_number - 1) * 3
	return count

# Calculate number of minions for boss wave
func calculate_boss_minions(round_number: int) -> int:
	return boss_minion_base + (round_number - 1)

# Determine which boss type to spawn for this round
func get_boss_type_for_round(round_number: int) -> int:
	return (round_number - 1) % 2

# Complete the current wave
func complete_wave():
	if not is_active:
		return
	
	is_active = false
	print("Wave %d completed!" % current_wave)
	
	# Update player's highest wave
	_update_player_wave(current_wave)
	
	emit_signal("wave_completed", current_wave)

# Fail the current wave
func fail_wave():
	if not is_active:
		return
	
	is_active = false
	emit_signal("wave_failed")

func is_wave_active() -> bool:
	return is_active

func is_current_wave_boss() -> bool:
	return is_boss_wave

func get_current_wave() -> int:
	return current_wave

func get_enemies_spawned() -> int:
	return enemies_spawned

func get_total_enemies_to_spawn() -> int:
	return enemies_to_spawn

func get_wave_progress() -> float:
	if enemies_to_spawn == 0:
		return 0.0
	return float(enemies_spawned) / float(enemies_to_spawn)

# Update player's wave tracking
func _update_player_wave(wave: int) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("update_run_wave"):
		player.update_run_wave(wave)
		

# DEBUG: Skip to boss wave with current round
# func skip_to_boss_wave():
# 	print("=== SKIPPING TO BOSS WAVE ===")
	
# 	# Clear all current enemies
# 	if enemy_spawner and enemy_spawner.has_method("clear_all_enemies"):
# 		enemy_spawner.clear_all_enemies()
	
# 	# Stop current wave
# 	is_active = false
	
# 	# Get current round from RoundManager
# 	var round_manager = get_node_or_null("../RoundManager")
# 	if round_manager == null:
# 		round_manager = get_tree().get_first_node_in_group("round_manager")
	
# 	var current_round = 1
# 	if round_manager and round_manager.has_method("get_current_round"):
# 		current_round = round_manager.get_current_round()
	
# 	print("Starting boss wave for Round ", current_round)
	
# 	# Start boss wave (wave 6)
# 	start_wave(6, current_round, true)
