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
	
	if out.has("collision_body") and out.collision_body:
		add_child(out.collision_body)

# convenience: set world transform from chunk coords
func set_chunk_coords(cx: int, cz: int):
	chunk_x = cx
	chunk_z = cz
	var world_x = cx * (cfg.chunk_size-1) * cfg.tile_size
	var world_z = cz * (cfg.chunk_size-1) * cfg.tile_size
	# local position to align with the node3d LOL
	position = Vector3(world_x, 0, world_z)
