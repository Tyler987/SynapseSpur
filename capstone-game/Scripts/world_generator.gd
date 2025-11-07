extends Node3D

@export var dirt_block_scene: PackedScene
@export var chunk_size: int = 16
@export var max_height: int = 35
@export var base_height: int = 3
@export var terrain_type: String = "mountains"
@export var seed_value: int = 0
@export var render_distance: int = 3
@export var max_chunks_per_frame: int = 1

var noise: FastNoiseLite
var loaded_chunks: Dictionary = {}
var player: Node3D
var chunks_to_generate: Array = []

func _ready():
	noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.seed = seed_value if seed_value != 0 else randi()
	
	match terrain_type:
		"flat":
			noise.frequency = 0.02
			max_height = 5
		"hills":
			noise.frequency = 0.03
			max_height = 15
		"mountains":
			noise.frequency = 0.015
			max_height = 35
		"extreme":
			noise.frequency = 0.01
			max_height = 50
	
	noise.fractal_octaves = 5
	noise.fractal_lacunarity = 2.5
	noise.fractal_gain = 0.5
	
	player = get_node_or_null("../MageCharacter")
	
	var spawn_chunk = world_to_chunk_position(Vector3.ZERO)
	for x in range(-1, 2):
		for z in range(-1, 2):
			generate_chunk(spawn_chunk.x + x, spawn_chunk.y + z)
	
	generate_chunks_around_position(Vector3.ZERO)

func _process(_delta):
	if player:
		generate_chunks_around_position(player.global_position)
		unload_distant_chunks(player.global_position)
		
		var chunks_generated = 0
		while chunks_to_generate.size() > 0 and chunks_generated < max_chunks_per_frame:
			var chunk_coords = chunks_to_generate.pop_front()
			generate_chunk(chunk_coords.x, chunk_coords.y)
			chunks_generated += 1

func get_spawn_position(x: float, z: float) -> Vector3:
	var height = get_terrain_height(x, z)
	return Vector3(x, height + 2.5, z)

func generate_chunks_around_position(pos: Vector3):
	var chunk_pos = world_to_chunk_position(pos)
	
	for x in range(-render_distance, render_distance + 1):
		for z in range(-render_distance, render_distance + 1):
			var chunk_coords = Vector2i(chunk_pos.x + x, chunk_pos.y + z)
			if not loaded_chunks.has(chunk_coords) and not chunks_to_generate.has(chunk_coords):
				chunks_to_generate.append(chunk_coords)

func get_terrain_height(world_x: float, world_z: float) -> int:
	var noise_value = noise.get_noise_2d(world_x, world_z)
	noise_value = (noise_value + 1.0) / 2.0
	noise_value = pow(noise_value, 3.0)
	var height = base_height + int(noise_value * max_height)
	return height

func generate_chunk(chunk_x: int, chunk_z: int):
	var chunk_coords = Vector2i(chunk_x, chunk_z)
	
	if loaded_chunks.has(chunk_coords):
		return
	
	var chunk = Node3D.new()
	chunk.name = "Chunk_%d_%d" % [chunk_x, chunk_z]
	add_child(chunk)
	
	var block_grid = {}
	
	for x in range(chunk_size):
		for z in range(chunk_size):
			var world_x = chunk_x * chunk_size + x
			var world_z = chunk_z * chunk_size + z
			var height = get_terrain_height(world_x, world_z)
			
			for y in range(height + 1):
				block_grid[Vector3i(x, y, z)] = true
	
	for x in range(chunk_size):
		for z in range(chunk_size):
			var world_x = chunk_x * chunk_size + x
			var world_z = chunk_z * chunk_size + z
			var height = get_terrain_height(world_x, world_z)
			for y in range(height + 1):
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

func unload_distant_chunks(center_pos: Vector3):
	var center_chunk = world_to_chunk_position(center_pos)
	var chunks_to_remove = []
	
	for chunk_coords in loaded_chunks.keys():
		var distance = center_chunk.distance_to(chunk_coords)
		if distance > render_distance + 1:
			chunks_to_remove.append(chunk_coords)
	
	for coords in chunks_to_remove:
		loaded_chunks[coords].queue_free()
		loaded_chunks.erase(coords)
