extends GutTest

var test_scene: EnemyTestScene
var enemy_spawner
var player

func before_each():
	test_scene = load("res://test/testscenes/enemytestscene.tscn").instantiate()
	add_child_autofree(test_scene)
	
	await get_tree().create_timer(1.0).timeout
	
	enemy_spawner = test_scene.enemy_spawner
	player = test_scene.player
	
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = Vector3(0, 5, 0)

func test_enemy_spawner_exists():
	assert_not_null(enemy_spawner, "EnemySpawner should exist")
	assert_true(enemy_spawner.has_method("spawn_enemy"), 
		"EnemySpawner should have spawn_enemy method")

func test_can_spawn_single_enemy():
	var initial_count = enemy_spawner.get_active_enemy_count()
	
	var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
	
	await wait_seconds(0.5)
	
	assert_not_null(enemy, "Enemy should be spawned")
	assert_eq(enemy_spawner.get_active_enemy_count(), initial_count + 1, 
		"Active enemy count should increase by 1")

func test_spawned_enemy_has_correct_group():
	var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
	
	await wait_seconds(0.5)
	
	assert_true(enemy.is_in_group("enemies"), 
		"Spawned enemy should be in 'enemies' group")

func test_enemy_spawns_near_player():
	var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
	
	await wait_seconds(0.5)
	
	var distance = player.global_position.distance_to(enemy.global_position)
	
	assert_between(distance, enemy_spawner.spawn_radius_min, 
		enemy_spawner.spawn_radius_max, 
		"Enemy should spawn within configured radius")

func test_multiple_enemies_can_spawn():
	var spawn_count = 3
	var spawned_enemies = []
	
	for i in range(spawn_count):
		var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
		spawned_enemies.append(enemy)
		await wait_seconds(0.2)
	
	assert_eq(enemy_spawner.get_active_enemy_count(), spawn_count, 
		"Should track all spawned enemies")

func test_enemy_death_removes_from_active_list():
	var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
	await wait_seconds(0.5)
	
	var count_before = enemy_spawner.get_active_enemy_count()
	
	if enemy.has_method("die"):
		enemy.die()
	
	await wait_seconds(2.5)
	
	var count_after = enemy_spawner.get_active_enemy_count()
	assert_lt(count_after, count_before, 
		"Active enemy count should decrease after enemy dies")

func test_boss_can_spawn():
	if enemy_spawner.boss_scenes.is_empty():
		pending("Boss scenes not configured in EnemySpawner")
		return
	
	var boss = await enemy_spawner.spawn_boss(0, 1)
	
	await wait_seconds(0.5)
	
	assert_not_null(boss, "Boss should spawn successfully")
	assert_true(boss.is_in_group("enemies"), 
		"Boss should be in enemies group")

func test_clear_all_enemies():
	for i in range(3):
		await enemy_spawner.spawn_enemy(0, 1, 1)
		await wait_seconds(0.2)
	
	assert_gt(enemy_spawner.get_active_enemy_count(), 0, 
		"Should have active enemies before clear")
	
	enemy_spawner.clear_all_enemies()
	
	await wait_seconds(0.5)
	
	assert_eq(enemy_spawner.get_active_enemy_count(), 0, 
		"All enemies should be cleared")
