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
				
				# # now put in a tunnel
				# var t: Tunnel = tunnel_scene.instantiate() as Tunnel
				# t.tile_size = config.tile_size
				# # beta level info, maybe will be fixed more
				# t.width_tiles = config.chunk_size
				# t.depth_tiles = config.chunk_size
				# t.height = config.wall_scale
				# t.thickness = 0.5 * config.height_scale
				
				# var chunk_world = (config.chunk_size - 1) * config.tile_size
				# var mid = chunk_world * 0.5
				# var local_pos = Vector3.ZERO
				# var rot_y = 0.0
				# var y_off = 0.5 * config.height_scale # height offset
				
				# match edge_key:
				# 	"north":
				# 		local_pos = Vector3(mid, 0, chunk_world)
				# 		rot_y = 0.0
				# 	"south":
				# 		local_pos = Vector3(mid, 0, 0)
				# 		rot_y = 0.0
				# 	"east":
				# 		local_pos = Vector3(0, 0, mid)
				# 		rot_y = PI / 2.0
				# 	"west":
				# 		local_pos = Vector3(chunk_world, 0, mid)
				# 		rot_y = PI / 2.0
				
				# t.position = chunk.position + local_pos + Vector3(0, y_off, 0)
				# t.rotation.y = rot_y
				# add_child(t)
		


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
			
