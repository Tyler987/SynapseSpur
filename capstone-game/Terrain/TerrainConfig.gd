# aidan hadley
# configuration values for terrain
extends Resource
class_name TerrainConfig

@export var tile_size: float = 1.0
@export var chunk_size: int = 10
@export var height_scale: float = 4
@export var arena_size: int = 10

# parameters for noise
@export var noise_seed: int = 0
@export var noise_scale :float = 0.05
@export var octaves: int = 4
# not sure if these are needed, just following instructions
@export var persistence: float = 0.5
@export var lacunarity: float = 2.0

# determine mode (debugging and testing)
@export var mode: String = "lowpoly"

# wall config
@export var fraction: float = 0.5
@export var wall_scale : float = 10

# extra items config
@export var obstacle_rarity : int = 50 # 1/50 chance on any item
# @export var obstacle_amount : int = 1 # flower for rn
@export var obstacles: Array[PackedScene] = [
	preload("res://Terrain/Obstacles/flower.tscn"),
	preload("res://Terrain/Obstacles/tree1.tscn"),
	preload("res://Terrain/Obstacles/tree2.tscn")
]
@export var obstacle_weights : Array[float] = [0.5, 0.4, 0.1]
@export var avoid : Array[bool] = [false, true, true]

# textures
@export var textures: Array[Texture2D] = [
	preload("res://MapResouces/low_poly_low_faces_a_1107191944_texture_0.jpg"),
	preload("res://MapResouces/low_poly_low_faces_a_1107191944_texture_1.jpg"),
	preload("res://MapResouces/low_poly_low_faces_a_1107191944_texture_2.jpg")
]

@export var texture_weights: Array[float] = [0.35, 0.15, 0.5]
