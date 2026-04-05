# spawns potion chests around the player at set intervals with a max limit

extends Node3D

@export var chest_scene: PackedScene
@export var spawn_interval: float = 15.0
@export var max_chests: int = 10
@export var spawn_radius: float = 50.0
@export var spawn_height_above_player: float = 1.0
@export var potion_id: float = 1.0
@export var min_potions_per_chest: int = 1
@export var max_potions_per_chest: int = 4

const MAX_TERRAIN_RETRIES = 20

var active_chests: Array = []
var spawn_timer: Timer
var terrain_root: TerrainRoot
var room_manager: RoomManager
var max_spawn_attempts: int = 20

# sets up the spawn timer and spawns the first chest
func _ready():
	# wait for room manager to spawn
	for _i in range(MAX_TERRAIN_RETRIES):
		room_manager = get_node_or_null("../RoomManager")
		if room_manager:
			break
		await get_tree().create_timer(0.5).timeout
	if not room_manager:
		push_error("ChestSpawner: Unable to find room manager. Exiting...")
		return
		# get actual room
	for _i in range(MAX_TERRAIN_RETRIES):
		terrain_root = room_manager.get_current_room()
		if terrain_root and terrain_root.is_inside_tree():
			if room_manager.has_signal("room_advanced"):
				room_manager.room_advanced.connect(_on_room_advanced)
			break
		await get_tree().create_timer(0.5).timeout
	if not terrain_root:
		push_error("ChestSpawner: Unable to find terrain root. Exiting...")
		return
		
	
	# create timer for regular chest spawning
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	add_child(spawn_timer)
	spawn_timer.start()
	
	spawn_chest()

# called when timer runs out, spawns another chest if under limit
func _on_spawn_timer_timeout():
	if active_chests.size() < max_chests:
		spawn_chest()

# creates and places a new chest near the player
func spawn_chest():
	if chest_scene == null:
		print("error: chest_scene not assigned in chestspawner")
		return
	
	# find where to spawn the chest
	var spawn_pos = get_random_position_near_player()
	# var spawn_pos = get_random_position_in_arena()
	if spawn_pos == Vector3.ZERO:
		# print("warning: could not find valid spawn position, couldnt find player")
		return
	
	# create the chest
	var chest = chest_scene.instantiate()
	
	# set chest to drop random amount of potions
	chest.initialize(potion_id, true, randi_range(min_potions_per_chest, max_potions_per_chest))
	
	# add chest to the world
	var main_node = get_tree().root.get_node_or_null("Main")
	if main_node:
		main_node.add_child(chest)
	else:
		get_tree().root.add_child(chest)
	
	chest.global_position = spawn_pos
	
	# keep track of active chests
	active_chests.append(chest)
	
	# listen for when chest gets destroyed
	chest.tree_exited.connect(_on_chest_removed.bind(chest))
	
	print("spawned chest at: ", spawn_pos, " (total: ", active_chests.size(), ")")

# finds a random ground position near the player using raycast
func get_random_position_near_player() -> Vector3:
	var player = get_tree().get_first_node_in_group("player")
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
		# check that it's within the arena
		if not is_inside_room(start_pos, terrain_root):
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
	push_warning("No valid spawn spot for chest.")
	return Vector3.ZERO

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

# removes chest from when it gets opened or destroyed
func _on_chest_removed(chest):
	active_chests.erase(chest)
	print("chest removed. remaining: ", active_chests.size())

func _on_room_advanced(new_room: Node3D, _old_room:Node3D) -> void:
	terrain_root = new_room as TerrainRoot
	global_position = terrain_root.global_position

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_wall"):
		spawn_chest()
