extends Node3D

# Enemy and boss scene references
@export var enemy_scenes: Array[PackedScene] = []
@export var boss_scenes: Array[PackedScene] = []

# Spawn positioning settings
@export var spawn_radius_min: float = 20.0
@export var spawn_radius_max: float = 50.0
@export var spawn_height_offset: float = 5.0 # does nothing?
@export var spawn_height_above_player: float = 1.0
@export var spawn_radius: float = 75.0
@export var max_spawn_attempts: int = 30

# References to game objects
var player: Node3D
var room_manager: RoomManager
var terrain_root: TerrainRoot
var active_enemies: Array = []
var is_ready: bool = false

const MAX_TERRAIN_RETRIES = 20

signal enemy_spawned(enemy)
signal all_enemies_defeated()

func _ready():
	print("=== EnemySpawner Initializing ===")
	
	#clean up
	cleanup_leftover_enemies()
	
	# Find player in the scene
	player = get_tree().get_first_node_in_group("player")
	print("Player found: ", player != null)
	if player:
		print("Player is at: ", player.name)
	
	# Find terrain for height calculation
	for _i in range(MAX_TERRAIN_RETRIES):
		room_manager = get_node_or_null("../RoomManager")
		if room_manager:
			break
		await get_tree().create_timer(0.5).timeout
	if not room_manager:
		push_error("EnemySpawner: Unable to find room manager. Exiting...")
		return
		# get actual room
	for _i in range(MAX_TERRAIN_RETRIES):
		terrain_root = room_manager.get_current_room()
		if terrain_root:
			break
		await get_tree().create_timer(0.5).timeout
	if not terrain_root:
		push_error("EnemySpawner: Unable to find terrain root. Exiting...")
		return
	# print("EnemySpawner: TerrainRoot found: ", terrain_root != null)
	# fin terrain
	
	if not player:
		push_error("Player not found! Make sure MageCharacter is in 'player' group!")
	if not terrain_root:
		push_error("TerrainRoot not found at ../TerrainRoot")
	
	# Wait for scene to fully initialize
	await get_tree().create_timer(1.0).timeout
	is_ready = true
	print("EnemySpawner ready!")

# Spawns a regular enemy at a valid position
func spawn_enemy(enemy_type_index: int, round_num: int, wave: int):
	if not is_ready:
		push_warning("EnemySpawner not ready yet, waiting...")
		await get_tree().create_timer(0.5).timeout
	
	# Validate enemy type index
	if enemy_type_index >= enemy_scenes.size():
		push_error("Invalid enemy type index: %d" % enemy_type_index)
		return null
	
	# Find a clear spawn position
	var spawn_position = find_valid_spawn_position()
	if spawn_position == Vector3.ZERO:
		push_warning("Could not find valid spawn position")
		return null
	
	# Create enemy instance
	var enemy = enemy_scenes[enemy_type_index].instantiate()
	
	# enemies were persisting between games played since root didnt get cleaned but current scene does
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = spawn_position
	
	# Scale stats based on round and wave
	if enemy.has_method("scale_stats"):
		enemy.scale_stats(round_num, wave)
	
	# Connect death signal
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)
	
	# Track active enemy
	active_enemies.append(enemy)
	
	emit_signal("enemy_spawned", enemy)
	print("  Spawned enemy at: ", spawn_position)
	return enemy

# Spawns a boss at a valid position
func spawn_boss(boss_type_index: int, round_num: int):
	if not is_ready:
		push_warning("EnemySpawner not ready yet, waiting...")
		await get_tree().create_timer(0.5).timeout
	
	# Validate boss type index
	if boss_type_index >= boss_scenes.size():
		push_error("Invalid boss type index: %d" % boss_type_index)
		return null
	
	# Find a clear spawn position
	var spawn_position = find_valid_spawn_position()
	if spawn_position == Vector3.ZERO:
		push_warning("Could not find valid spawn position")
		return null
	
	# Create boss instance
	var boss = boss_scenes[boss_type_index].instantiate()
	
	# current scene and not root
	get_tree().current_scene.add_child(boss)
	boss.global_position = spawn_position
	
	# Scale stats for boss wave (wave 6)
	if boss.has_method("scale_stats"):
		boss.scale_stats(round_num, 6)
	
	# Connect death signal
	if boss.has_signal("enemy_died"):
		boss.enemy_died.connect(_on_enemy_died)
	
	# Track active boss
	active_enemies.append(boss)
	
	emit_signal("enemy_spawned", boss)
	return boss

# Finds a valid spawn position around the player
func find_valid_spawn_position() -> Vector3:
	# taken from chestspawner
	if player == null:
		print("warning: no player found in 'player' group")
		return Vector3.ZERO
	
	if terrain_root == null or terrain_root.config == null:
		# log a warning, NOT a print!
		push_error("No terrain root found!")
		return Vector3.ZERO
	
	for _attempt in range(max_spawn_attempts):
		# pick random offset from player
		var random_offset = Vector2(
			randf_range(-spawn_radius, spawn_radius),
			randf_range(-spawn_radius, spawn_radius)
		)
		
		# start raycast high above player
		var start_pos = player.global_position + Vector3(random_offset.x, 100, random_offset.y)
		# check that it's within the arena (and not in a tree)
		if not is_inside_room(start_pos, terrain_root) and is_position_clear(start_pos):
			continue
		
		# cast ray down to find ground
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(
			start_pos,
			start_pos + Vector3(0, -200, 0)
		)
		query.collision_mask = 0xFFFFFFFF
		
		var result = space_state.intersect_ray(query)
		
		if result:
			return result.position + Vector3(0, spawn_height_above_player, 0)
		else:
			#  if raycast misses terrain
			# print("raycast missed terrain, using player y position")
			push_warning("raycast missed terrain, using player y position")
			return player.global_position + Vector3(random_offset.x, spawn_height_above_player, random_offset.y)
	# log spawning failed
	push_warning("No valid spawn spot for enemy.")
	return Vector3.ZERO

# Checks if a position is clear using physics raycast
func is_position_clear(spawn_pos: Vector3) -> bool:
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsShapeQueryParameters3D.new()
		
		# Check sphere area for collisions
		var shape = SphereShape3D.new()
		shape.radius = 1.5
		query.shape = shape
		query.transform = Transform3D(Basis(), spawn_pos)
		
		var result = space_state.intersect_shape(query, 1)
		return result.is_empty()

func is_inside_room(pos: Vector3, room: TerrainRoot) -> bool:
	if room == null or room.config == null:
		return false
	
	var cfg = room.config
	var chunk_world = (cfg.chunk_size - 1) * cfg.tile_size
	var grid_chunks = cfg.arena_size * 2
	var room_world_size = chunk_world * grid_chunks
	var room_pos = room.global_position
	var half = room_world_size * 0.5
	
	return (
		pos.x >= room_pos.x - half and
		pos.x <= room_pos.x + half and
		pos.z >= room_pos.z - half and
		pos.z <= room_pos.z + half
	)

# Called when an enemy dies
func _on_enemy_died(enemy, _exp_value: int):
	active_enemies.erase(enemy)
	
	# Check if all enemies are defeated
	if active_enemies.size() == 0:
		emit_signal("all_enemies_defeated")

func get_active_enemy_count() -> int:
	return active_enemies.size()

# Remove all active enemies from the scene
func clear_all_enemies():
	print("Clearing all active enemies...")
	for enemy in active_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	active_enemies.clear()
	print("All enemies cleared!")

# gets rid of enemies after game
func cleanup_leftover_enemies() -> void:
	"""Remove any enemies that persisted from previous scenes"""
	print("Checking for leftover enemies...")
	
	var leftover_enemies = get_tree().get_nodes_in_group("enemies")
	if leftover_enemies.size() > 0:
		print("WARNING: Found %d leftover enemies from previous run, removing..." % leftover_enemies.size())
		for enemy in leftover_enemies:
			if is_instance_valid(enemy):
				enemy.queue_free()
		print("Leftover enemies removed!")
	else:
		print("No leftover enemies found - clean start!")

func set_current_room(new_room: TerrainRoot) -> void:
	# Function to target a new room. useful when advancing to a new room
	if new_room == null:
		push_warning("EnemySpawner: No new room provided to advance")
		return
	
	terrain_root = new_room
	# move spawner to new room
	global_position = new_room.global_position
