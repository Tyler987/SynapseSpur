# aidan hadley
# main interface for interacting with terrain code
extends Node3D
class_name TerrainRoot

@export var config: TerrainConfig
@export var generator_scene: PackedScene
@export var chunk_scene: PackedScene
@export var next_dir: String
@export var tunnel_scene: PackedScene = preload("res://Terrain/Tunnel.tscn")
@export var tunnel_showing: bool = false

var carved_dirs = {}
var tunnels: Dictionary = {}

var generator: TerrainGenerator

func _ready() -> void:
	if not config:
		# not found!
		config = TerrainConfig.new()
	# Make truly random terrain generation
	config.noise_seed = randi()
	generator = TerrainGenerator.new()
	# temporary
	#next_dir = "east"
	add_child(generator)

	#var chunk = create_chunk_at(0,0)
	create_grid(config.arena_size)
	#debug_chunk_visual(chunk)

func get_terrain_height(world_x: float, world_z: float) -> float:
	## Samples height at a world posision by regenrating the chunk's heightmap. Returns the height.
	# Convert world position to chunk coordinates
	var local = to_local(Vector3(world_x, 0, world_z))
	var local_x = local.x
	var local_z = local.z
	var chunk_world_size = (config.chunk_size - 1) * config.tile_size
	var chunk_x = int(floor(local_x / chunk_world_size))
	var chunk_z = int(floor(local_z / chunk_world_size))

	# Find the chunk
	var chunk_name = "chunk_%d_%d" % [chunk_x, chunk_z]
	var chunk = get_node_or_null(chunk_name)

	if not chunk:
		# Chunk doesn't exist, return default height
		return 5.0

	# Get local position within chunk
	#var local_x = local_x - (chunk_x * chunk_world_size)
	#var local_z = local_z - (chunk_z * chunk_world_size)

	# Convert to grid coordinates
	var grid_x = local_x / config.tile_size
	var grid_z = local_z / config.tile_size

	# Generate heightmap for this chunk to sample from
	var hmd = generator.generate_heightmap(chunk_x, chunk_z, config)
	var hm = hmd["terrain"]
	var size = config.chunk_size

	# Clamp to valid range
	var gx = int(clamp(grid_x, 0, size - 1))
	var gz = int(clamp(grid_z, 0, size - 1))

	# Return height from heightmap
	return hm[gx + gz * size]

func create_chunk_at(cx: int, cz: int, edge: Array = []) -> Node:
	## Generates and builds a chunk at the given local coordinates. Returns the Node it makes.
	# generate heightmap
	var hm = generator.generate_heightmap(cx, cz, config, edge)
	var chunk: Node3D
	if chunk_scene:
		chunk = chunk_scene.instantiate()
	else:
		chunk = Chunk.new()
	add_child(chunk)
	chunk.set_name("chunk_%d_%d" % [cx, cz])
	# set config on chunk (so it can compute world pos)
	if "cfg" in chunk:
		chunk.cfg = config
	# position chunk
	if "set_chunk_coords" in chunk:
		chunk.set_chunk_coords(cx, cz)
	# build visuals
	if "build_from_heightmap" in chunk:
		chunk.build_from_heightmap(hm, config)
	return chunk

# create a grid of chunks centered at (0,0)
func create_grid(radius_in_chunks: int = 1):
	# Creates a square grid of chunks centered around (local) (0,0).
	for cz in range(-radius_in_chunks, radius_in_chunks):
		for cx in range(-radius_in_chunks, radius_in_chunks):
			#print("DEBUG: Creating grid at (", cz, ", ", cx, ")")
			var edge: Array = []
			if cz == radius_in_chunks - 1: # top of map
				edge.append('n')
			if cz == -radius_in_chunks: # bottom of map
				edge.append('s')
			if cx == radius_in_chunks - 1: # right of map
				edge.append('w')
			if cx == -radius_in_chunks: # left of map
				edge.append('e')
			create_chunk_at(cx, cz, edge)

func carve_tunnel(dir: String, uncarve: bool = false) -> void:
	## Removes the wall for a direction. Creates a tunnel to place in the hole.
	carved_dirs[dir] = not uncarve # log which is carved or not for uncarving
	var edge_key := _edge_key_for_dir(dir)
	if edge_key == "":
		return
	var radius := config.arena_size
	for child in get_children():
		if child is Chunk:
			var chunk := child as Chunk
			if _is_chunk_on_edge(chunk, edge_key, radius):
				_remove_wall_from_chunk(chunk, edge_key, not uncarve)
				_sync_tunnel_for_chunk(dir, chunk, edge_key, not uncarve)



func _edge_key_for_dir(dir: String) -> String:
	## Matches current create_grid edge labels.
	match dir:
		"north":
			return "south"
		"south":
			return "north"
		"east":
			return "west"
		"west":
			return "east"
		_:
			return ""

func _is_chunk_on_edge(chunk: Chunk, edge_key: String, radius: int) -> bool:
	## Checks if the chunk is an edge chunk. Returns true if it is.
	match edge_key:
		"north":
			return chunk.chunk_z == radius - 1 and chunk.chunk_x == 0
		"south":
			return chunk.chunk_z == -radius and chunk.chunk_x == 0
		"west":
			return chunk.chunk_x == radius - 1 and chunk.chunk_z == 0
		"east":
			return chunk.chunk_x == -radius and chunk.chunk_z == 0
		_:
			return false

func _remove_wall_from_chunk(chunk: Chunk, edge_key: String, tunnel: bool = true) -> void:
	## Finds the children of the chunk, and removes the ones that are labeled with "_wall" (visual and collission)
	var off = ""
	var on = ""
	if tunnel:
		off = "main_"
		on = "carved_"
	else:
		off = "carved_"
		on = "main_"

	var offtarget1 = off + edge_key + "_wall"
	var offtarget2 = off + edge_key + "_wall_col"
	for c in chunk.get_children():
		if c.name == offtarget1:
			(c as Node3D).visible = false
		if c.name == offtarget2:
			(c.get_child(0) as CollisionShape3D).disabled = true
	# now, enable visual + collision for the carved ones
	var ontarget1 = on + edge_key + "_wall"
	var ontarget2 = on + edge_key + "_wall_col"
	for c in chunk.get_children():
		if c.name == ontarget1:
			(c as Node3D).visible = true
		if c.name == ontarget2:
			(c.get_child(0) as CollisionShape3D).disabled = false

func _sync_tunnel_for_chunk(dir: String, chunk: Chunk, edge_key: String, active: bool) -> void:
	## Creates or reuses a tunnel node for the center opening and feeds it the wall boundary profiles.
	# ChatGPT Codex 5.4: tunnel walls now come from the chunk's carved opening boundaries
	# instead of the full outer edge profile that produced folded slabs before.
	var tunnel := tunnels.get(dir, null) as Tunnel
	if tunnel == null:
		if tunnel_scene == null:
			return
		tunnel = tunnel_scene.instantiate() as Tunnel
		if tunnel == null:
			return
		tunnel.name = "%s_tunnel" % dir
		tunnels[dir] = tunnel
		add_child(tunnel)

	if not active:
		tunnel.set_tunnel_enabled(false)
		return

	var profiles := _build_opening_boundary_profiles(chunk, edge_key)
	if profiles.is_empty():
		tunnel.set_tunnel_enabled(false)
		return

	tunnel.position = chunk.position
	tunnel.tile_size = config.tile_size
	tunnel.thickness = 0.5 * config.height_scale
	tunnel.set_boundary_profiles(
		profiles["left_lower"],
		profiles["left_upper"],
		profiles["right_lower"],
		profiles["right_upper"]
	)
	tunnel.set_tunnel_enabled(true)

func _build_opening_boundary_profiles(chunk: Chunk, edge_key: String) -> Dictionary:
	## Samples only the two side boundaries of the carved opening on the center edge chunk.
	var hm: Dictionary = chunk.heightmap_data
	if hm.is_empty() or not hm.has("terrain") or not hm.has("zeroed"):
		return {}

	var terrain: PackedFloat32Array = hm["terrain"]
	var zeroed: PackedFloat32Array = hm["zeroed"]
	var size := int(config.chunk_size)
	var max_idx := size - 1
	var wall_range := _wall_sample_range_from_heightmap(hm, edge_key, size)
	if wall_range.size() != 2:
		return {}

	var start_idx: int = wall_range[0]
	var end_idx: int = wall_range[1]
	var left_lower := PackedVector3Array()
	var left_upper := PackedVector3Array()
	var right_lower := PackedVector3Array()
	var right_upper := PackedVector3Array()

	match edge_key:
		"north", "south":
			for z in range(start_idx, end_idx + 1):
				var left_i := z * size
				var right_i := max_idx + z * size
				var left_pos := Vector3(0.0, 0.0, z * config.tile_size)
				var right_pos := Vector3(max_idx * config.tile_size, 0.0, z * config.tile_size)
				left_lower.append(left_pos + Vector3(0, zeroed[left_i], 0))
				left_upper.append(left_pos + Vector3(0, terrain[left_i], 0))
				right_lower.append(right_pos + Vector3(0, zeroed[right_i], 0))
				right_upper.append(right_pos + Vector3(0, terrain[right_i], 0))
		"east", "west":
			for x in range(start_idx, end_idx + 1):
				var low_i := x
				var high_i := x + max_idx * size
				var low_pos := Vector3(x * config.tile_size, 0.0, 0.0)
				var high_pos := Vector3(x * config.tile_size, 0.0, max_idx * config.tile_size)
				left_lower.append(low_pos + Vector3(0, zeroed[low_i], 0))
				left_upper.append(low_pos + Vector3(0, terrain[low_i], 0))
				right_lower.append(high_pos + Vector3(0, zeroed[high_i], 0))
				right_upper.append(high_pos + Vector3(0, terrain[high_i], 0))
		_:
			return {}

	return {
		"left_lower": left_lower,
		"left_upper": left_upper,
		"right_lower": right_lower,
		"right_upper": right_upper,
	}

func _wall_sample_range_from_heightmap(hm: Dictionary, edge_key: String, size: int) -> Array[int]:
	## Returns the sampled vertex range for the tunnel side walls based on actual wall membership.
	## ChatGPT Codex 5.4: Builder includes any cell touching a wall vertex, so the tunnel seam
	## must extend one vertex farther toward the room interior than the raw wall-vertex band.
	if not hm.has(edge_key):
		return []

	var max_idx := size - 1
	var edge_cells: Dictionary = hm[edge_key]
	if edge_cells.is_empty():
		return []

	var min_coord := max_idx
	var max_coord := 0
	for idx in edge_cells.keys():
		var coord: int
		match edge_key:
			"north", "south":
				coord = int(idx) / size
			"east", "west":
				coord = int(idx) % size
			_:
				return []
		min_coord = min(min_coord, coord)
		max_coord = max(max_coord, coord)

	match edge_key:
		"north", "west":
			return [clamp(min_coord - 1, 0, max_idx), max_coord]
		"south", "east":
			return [min_coord, clamp(max_coord + 1, 0, max_idx)]
		_:
			return []

# DEBUG helper: inspect the chunk node & created visual
func debug_chunk_visual(chunk_node: Node) -> void:
	## Debug function to print information about chunk children and mesh bounds.
	# print children and types
	print("--- debug_chunk_visual ---")
	print("chunk:", chunk_node.name, "class:", chunk_node.get_class())
	for c in chunk_node.get_children():
		print(" child:", c.name, "type:", c.get_class())
		if c is Node3D:
			var nd := c as Node3D
			print("  local transform origin:", nd.transform.origin)
			print("  global origin:", nd.global_transform.origin)
		# MeshInstance3D specifics
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh:
				print("   Mesh surface count:", mi.mesh.get_surface_count())
				var aabb := mi.mesh.get_aabb()
				print("   Mesh AABB (local): pos:", aabb.position, "size:", aabb.size)
		# MultiMeshInstance3D specifics
		if c is MultiMeshInstance3D:
			var mmi := c as MultiMeshInstance3D
			print("   MultiMesh instance count:", mmi.multimesh.instance_count)
			# sample instance 0 transform if exists
			if mmi.multimesh.instance_count > 0:
				var t = mmi.multimesh.get_instance_transform(0)
				print("   first instance transform origin (local):", t.origin)
				print("   first instance global origin:", chunk_node.global_transform.xform(t.origin))
		# StaticBody3D / Collision
		if c is StaticBody3D:
			print("   StaticBody3D with", c.get_child_count(), "children")
	# place a bright test cube at the chunk's world origin so you can see something for sure
	var marker = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(1.5, 1.5, 1.5)
	marker.mesh = bm
	var mmat = StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.25, 0.25)
	marker.material_override = mmat
	# position marker at chunk global origin
	marker.transform = Transform3D(Basis(), chunk_node.global_transform.origin)
	get_tree().root.add_child(marker) # put in root so it's not removed with chunk
	print("placed visibility marker at", chunk_node.global_transform.origin)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_wall"):
		if tunnel_showing:
			carve_tunnel("north", true)
			tunnel_showing = false
		else:
			carve_tunnel("north", false)
			tunnel_showing = true
