extends Node

@export var base_enemies_per_wave: int = 5
@export var enemy_increase_per_wave: int = 2
@export var boss_minion_base: int = 2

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

func _ready():
	enemy_spawner = get_node_or_null("../EnemySpawner")
	if not enemy_spawner:
		push_error("WaveManager: EnemySpawner not found!")

func start_wave(wave_number: int, round_number: int, is_boss: bool = false):
	current_wave = wave_number
	is_boss_wave = is_boss
	is_active = true
	enemies_spawned = 0
	
	if is_boss_wave:
		enemies_to_spawn = calculate_boss_minions(round_number)
	else:
		enemies_to_spawn = calculate_wave_enemies(wave_number, round_number)
	
	emit_signal("wave_starting", current_wave, total_waves, enemies_to_spawn)
	
	if is_boss_wave:
		await spawn_boss_wave(round_number)
	else:
		await spawn_regular_wave(round_number)
	
	emit_signal("wave_started", current_wave)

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

func spawn_boss_wave(round_number: int):
	print("Boss Wave! - Round %d" % round_number)
	
	var boss_type = get_boss_type_for_round(round_number)
	
	if enemy_spawner and enemy_spawner.has_method("spawn_boss"):
		var boss = enemy_spawner.spawn_boss(boss_type, round_number)
		if boss:
			enemies_spawned += 1
			emit_signal("enemy_spawned_in_wave", boss, enemies_spawned, enemies_to_spawn + 1)
			print("  Boss spawned!")
	
	await get_tree().create_timer(1.0).timeout
	
	for i in range(enemies_to_spawn):
		if enemy_spawner and enemy_spawner.has_method("spawn_enemy"):
			var enemy_type = randi() % 4
			var enemy = enemy_spawner.spawn_enemy(enemy_type, round_number, current_wave)
			
			if enemy:
				enemies_spawned += 1
				emit_signal("enemy_spawned_in_wave", enemy, enemies_spawned, enemies_to_spawn + 1)
				print("  Minion %d/%d spawned" % [i + 1, enemies_to_spawn])
		
		await get_tree().create_timer(0.5).timeout

func calculate_wave_enemies(wave_number: int, round_number: int) -> int:
	var count = base_enemies_per_wave
	count += (wave_number - 1) * enemy_increase_per_wave
	count += (round_number - 1) * 3
	return count

func calculate_boss_minions(round_number: int) -> int:
	return boss_minion_base + (round_number - 1)

func get_boss_type_for_round(round_number: int) -> int:
	return (round_number - 1) % 2

func complete_wave():
	if not is_active:
		return
	
	is_active = false
	print("Wave %d completed!" % current_wave)
	emit_signal("wave_completed", current_wave)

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
