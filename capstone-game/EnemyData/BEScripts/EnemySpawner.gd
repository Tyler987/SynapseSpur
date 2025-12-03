extends Node3D
@export var enemy_scenes: Array[PackedScene] = []
@export var boss_scenes: Array[PackedScene] = []
@export var spawn_radius_min: float = 20.0
@export var spawn_radius_max: float = 50.0
@export var spawn_height_offset: float = 5.0
@export var max_spawn_attempts: int = 30

var player: Node3D
var map_manager: MapManager
var active_enemies: Array = []
var is_ready: bool = false

signal enemy_spawned(enemy)
signal all_enemies_defeated()

func _ready():
	print("=== EnemySpawner Initializing ===")
	
	player = get_tree().get_first_node_in_group("player")
	print("Player found: ", player != null)
	if player:
		print("Player is at: ", player.name)
	
	map_manager = get_node_or_null("../MapManager")
	print("MapManager found: ", map_manager != null)
	
	if not player:
		push_error("Player not found! Make sure MageCharacter is in 'player' group!")
	if not map_manager:
		push_error("MapManager not found at ../MapManager")
	
	await get_tree().create_timer(1.0).timeout
	is_ready = true
	print("EnemySpawner ready!")

func spawn_enemy(enemy_type_index: int, round_num: int, wave: int):
	if not is_ready:
		push_warning("EnemySpawner not ready yet, waiting...")
		await get_tree().create_timer(0.5).timeout
	
	if enemy_type_index >= enemy_scenes.size():
		push_error("Invalid enemy type index: %d" % enemy_type_index)
		return null
	
	var spawn_position = find_valid_spawn_position()
	if spawn_position == Vector3.ZERO:
		push_warning("Could not find valid spawn position")
		return null
	
	var enemy = enemy_scenes[enemy_type_index].instantiate()
	
	# ADD TO TREE FIRST!
	get_tree().root.add_child(enemy)
	
	# NOW set position (after it's in the tree)
	enemy.global_position = spawn_position
	
	if enemy.has_method("scale_stats"):
		enemy.scale_stats(round_num, wave)
	
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)
	
	active_enemies.append(enemy)
	
	emit_signal("enemy_spawned", enemy)
	print("  Spawned enemy at: ", spawn_position)
	return enemy

func spawn_boss(boss_type_index: int, round_num: int):
	if not is_ready:
		push_warning("EnemySpawner not ready yet, waiting...")
		await get_tree().create_timer(0.5).timeout
	
	if boss_type_index >= boss_scenes.size():
		push_error("Invalid boss type index: %d" % boss_type_index)
		return null
	
	var spawn_position = find_valid_spawn_position()
	if spawn_position == Vector3.ZERO:
		push_warning("Could not find valid spawn position")
		return null
	
	var boss = boss_scenes[boss_type_index].instantiate()
	
	# ADD TO TREE FIRST!
	get_tree().root.add_child(boss)
	
	# NOW set position (after it's in the tree)
	boss.global_position = spawn_position
	
	if boss.has_method("scale_stats"):
		boss.scale_stats(round_num, 6)
	
	if boss.has_signal("enemy_died"):
		boss.enemy_died.connect(_on_enemy_died)
	
	active_enemies.append(boss)
	
	emit_signal("enemy_spawned", boss)
	return boss

func find_valid_spawn_position() -> Vector3:
	if not player or not map_manager:
		print("ERROR: Missing player or map_manager")
		return Vector3.ZERO
	
	for attempt in range(max_spawn_attempts):
		var angle = randf() * TAU
		var distance = randf_range(spawn_radius_min, spawn_radius_max)
		
		var offset = Vector3(
			cos(angle) * distance,
			0,
			sin(angle) * distance
		)
		
		var spawn_pos = player.global_position + offset
		var terrain_height = map_manager.get_terrain_height(spawn_pos.x, spawn_pos.z)
		spawn_pos.y = terrain_height + spawn_height_offset
		
		if is_position_clear(spawn_pos):
			return spawn_pos
	
	return Vector3.ZERO

func is_position_clear(spawn_pos: Vector3) -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsShapeQueryParameters3D.new()
	
	var shape = SphereShape3D.new()
	shape.radius = 1.5
	query.shape = shape
	query.transform = Transform3D(Basis(), spawn_pos)
	
	var result = space_state.intersect_shape(query, 1)
	return result.is_empty()

func _on_enemy_died(enemy, _exp_value: int):
	active_enemies.erase(enemy)
	
	if active_enemies.size() == 0:
		emit_signal("all_enemies_defeated")

func get_active_enemy_count() -> int:
	return active_enemies.size()

func clear_all_enemies():
	for enemy in active_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	active_enemies.clear()
