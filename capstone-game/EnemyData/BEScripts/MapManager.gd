extends Node3D
class_name MapManager

@export var chunk_size: int = 16
@export var max_height: int = 35
@export var render_distance: int = 4
@export var seed_base: int = 12345

@export var noise_frequencies: Array[float] = [0.01, 0.015, 0.02, 0.012, 0.018]
@export var noise_powers: Array[float] = [2.0, 2.5, 3.0, 2.2, 2.8]

@export var dirt_block_scene: PackedScene

var current_map_seed: int
var current_map_index: int = 0
var loaded_chunks: Dictionary = {}
var noise: FastNoiseLite
var player: Node3D
var current_world: Node3D

signal map_generated(map_index)
signal player_teleported(position)

func _ready():
	player = get_tree().get_first_node_in_group("player")
	
	generate_new_map()

func generate_new_map():
	clear_current_map()
	
	current_map_index += 1
	
	current_map_seed = seed_base + current_map_index * 1000 + randi() % 1000
	
	setup_noise_for_map(current_map_index)
	
	current_world = Node3D.new()
	current_world.name = "Map_%d" % current_map_index
	add_child(current_world)
	
	var spawn_pos = find_spawn_position()
	
	if player:
		player.global_position = spawn_pos
		emit_signal("player_teleported", spawn_pos)
	
	generate_chunks_around_position(spawn_pos)
	
	print("Generated new map" % [current_map_index, current_map_seed])
	emit_signal("map_generated", current_map_index)

func setup_noise_for_map(map_index: int):
	noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.seed = current_map_seed
	
	var freq_index = (map_index - 1) % noise_frequencies.size()
	var power_index = (map_index - 1) % noise_powers.size()
	
	noise.frequency = noise_frequencies[freq_index]
	noise.fractal_octaves = 5
	noise.fractal_lacunarity = 2.5
	
	print("Map noise settings - Frequency: %.3f, Power modifier: %.1f" % [noise.frequency, noise_powers[power_index]])

func find_spawn_position() -> Vector3:
	var best_spawn = Vector3.ZERO
	var best_variance = 999999.0
	
	for attempt in range(20):
		var test_x = randf_range(-10, 10)
		var test_z = randf_range(-10, 10)
		
		var heights = []
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var h = get_terrain_height(test_x + dx, test_z + dz)
				heights.append(h)
		
		var avg_height = 0.0
		for h in heights:
			avg_height += h
		avg_height /= heights.size()
		
		var variance = 0.0
		for h in heights:
			variance += abs(h - avg_height)
		
		if variance < best_variance:
			best_variance = variance
			best_spawn = Vector3(test_x, avg_height + 2.0, test_z)
	
	return best_spawn

func get_terrain_height(world_x: float, world_z: float) -> float:
	var power_index = (current_map_index - 1) % noise_powers.size()
	var power = noise_powers[power_index]
	
	var noise_value = noise.get_noise_2d(world_x, world_z)
	var normalized = (noise_value + 1.0) / 2.0
	var height = pow(normalized, power) * max_height
	
	return height

func generate_chunks_around_position(pos: Vector3):
	var chunk_pos = world_to_chunk_position(pos)
	
	for x in range(-render_distance, render_distance + 1):
		for z in range(-render_distance, render_distance + 1):
			var chunk_coords = Vector2i(chunk_pos.x + x, chunk_pos.y + z)
			
			if not loaded_chunks.has(chunk_coords):
				generate_chunk(chunk_coords.x, chunk_coords.y)

func generate_chunk(chunk_x: int, chunk_z: int):
	var chunk_coords = Vector2i(chunk_x, chunk_z)
	
	var chunk = Node3D.new()
	chunk.name = "Chunk_%d_%d" % [chunk_x, chunk_z]
	current_world.add_child(chunk)
	
	var block_grid = {}
	for x in range(chunk_size):
		for z in range(chunk_size):
			var world_x = chunk_x * chunk_size + x
			var world_z = chunk_z * chunk_size + z
			var height = get_terrain_height(world_x, world_z)
			
			for y in range(int(height) + 1):
				var pos = Vector3i(x, y, z)
				block_grid[pos] = true
	
	for x in range(chunk_size):
		for z in range(chunk_size):
			var world_x = chunk_x * chunk_size + x
			var world_z = chunk_z * chunk_size + z
			var height = get_terrain_height(world_x, world_z)
			
			for y in range(int(height) + 1):
				var pos = Vector3i(x, y, z)
				
				if is_block_visible(block_grid, pos):
					var block = dirt_block_scene.instantiate()
					block.position = Vector3(world_x, y, world_z)
					chunk.add_child(block)
	
	create_chunk_collision(chunk, chunk_x, chunk_z)
	loaded_chunks[chunk_coords] = chunk

func create_chunk_collision(chunk: Node3D, chunk_x: int, chunk_z: int):
	var static_body = StaticBody3D.new()
	chunk.add_child(static_body)
	
	for x in range(chunk_size):
		for z in range(chunk_size):
			var world_x = chunk_x * chunk_size + x
			var world_z = chunk_z * chunk_size + z
			var height = get_terrain_height(world_x, world_z)
			
			var collision_shape = CollisionShape3D.new()
			var box_shape = BoxShape3D.new()
			box_shape.size = Vector3(1, 1, 1)
			collision_shape.shape = box_shape
			collision_shape.position = Vector3(world_x, height, world_z)
			static_body.add_child(collision_shape)

func is_block_visible(grid: Dictionary, pos: Vector3i) -> bool:
	var above = Vector3i(pos.x, pos.y + 1, pos.z)
	if not grid.has(above):
		return true
	
	var side_neighbors = [
		Vector3i(pos.x + 1, pos.y, pos.z),
		Vector3i(pos.x - 1, pos.y, pos.z),
		Vector3i(pos.x, pos.y, pos.z + 1),
		Vector3i(pos.x, pos.y, pos.z - 1)
	]
	
	for neighbor in side_neighbors:
		if not grid.has(neighbor):
			return true
	
	return false

func world_to_chunk_position(pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(pos.x / chunk_size)),
		int(floor(pos.z / chunk_size))
	)

func clear_current_map():
	for coords in loaded_chunks.keys():
		if loaded_chunks[coords]:
			loaded_chunks[coords].queue_free()
	loaded_chunks.clear()
	
	if current_world:
		current_world.queue_free()
		current_world = null

func _process(_delta):
	if player and current_world:
		generate_chunks_around_position(player.global_position)
		unload_distant_chunks(player.global_position)

func unload_distant_chunks(center_pos: Vector3):
	var center_chunk = world_to_chunk_position(center_pos)
	var chunks_to_remove = []
	
	for chunk_coords in loaded_chunks.keys():
		var distance = center_chunk.distance_to(chunk_coords)
		if distance > render_distance + 2:
			chunks_to_remove.append(chunk_coords)
	
	for coords in chunks_to_remove:
		if loaded_chunks[coords]:
			loaded_chunks[coords].queue_free()
		loaded_chunks.erase(coords)

func get_current_map_index() -> int:
	return current_map_index

func get_current_seed() -> int:
	return current_map_seed
