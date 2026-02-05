extends GutTest

var test_scene: EnemyTestScene
var player
var enemy_spawner

func before_each():
	test_scene = load("res://test/testscenes/enemytestscene.tscn").instantiate()
	add_child_autofree(test_scene)
	await wait_frames(10)
	
	player = test_scene.player
	enemy_spawner = test_scene.enemy_spawner
	player.process_mode = Node.PROCESS_MODE_INHERIT

func test_player_can_damage_enemy():
	var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
	await wait_frames(10)
	
	var enemy_initial_health = enemy.current_health if enemy.has_method("get") else 100
	
	#player attacks enemy
	if player.has_method("attack"):
		player.attack(enemy)
	
	await wait_frames(10)
	
	#seeing if daamage was taken
	assert_true(enemy_initial_health > enemy.current_health, 
		"Enemy should take damage from player attack")

func test_enemy_can_damage_player():
	var enemy = await enemy_spawner.spawn_enemy(0, 1, 1)
	await wait_frames(10)
	
	var player_initial_health = player.current_health
	
	#enemy tries to daamage the player
	if enemy.has_method("attack"):
		enemy.attack(player)
	
	await wait_frames(10)
	
	assert_lt(player.current_health, player_initial_health, 
		"Player should take damage from enemy attack")
