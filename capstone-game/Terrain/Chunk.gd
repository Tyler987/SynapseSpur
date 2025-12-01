# aidan hadley
# note: current iteration uses code snippets from chatGPT 5 EDU

extends Node3D
class_name Chunk

@export var chunk_x: int = 0
@export var chunk_z: int = 0

var cfg: Resource
var builder: Builder

func _ready():
	builder = Builder.new()

# build the chunk from a heightmap (blocking; small enough for prototype)
func build_from_heightmap(heightmap: PackedFloat32Array, config: TerrainConfig) -> void:
	cfg = config
	# clear previous children
	for c in get_children():
		c.queue_free()

	var out = builder.build_from_heightmap(heightmap, cfg)

	if out.has("visual") and out.visual:
		# ensure it's a Node3D (not a Mesh resource)
		if out.visual is Node3D:
			var visual_node := out.visual as Node3D
			add_child(visual_node)
			# reset local transform / position reliably
			visual_node.transform = Transform3D(Basis(), Vector3.ZERO)
		else:
			push_warning("Builder returned a visual that is not a Node3D: %s" % [str(out.visual)])


	if out.has("collision_shape") and out.collision_shape:
		var body = StaticBody3D.new()
		var cs = CollisionShape3D.new()
		cs.shape = out.collision_shape
		body.add_child(cs)
		add_child(body)

# convenience: set world transform from chunk coords
func set_chunk_coords(cx: int, cz: int):
	chunk_x = cx
	chunk_z = cz
	var world_x = cx * (cfg.chunk_size-1) * cfg.tile_size
	var world_z = cz * (cfg.chunk_size-1) * cfg.tile_size
	global_transform.origin = Vector3(world_x, 0, world_z)

# temporary override to test single chunk
#func set_chunk_coords(cx: int, cz: int) -> void:
	#chunk_x = cx
	#chunk_z = cz
	#var cells := int(cfg.chunk_size)
	#var tile := float(cfg.tile_size)
	#var chunk_world_size_x := cells * tile
	#var chunk_world_size_z := cells * tile
#
	#var half_x := chunk_world_size_x * 0.5
	#var half_z := chunk_world_size_z * 0.5
#
	## compute world position of this chunk's local origin (corner)
	#var world_x := cx * chunk_world_size_x - half_x
	#var world_z := cz * chunk_world_size_z - half_z
#
	## optional: snap to tiny precision to avoid FP drift / micro-gaps
	#var snap := 1e-6
	#world_x = floor(world_x / snap + 0.5) * snap
	#world_z = floor(world_z / snap + 0.5) * snap
#
	#global_transform = Transform3D(global_transform.basis, Vector3(world_x, 0.0, world_z))
