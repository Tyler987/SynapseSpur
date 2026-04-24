# aidan hadley
# note: current iteration uses code snippets from chatGPT 5 EDU
extends Node3D
class_name Chunk

@export var chunk_x: int = 0
@export var chunk_z: int = 0

var cfg: Resource
var builder: Builder
var heightmap_data: Dictionary = {}

func _ready():
	builder = Builder.new()

# build the chunk from a heightmap (blocking; small enough for prototype)
func build_from_heightmap(hm: Dictionary, config: TerrainConfig) -> void:
	## Builds this chunk from a heightmap dictionary, attaching visual meshes and collision nodes per section.
	## Also names the wall nodes that are seperate for easy deletion
	# ChatGPT Codex 5.4: keep the source heightmaps on the chunk so tunnel geometry can
	# sample the prebuilt carved/non-carved boundary profiles without regenerating terrain.
	heightmap_data = hm
	var heightmap: PackedFloat32Array = hm["terrain"]
	cfg = config
	# clear previous children
	for c in get_children():
		c.queue_free()

	var terrains = builder.build_from_heightmap(hm, cfg)
	var carved = builder.build_from_heightmap(hm, cfg, "zeroed", true)
	#var out = terrains["terrain"]

	_namer(terrains, "main_")
	_namer(carved, "carved_", false)

	# for namer in terrains.keys():
	# 	#if namer == "terrain":
	# 		#continue
	# 	var out = terrains[namer]
	# 	if out.has("visual") and out.visual:
	# 		# ensure it's a Node3D (not a Mesh resource)
	# 		if out.visual is Node3D:
	# 			var visual_node := out.visual as Node3D
	# 			# if namer != "terrain":
	# 			if namer in ["north", "south", "east", "west"]:
	# 				visual_node.name = namer+"_wall"
	# 			add_child(visual_node)
	# 			# reset local transform / position reliably
	# 			visual_node.transform = Transform3D(Basis(), Vector3.ZERO)
	# 		else:
	# 			push_warning("Builder returned a visual that is not a Node3D: %s" % [str(out.visual)])
	# 	_get_wall_root(namer)

	# 	if out.has("collision_body") and out.collision_body:
	# 		var col := out.collision_body as Node3D
	# 		# if namer != "terrain":
	# 		if namer in ["north", "south", "east", "west"]:
	# 			col.name = namer+"_wall_col"
	# 		add_child(col)

	# add obstacles
	if hm.has("obstacle"):
		var size: int = int(cfg.chunk_size)
		var tile: int = int(cfg.tile_size)
		for idx in hm["obstacle"].keys():
			if idx != 0 and not hm["walls"].has(idx):
				var inst = hm["obstacle"][idx].instantiate()
				# decode sizes
				var x: int = idx % size
				var z: int = idx / size
				var y := float(hm["terrain"][idx])
				if inst is Node3D or StaticBody3D:
					var node := inst as Node3D
					node.position = Vector3(x * tile, y, z * tile)
					if hm["avoid"][idx]:
						node.add_to_group("obstacle")
					add_child(inst)

func _get_wall_root(namer: String) -> Node3D:
	## Gets the root node for the wall in a chunk and returns it
	# This section written by ChatGPT Codex 5.3
	var root = get_tree().root.get_parent() # or get_parent() if TerrainRoot is your parent
	if not root:
		return null
	var node = root.get_node_or_null(namer)
	if not node:
		node = Node3D.new()
		node.name = namer
		root.add_child(node)
	return node

# convenience: set world transform from chunk coords
func set_chunk_coords(cx: int, cz: int):
	## Sets chunk grid coordinates and updated the chunk's position using a given config.
	chunk_x = cx
	chunk_z = cz
	var world_x = cx * (cfg.chunk_size-1) * cfg.tile_size
	var world_z = cz * (cfg.chunk_size-1) * cfg.tile_size
	# local position to align with the node3d LOL
	position = Vector3(world_x, 0, world_z)

func _namer(terrains: Dictionary, idea: String = "", active: bool = true) -> void:
	for namer in terrains.keys():
		#if namer == "terrain":
			#continue
		var out = terrains[namer]
		if out.has("visual") and out.visual:
			# ensure it's a Node3D (not a Mesh resource)
			if out.visual is Node3D:
				var visual_node := out.visual as Node3D
				# if namer != "terrain":
				if namer in ["north", "south", "east", "west"]:
					visual_node.name = idea+namer+"_wall"
				add_child(visual_node)
				# reset local transform / position reliably
				visual_node.transform = Transform3D(Basis(), Vector3.ZERO)
				if not active:
					visual_node.visible = false
			else:
				push_warning("Builder returned a visual that is not a Node3D: %s" % [str(out.visual)])
		_get_wall_root(namer)

		if out.has("collision_body") and out.collision_body:
			var col := out.collision_body as Node3D
			# var col := out.collision_body as CollisionShape3D
			# if namer != "terrain":
			if namer in ["north", "south", "east", "west"]:
				col.name = idea+namer+"_wall_col"
			if not active:
				# for child in col.get_children():
					# if child is CollisionShape3D:
						# (child as CollisionShape3D).disabled = true
				(col.get_child(0) as CollisionShape3D).disabled = true # better?

			add_child(col)
