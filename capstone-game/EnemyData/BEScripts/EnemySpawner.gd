extends Node3D

@export var enemy_scenes: Array[PackedScene] = []  #4 different enemy types
@export var boss_scenes: Array[PackedScene] = []   #2 different boss types

@export var spawn_radius_min: float = 20.0
@export var spawn_radius_max: float = 50.0
@export var spawn_height_offset: float = 5.0
@export var max_spawn_attempts: int = 30

var player: Node3D
var world_generator: Node3D
var active_enemies: Array = []

signal enemy_spawned(enemy)
signal all_enemies_defeated()

func _ready():
	player = get_tree().get_first_node_in_group("player")
	world_generator = get_node_or_null("../WorldGenerator")

func spawn_enemy(enemy_type_index: int, round_num: int, wave: int):
	if enemy_type_index >= enemy_scenes.size():
		push_error("Invalid enemy type index: %d" % enemy_type_index)
		return null
	
	var spawn_position = find_valid_spawn_position()
	if spawn_position == Vector3.ZERO:
		push_warning("Could not find valid spawn position")
		return null
	
	var enemy = enemy_scenes[enemy_type_index].instantiate()
	enemy.global_position = spawn_position
	
	if enemy.has_method("scale_stats"):
		enemy.scale_stats(round_num, wave)
	
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)
	
	get_parent().add_child(enemy)
	active_enemies.append(enemy)
	
	emit_signal("enemy_spawned", enemy)
	return enemy

func spawn_boss(boss_type_index: int, round_num: int):
	if boss_type_index >= boss_scenes.size():
		push_error("Invalid boss type index: %d" % boss_type_index)
		return null
	
	var spawn_position = find_valid_spawn_position()
	if spawn_position == Vector3.ZERO:
		push_warning("Could not find valid spawn position")
		return null
	
	var boss = boss_scenes[boss_type_index].instantiate()
	boss.global_position = spawn_position
	
	if boss.has_method("scale_stats"):
		boss.scale_stats(round_num, 6)
	
	if boss.has_signal("enemy_died"):
		boss.enemy_died.connect(_on_enemy_died)
	
	get_parent().add_child(boss)
	active_enemies.append(boss)
	
	emit_signal("enemy_spawned", boss)
	return boss

func find_valid_spawn_position() -> Vector3:
	if not player:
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
		
		var terrain_height = get_terrain_height_at_position(spawn_pos.x, spawn_pos.z)
		
		if terrain_height > -1000:
			spawn_pos.y = terrain_height + spawn_height_offset
			
			if is_position_clear(spawn_pos):
				return spawn_pos
	
	return Vector3.ZERO

func get_terrain_height_at_position(x: float, z: float) -> float:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		Vector3(x, 100, z),
		Vector3(x, -100, z)
	)
	
	var result = space_state.intersect_ray(query)
	if result:
		return result.position.y
	
	return -1000.0

func is_position_clear(spawn_pos: Vector3) -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsShapeQueryParameters3D.new()
	
	var shape = SphereShape3D.new()
	shape.radius = 1.0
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
