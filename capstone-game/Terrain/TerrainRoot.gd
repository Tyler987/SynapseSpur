#aidan hadley
# main interface for interacting with terrain code

extends Node3D
class_name TerrainRoot

@export var config: TerrainConfig
@export var generator_scene: PackedScene
@export var chunk_scene: PackedScene

var generator: TerrainGenerator

func _ready() -> void:
	if not config:
		# not found!
		config = TerrainConfig.new()
	generator = TerrainGenerator.new()
	add_child(generator)
	
	#TEMP: check array
	create_chunk_at(0,0)
	
func create_chunk_at(cx: int, cz: int) -> Node:
	# generate heightmap
	var hm = generator.generate_heightmap(cx, cz, config)
	# TEMPORARY: check map
	var w = config.chunk_size
	for z in range(w):
		var row = ""
		for x in range(w):
			row += "%5.1f " % hm[x + z * w]
		print(row)

	return
